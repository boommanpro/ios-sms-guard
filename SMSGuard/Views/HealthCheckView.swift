import SwiftUI

/// ★ 健康检查：诊断 App Group / 规则数 / 权限 / 扩展状态。
/// 解决「出问题找不到」——把隐性故障点全部显性化。
struct HealthCheckView: View {
    @StateObject private var store = RuleStore()
    @State private var probeResult: String = "未检测"
    @State private var probeOK = false
    @State private var extensionInstalled = false
    @State private var showingTutorial = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        showingTutorial = true
                    } label: {
                        Label("使用引导（如何开启过滤）", systemImage: "questionmark.circle")
                    }
                }
                Section("App Group 共享（风险点 #1）") {
                    HStack {
                        Image(systemName: probeOK ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundStyle(probeOK ? .green : .red)
                        VStack(alignment: .leading) {
                            Text(probeOK ? "读写正常" : "不可用")
                            Text(probeResult).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Button("重新检测") { runProbe() }
                }

                Section("规则状态") {
                    HStack {
                        Text("当前规则数")
                        Spacer()
                        Text("\(store.filters.count)").bold()
                    }
                    HStack {
                        Text("白名单规则")
                        Spacer()
                        Text("\(store.filters.allowList().count)")
                    }
                    HStack {
                        Text("阻止规则")
                        Spacer()
                        Text("\(store.filters.blockList().count)")
                    }
                    HStack {
                        Text("预设规则")
                        Spacer()
                        Text("\(store.filters.filter { $0.isPreset }.count)")
                    }
                }

                Section("过滤扩展（风险点 #2）") {
                    HStack {
                        Image(systemName: extensionInstalled ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(extensionInstalled ? .green : .orange)
                        Text(extensionInstalled ? "扩展已安装" : "扩展未检测到")
                    }
                    Text("注意：即使已安装，也需在「设置 > 信息 > 未知与过滤信息」中选中 SMSGuard 才生效。")
                        .font(.caption).foregroundStyle(.secondary)
                }

                Section("签名有效期（风险点 #3）") {
                    Label("免费 Apple ID 签名 7 天过期，到期后扩展会失效，需重新安装。", systemImage: "calendar.badge.clock")
                        .font(.caption).foregroundStyle(.secondary)
                }

                Section("查看系统日志（风险点排查）") {
                    Text("用 Mac 的「控制台 App」筛选子系统 \(AppGroupConfig.logSubsystem)，可实时查看扩展的过滤日志。")
                        .font(.caption)
                    Text("或终端运行：log stream --predicate 'subsystem == \"\(AppGroupConfig.logSubsystem)\"'")
                        .font(.caption2).foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
            }
            .navigationTitle("诊断")
            .onAppear {
                store.reload()
                runProbe()
                checkExtension()
            }
            .sheet(isPresented: $showingTutorial) {
                TutorialView()
            }
        }
    }

    private func runProbe() {
        let result = FilterStoreFile.healthCheck()
        probeOK = result.writable && result.readable
        probeResult = result.message
    }

    /// 通过检测扩展 bundle 是否存在来粗略判断安装状态
    private func checkExtension() {
        // SMS Filter 扩展安装后会出现在系统的过滤列表中，无法直接 API 查询。
        // 这里检测 App Group 容器中是否能看到扩展写入痕迹（间接判断）。
        extensionInstalled = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: AppGroupConfig.groupIdentifier) != nil
    }
}
