import Foundation
import IdentityLookup
import os.log

/// 匹配结果：包含动作、子动作以及命中的规则（用于应用内测试器显示命中了哪条）
struct MatchResult: Equatable {
    let action: ILMessageFilterAction
    let subAction: ILMessageFilterSubAction
    let matchedFilter: Filter?

    static let none = MatchResult(action: .none, subAction: .none, matchedFilter: nil)
}

/// 纯函数匹配引擎：无副作用，主 App、扩展、单元测试共用同一份逻辑。
/// 这是「全流程可测试」的核心：所有匹配行为在此可被单元测试覆盖。
struct MatchEngine {
    let filters: [Filter]
    private static let log = OSLog(subsystem: AppGroupConfig.logSubsystem, category: "MatchEngine")

    init(filterList: [Filter]) {
        self.filters = filterList
    }

    /// 对一条短信执行匹配：白名单优先，再阻止列表，未命中返回 none
    func match(message: SMSMessage) -> MatchResult {
        os_log("收到消息 sender=%{private}@ bodyLen=%d", log: Self.log, type: .info, message.sender, message.text.count)

        // 1. 白名单优先
        for filter in filters.allowList() {
            if applies(filter: filter, message: message) {
                os_log("命中白名单: %{private}@", log: Self.log, type: .info, filter.phrase)
                return MatchResult(action: mapAction(filter), subAction: mapSubAction(filter), matchedFilter: filter)
            }
        }

        // 2. 阻止列表
        for filter in filters.blockList() {
            if applies(filter: filter, message: message) {
                os_log("命中规则[%{private}@] -> action=%d", log: Self.log, type: .info, filter.phrase, filter.action.rawValue)
                return MatchResult(action: mapAction(filter), subAction: mapSubAction(filter), matchedFilter: filter)
            }
        }

        return .none
    }

    // MARK: - 单条规则匹配

    private func applies(filter: Filter, message: SMSMessage) -> Bool {
        switch filter.type {
        case .sender:
            let txt = message.sender.trimmingCharacters(in: .whitespacesAndNewlines)
            if txt.isEmpty { return false }
            return filter.useRegex ? matchRegex(text: txt, filter: filter) : matchText(text: txt, filter: filter)

        case .message:
            let txt = filter.useRegex ? message.text : message.text.trimmingCharacters(in: .whitespacesAndNewlines)
            if !filter.useRegex && txt.isEmpty { return false }
            return filter.useRegex ? matchRegex(text: txt, filter: filter) : matchText(text: txt, filter: filter)

        case .any:
            let combined = "\(message.sender) \(message.text)"
            let txt = filter.useRegex ? combined : combined.trimmingCharacters(in: .whitespacesAndNewlines)
            if !filter.useRegex && txt.isEmpty { return false }
            return filter.useRegex ? matchRegex(text: txt, filter: filter) : matchText(text: txt, filter: filter)
        }
    }

    private func matchText(text: String, filter: Filter) -> Bool {
        let trimmedPhrase = filter.phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedPhrase.isEmpty else { return false }
        var options: String.CompareOptions = []
        if !filter.caseSensitive { options.insert(.caseInsensitive) }
        return text.range(of: trimmedPhrase, options: options) != nil
    }

    // MARK: - 正则匹配（含安全检查 + 超时，防 ReDoS，风险点 #6）

    private func matchRegex(text: String, filter: Filter) -> Bool {
        guard !text.isEmpty, !filter.phrase.isEmpty else { return false }

        if Self.isUnsafeRegexPattern(filter.phrase) {
            os_log("危险正则已拒绝: %{private}@", log: Self.log, type: .error, filter.phrase)
            return false
        }
        do {
            _ = try NSRegularExpression(pattern: filter.phrase)
        } catch {
            os_log("非法正则: %{private}@", log: Self.log, type: .error, filter.phrase)
            return false
        }

        // 100ms 超时，避免卡死扩展影响收信
        let timeout = DispatchTime.now() + .milliseconds(100)
        var result = false
        let group = DispatchGroup()
        group.enter()
        DispatchQueue.global(qos: .userInitiated).async {
            var options: String.CompareOptions = [.regularExpression]
            if !filter.caseSensitive { options.insert(.caseInsensitive) }
            result = (text.range(of: filter.phrase, options: options) != nil)
            group.leave()
        }
        if group.wait(timeout: timeout) == .timedOut {
            os_log("正则匹配超时: %{private}@", log: Self.log, type: .error, filter.phrase)
            return false
        }
        return result
    }

    /// 检测常见 ReDoS 危险模式与过大重复次数
    static func isUnsafeRegexPattern(_ pattern: String) -> Bool {
        let dangerous = [".*.*", ".+.+", "(a+)+", "(a*)*", "(a?)?+", "((a+)?)+",
                         "(a|a)+", "(a|aa)+", "(?R)", "(?0)"]
        if dangerous.contains(where: { pattern.contains($0) }) { return true }

        // 检查 {m,n} 量词是否过大
        guard let regex = try? NSRegularExpression(pattern: "\\{\\d+,?\\d*\\}") else { return false }
        let matches = regex.matches(in: pattern, range: NSRange(pattern.startIndex..., in: pattern))
        for m in matches {
            guard let range = Range(m.range, in: pattern) else { continue }
            let nums = pattern[range].dropFirst().dropLast().split(separator: ",")
            if let first = nums.first, let n = Int(String(first)), n > 10000 { return true }
            if nums.count > 1, let second = nums.last, let n = Int(String(second)), n > 10000 { return true }
        }
        return false
    }

    // MARK: - 动作映射

    private func mapAction(_ filter: Filter) -> ILMessageFilterAction {
        switch filter.action {
        case .junk: return .junk
        case .allow: return .allow
        case .transaction: return .transaction
        case .promotion: return .promotion
        default: return .none
        }
    }

    private func mapSubAction(_ filter: Filter) -> ILMessageFilterSubAction {
        switch filter.subAction {
        case .transactionOrder: return .transactionalOrders
        case .transactionFinance: return .transactionalFinance
        case .transactionReminders: return .transactionalReminders
        case .promotionOffers: return .promotionalOffers
        case .promotionCoupons: return .promotionalCoupons
        default:
            switch filter.action {
            case .promotion: return .promotionalOthers
            case .transaction: return .transactionalOthers
            default: return .none
            }
        }
    }
}
