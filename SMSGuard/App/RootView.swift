import SwiftUI

/// 根视图：底部 Tab 切换 规则 / 预设 / 测试 / 诊断
struct RootView: View {
    var body: some View {
        TabView {
            RuleListView()
                .tabItem { Label("规则", systemImage: "list.bullet.rectangle") }
            PresetRulesView()
                .tabItem { Label("预设", systemImage: "square.stack.3d.up.fill") }
            TestSimulatorView()
                .tabItem { Label("测试", systemImage: "flask.fill") }
            HealthCheckView()
                .tabItem { Label("诊断", systemImage: "stethoscope") }
        }
        .tint(.blue)
    }
}
