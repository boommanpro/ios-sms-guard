import Foundation

/// 中文垃圾短信预设规则库。按场景分组，用户可一键导入。
/// 覆盖国内常见短信类型：诈骗 / 促销 / 验证码 / 快递 / 金融 / 服务号段
enum PresetRules {

    struct Group: Identifiable {
        let id: String
        let title: String
        let desc: String
        let icon: String          // SF Symbol
        let filters: [Filter]
    }

    static let groups: [Group] = [scam, promotion, verification, delivery, finance, serviceNumber]

    /// 诈骗类 → 垃圾短信（Junk）
    static let scam = Group(
        id: "scam",
        title: "诈骗拦截",
        desc: "冒充公检法、中奖、安全账户等常见诈骗话术",
        icon: "exclamationmark.shield.fill",
        filters: [
            Filter(phrase: "公安", type: .message, action: .junk),
            Filter(phrase: "法院传票", type: .message, action: .junk),
            Filter(phrase: "逮捕令", type: .message, action: .junk),
            Filter(phrase: "安全账户", type: .message, action: .junk),
            Filter(phrase: "冻结", type: .message, action: .junk),
            Filter(phrase: "中奖", type: .message, action: .junk),
            Filter(phrase: "恭喜您获得", type: .message, action: .junk),
            Filter(phrase: "点击链接领取", type: .message, action: .junk),
            Filter(phrase: "刷单", type: .message, action: .junk),
            Filter(phrase: "兼职日结", type: .message, action: .junk),
            Filter(phrase: "贷款", type: .message, action: .junk),
            Filter(phrase: "无抵押", type: .message, action: .junk),
            Filter(phrase: "下款", type: .message, action: .junk),
            Filter(phrase: "花呗套现", type: .message, action: .junk),
        ]
    )

    /// 促销类 → 促销分类（Promotion）
    static let promotion = Group(
        id: "promotion",
        title: "营销促销",
        desc: "广告、优惠、折扣、限时等活动信息",
        icon: "tag.fill",
        filters: [
            Filter(phrase: "退订回T", type: .message, action: .promotion, subAction: .promotionOther),
            Filter(phrase: "回T退订", type: .message, action: .promotion, subAction: .promotionOther),
            Filter(phrase: "回TD退订", type: .message, action: .promotion, subAction: .promotionOther),
            Filter(phrase: "优惠", type: .message, action: .promotion, subAction: .promotionOffers),
            Filter(phrase: "促销", type: .message, action: .promotion, subAction: .promotionOffers),
            Filter(phrase: "折扣", type: .message, action: .promotion, subAction: .promotionOffers),
            Filter(phrase: "限时", type: .message, action: .promotion, subAction: .promotionOffers),
            Filter(phrase: "秒杀", type: .message, action: .promotion, subAction: .promotionOffers),
            Filter(phrase: "优惠券", type: .message, action: .promotion, subAction: .promotionCoupons),
            Filter(phrase: "满减", type: .message, action: .promotion, subAction: .promotionCoupons),
            Filter(phrase: "领券", type: .message, action: .promotion, subAction: .promotionCoupons),
        ]
    )

    /// 验证码类 → 交易（Transaction）子分类其他
    static let verification = Group(
        id: "verification",
        title: "验证码",
        desc: "各类动态验证码、校验码，归入交易分类",
        icon: "lock.shield.fill",
        filters: [
            Filter(phrase: "验证码", type: .message, action: .transaction, subAction: .transactionOther),
            Filter(phrase: "动态密码", type: .message, action: .transaction, subAction: .transactionOther),
            Filter(phrase: "校验码", type: .message, action: .transaction, subAction: .transactionOther),
            Filter(phrase: "验证码为", type: .message, action: .transaction, subAction: .transactionOther),
        ]
    )

    /// 快递类 → 交易-订单
    static let delivery = Group(
        id: "delivery",
        title: "快递物流",
        desc: "取件、驿站、快递状态通知",
        icon: "shippingbox.fill",
        filters: [
            Filter(phrase: "快递", type: .message, action: .transaction, subAction: .transactionOrder),
            Filter(phrase: "驿站", type: .message, action: .transaction, subAction: .transactionOrder),
            Filter(phrase: "取件码", type: .message, action: .transaction, subAction: .transactionOrder),
            Filter(phrase: "取货码", type: .message, action: .transaction, subAction: .transactionOrder),
            Filter(phrase: "已签收", type: .message, action: .transaction, subAction: .transactionOrder),
            Filter(phrase: "已揽收", type: .message, action: .transaction, subAction: .transactionOrder),
        ]
    )

    /// 金融类 → 交易-财务
    static let finance = Group(
        id: "finance",
        title: "银行账单",
        desc: "还款、账单、到账等金融通知",
        icon: "creditcard.fill",
        filters: [
            Filter(phrase: "还款", type: .message, action: .transaction, subAction: .transactionFinance),
            Filter(phrase: "账单", type: .message, action: .transaction, subAction: .transactionFinance),
            Filter(phrase: "信用卡", type: .message, action: .transaction, subAction: .transactionFinance),
            Filter(phrase: "到账", type: .message, action: .transaction, subAction: .transactionFinance),
            Filter(phrase: "消费", type: .message, action: .transaction, subAction: .transactionFinance),
            Filter(phrase: "余额", type: .message, action: .transaction, subAction: .transactionFinance),
        ]
    )

    /// 服务号段 → 发件人匹配（106 系列端口短信）
    static let serviceNumber = Group(
        id: "serviceNumber",
        title: "端口号段",
        desc: "匹配 1069/1065/1068 等服务号发件人（正则）",
        icon: "number",
        filters: [
            Filter(phrase: "^1069", type: .sender, action: .promotion, subAction: .promotionOther, useRegex: true),
            Filter(phrase: "^1065", type: .sender, action: .promotion, subAction: .promotionOther, useRegex: true),
            Filter(phrase: "^1068", type: .sender, action: .promotion, subAction: .promotionOther, useRegex: true),
        ]
    )

    /// 全部预设规则（扁平）
    static var allFilters: [Filter] {
        groups.flatMap { $0.filters }
    }
}
