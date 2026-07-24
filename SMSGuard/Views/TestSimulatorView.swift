import SwiftUI
import IdentityLookup

/// ★ 应用内测试模拟器：输入发件人+正文，实时显示命中规则与分类。
/// 不用真发短信即可验证规则，是「全流程可测试」的核心。
struct TestSimulatorView: View {
    @StateObject private var store = RuleStore()

    @State private var sender = "1069"
    @State private var messageBody = "【某某商城】您的验证码是 8888，退订回T"
    @State private var result: MatchResult?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    inputCard
                    resultCard
                    samplesCard
                }
                .padding()
            }
            .navigationTitle("测试模拟器")
            .onAppear { store.reload() }
        }
    }

    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("模拟短信").font(.headline)
            LabeledContent("发件人") {
                TextField("发件人号码或名称", text: $sender)
                    .textFieldStyle(.roundedBorder)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("短信正文")
                TextEditor(text: $messageBody)
                    .frame(height: 88)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.3)))
            }
            Button {
                runTest()
            } label: {
                Label("执行匹配", systemImage: "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
    }

    private var resultCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("匹配结果").font(.headline)
            if let result = result {
                HStack {
                    Text("动作").foregroundStyle(.secondary)
                    Spacer()
                    Text(actionText(result.action))
                        .bold()
                        .foregroundStyle(color(for: result.action))
                }
                HStack {
                    Text("子分类").foregroundStyle(.secondary)
                    Spacer()
                    Text(subActionText(result.subAction))
                }
                Divider()
                if let f = result.matchedFilter {
                    HStack(alignment: .top) {
                        Text("命中规则").foregroundStyle(.secondary)
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text(f.phrase).bold()
                            Text("\(f.type.displayName) · \(f.action.displayName)")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                } else {
                    Text("未命中任何规则 → 不处理（放行到收件箱）")
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("点击「执行匹配」查看结果").foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
    }

    private var samplesCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("示例短信（点击填入）").font(.headline)
            ForEach(samples, id: \.0) { item in
                Button {
                    sender = item.1
                    messageBody = item.2
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.0).font(.subheadline).bold()
                        Text(item.2).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                    .background(Color(.tertiarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
    }

    private func runTest() {
        let engine = MatchEngine(filterList: store.filters)
        result = engine.match(message: SMSMessage(sender: sender, text: messageBody))
    }

    private func actionText(_ a: ILMessageFilterAction) -> String {
        switch a {
        case .none: return "不处理（放行）"
        case .allow: return "允许（白名单）"
        case .junk: return "垃圾短信"
        case .transaction: return "交易"
        case .promotion: return "促销"
        @unknown default: return "未知"
        }
    }

    private func subActionText(_ a: ILMessageFilterSubAction) -> String {
        switch a {
        case .none: return "无"
        case .transactionalOrders: return "交易-订单"
        case .transactionalFinance: return "交易-财务"
        case .transactionalReminders: return "交易-提醒"
        case .transactionalOthers: return "交易-其他"
        case .promotionalOffers: return "促销-优惠"
        case .promotionalCoupons: return "促销-优惠券"
        case .promotionalOthers: return "促销-其他"
        @unknown default: return "未知"
        }
    }

    private func color(for a: ILMessageFilterAction) -> Color {
        switch a {
        case .junk: return .red
        case .allow: return .green
        case .transaction: return .blue
        case .promotion: return .orange
        default: return .gray
        }
    }

    private var samples: [(String, String, String)] {
        [
            ("验证码", "1069", "【支付宝】您的验证码是 369251，5分钟内有效，请勿泄露。"),
            ("快递取件", "10010", "【菜鸟驿站】您的快递已到，取件码 8-3-2049，请及时取件。"),
            ("营销促销", "1069", "【某品牌】双11限时优惠！全场5折起，回TD退订。"),
            ("诈骗", "+8613800138000", "【公安】您的账户涉嫌洗钱，请立即转账至安全账户配合调查。"),
            ("银行账单", "95588", "【工商银行】您信用卡本期账单已出，应还金额2,348.00元，还款日25日。"),
            ("正常短信", "13800138000", "今晚一起吃饭吗？老地方见。"),
        ]
    }
}
