import Foundation
import os.log

/// 基于 App Group 共享文件的规则存储。主 App 写、扩展读。
/// 解决风险点 #1（App Group 共享）与 #7（同步时机）：用原子写入保证扩展读到完整文件。
final class FilterStoreFile {

    private static let log = OSLog(subsystem: AppGroupConfig.logSubsystem, category: "Store")

    static var sharedFileURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: AppGroupConfig.groupIdentifier)?
            .appendingPathComponent(AppGroupConfig.filtersFileName)
    }

    private var fileURL: URL? { Self.sharedFileURL }

    // MARK: - 读

    /// 同步读取全部规则（扩展每次收信时调用）
    func load() -> [Filter] {
        guard let url = fileURL else {
            os_log("无法访问 App Group 容器", log: Self.log, type: .error)
            return []
        }
        guard FileManager.default.fileExists(atPath: url.path) else {
            // 文件不存在时写入空数组初始化
            _ = try? JSONEncoder().encode([Filter]()).write(to: url, options: .atomic)
            return []
        }
        do {
            let data = try Data(contentsOf: url)
            let filters = try JSONDecoder().decode([Filter].self, from: data)
            os_log("读取规则 %d 条", log: Self.log, type: .info, filters.count)
            return filters
        } catch {
            os_log("规则解码失败: %{public}@", log: Self.log, type: .error, error.localizedDescription)
            return []
        }
    }

    // MARK: - 写

    /// 全量覆盖写入（原子写，保证扩展不会读到半截文件）
    func save(_ filters: [Filter]) -> Bool {
        guard let url = fileURL else {
            os_log("无法访问 App Group 容器", log: Self.log, type: .error)
            return false
        }
        do {
            let data = try JSONEncoder().encode(filters)
            try data.write(to: url, options: .atomic)
            os_log("保存规则 %d 条", log: Self.log, type: .info, filters.count)
            return true
        } catch {
            os_log("保存失败: %{public}@", log: Self.log, type: .error, error.localizedDescription)
            return false
        }
    }

    func add(_ filter: Filter) -> Bool {
        var current = load()
        current.append(filter)
        return save(current)
    }

    func update(_ filter: Filter) -> Bool {
        var current = load()
        guard let idx = current.firstIndex(where: { $0.id == filter.id }) else { return false }
        current[idx] = filter
        return save(current)
    }

    func remove(id: UUID) -> Bool {
        var current = load()
        current.removeAll { $0.id == id }
        return save(current)
    }

    func reset() -> Bool {
        save([])
    }

    // MARK: - 健康检查（风险点 #1 验证入口）

    /// 探测 App Group 是否可用：写入测试数据再读回
    static func healthCheck() -> (writable: Bool, readable: Bool, message: String) {
        guard let url = sharedFileURL else {
            return (false, false, "App Group 容器不可用，请检查 entitlements")
        }
        let probe = "probe-\(Int(Date().timeIntervalSince1970))"
        do {
            try probe.write(to: url.appendingPathExtension("probe"), atomically: true, encoding: .utf8)
            let read = try String(contentsOf: url.appendingPathExtension("probe"), encoding: .utf8)
            try? FileManager.default.removeItem(at: url.appendingPathExtension("probe"))
            return (true, read == probe, read == probe ? "App Group 读写正常" : "读写不一致")
        } catch {
            return (false, false, "App Group 探测失败: \(error.localizedDescription)")
        }
    }
}
