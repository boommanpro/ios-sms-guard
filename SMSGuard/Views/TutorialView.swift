import SwiftUI

/// 引导页：教用户开启「过滤未知发件人」并选中 SMSGuard
struct TutorialView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header

                    StepView(number: 1, title: "打开「设置」", desc: "进入系统「设置」App。")

                    StepView(number: 2, title: "进入「信息」", desc: "向下滑动找到「信息」并点击。")

                    StepView(number: 3, title: "找到「未知与过滤信息」", desc: "在信息设置中向下滑动，找到「未知与过滤信息」选项。")

                    StepView(number: 4, title: "开启过滤", desc: "打开「过滤未知发件人」开关。")

                    StepView(number: 5, title: "选择 SMSGuard", desc: "在下方「SMS 过滤」列表中选择「SMSGuard」。这一步最关键，不选则不生效。")

                    StepView(number: 6, title: "测试", desc: "回到本 App 的「测试」页验证规则，或用另一台手机发短信验证真实效果。")

                    tipsCard
                }
                .padding()
            }
            .navigationTitle("使用引导")
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Image(systemName: "shield.lefthalf.filled")
                .font(.system(size: 48))
                .foregroundStyle(.blue)
            Text("SMSGuard")
                .font(.title2).bold()
            Text("本地短信过滤，所有数据仅存在你的手机，不上传任何信息。")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private var tipsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("提示", systemImage: "lightbulb.fill").font(.headline)
            Text("• 垃圾/交易/促销短信会进入信息 App 对应分类，不在主收件箱。")
            Text("• 规则改动后立即生效，下一条短信即按新规则处理。")
            Text("• 免费签名 7 天过期，扩展失效时重新用 Xcode 安装即可。")
            Text("• 出问题先看「诊断」页，再用 Mac 控制台查过滤日志。")
        }
        .font(.caption)
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct StepView: View {
    let number: Int
    let title: String
    let desc: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.headline)
                .frame(width: 28, height: 28)
                .background(Color.blue, in: Circle())
                .foregroundStyle(.white)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(desc).font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }
}
