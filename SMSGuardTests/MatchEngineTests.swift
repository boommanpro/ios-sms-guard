import XCTest
import IdentityLookup

final class MatchEngineTests: XCTestCase {

    // MARK: - 中文诈骗短信

    func testScamPoliceMessage() {
        let engine = MatchEngine(filterList: [
            Filter(phrase: "公安", type: .message, action: .junk)
        ])
        let msg = SMSMessage(sender: "+8613800000000", text: "【公安】您涉嫌洗钱，请转账至安全账户配合调查")
        XCTAssertEqual(engine.match(message: msg).action, .junk)
    }

    func testScamLoanMessage() {
        let engine = MatchEngine(filterList: PresetRules.scam.filters)
        let msg = SMSMessage(sender: "1069", text: "无抵押贷款，秒下款，额度高达50万")
        let r = engine.match(message: msg)
        XCTAssertEqual(r.action, .junk)
        XCTAssertNotNil(r.matchedFilter)
    }

    func testPromotionUnsubscribeReversedOrder() {
        // 营销退订话术存在「回T退订」「退订回T」两种语序，预设均应覆盖
        let engine = MatchEngine(filterList: PresetRules.promotion.filters)
        let msg = SMSMessage(sender: "1069", text: "【商城】会员到期，回T退订")
        XCTAssertEqual(engine.match(message: msg).action, .promotion)
    }

    // MARK: - 验证码 → 交易

    func testVerificationCodeClassifiedAsTransaction() {
        let engine = MatchEngine(filterList: PresetRules.verification.filters)
        let msg = SMSMessage(sender: "1069", text: "【支付宝】您的验证码是 369251，5分钟内有效")
        let r = engine.match(message: msg)
        XCTAssertEqual(r.action, .transaction)
        XCTAssertEqual(r.subAction, .transactionalOthers)
    }

    // MARK: - 快递 → 交易订单

    func testDeliveryClassifiedAsTransactionOrder() {
        let engine = MatchEngine(filterList: PresetRules.delivery.filters)
        let msg = SMSMessage(sender: "10010", text: "【菜鸟驿站】您的快递已到，取件码 8-3-2049")
        let r = engine.match(message: msg)
        XCTAssertEqual(r.action, .transaction)
        XCTAssertEqual(r.subAction, .transactionalOrders)
    }

    // MARK: - 营销促销

    func testPromotionUnsubscribe() {
        let engine = MatchEngine(filterList: PresetRules.promotion.filters)
        let msg = SMSMessage(sender: "1069", text: "【某品牌】双11限时优惠！全场5折起，回TD退订")
        let r = engine.match(message: msg)
        XCTAssertEqual(r.action, .promotion)
    }

    func testPromotionCoupon() {
        let engine = MatchEngine(filterList: [
            Filter(phrase: "优惠券", type: .message, action: .promotion, subAction: .promotionCoupons)
        ])
        let msg = SMSMessage(sender: "1069", text: "【商城】点击领取 优惠券 满200减50")
        let r = engine.match(message: msg)
        XCTAssertEqual(r.action, .promotion)
        XCTAssertEqual(r.subAction, .promotionalCoupons)
    }

    // MARK: - 银行账单 → 交易财务

    func testFinanceBankBill() {
        let engine = MatchEngine(filterList: PresetRules.finance.filters)
        let msg = SMSMessage(sender: "95588", text: "【工商银行】您信用卡本期账单已出，应还金额2348元")
        let r = engine.match(message: msg)
        XCTAssertEqual(r.action, .transaction)
        XCTAssertEqual(r.subAction, .transactionalFinance)
    }

    // MARK: - 服务号段正则匹配发件人

    func testServiceNumberRegexSender() {
        let engine = MatchEngine(filterList: PresetRules.serviceNumber.filters)
        let msg = SMSMessage(sender: "1069567890", text: "任意内容")
        let r = engine.match(message: msg)
        XCTAssertEqual(r.action, .promotion)
    }

    func testServiceNumberNoMatchPersonalNumber() {
        let engine = MatchEngine(filterList: PresetRules.serviceNumber.filters)
        let msg = SMSMessage(sender: "13800138000", text: "任意内容")
        XCTAssertEqual(engine.match(message: msg).action, .none)
    }

    // MARK: - 白名单优先

    func testAllowListPrecedence() {
        let engine = MatchEngine(filterList: [
            Filter(phrase: "验证码", type: .message, action: .transaction),
            Filter(phrase: "13800138000", type: .sender, action: .allow)
        ])
        let msg = SMSMessage(sender: "13800138000", text: "你的验证码是 1234")
        XCTAssertEqual(engine.match(message: msg).action, .allow)
    }

    // MARK: - 正常短信不被拦截

    func testNormalMessagePassesThrough() {
        let engine = MatchEngine(filterList: PresetRules.allFilters)
        let msg = SMSMessage(sender: "13800138000", text: "今晚一起吃饭吗？老地方见。")
        XCTAssertEqual(engine.match(message: msg).action, .none)
    }

    // MARK: - 命中规则回传（可观测性）

    func testMatchedFilterReturned() {
        let f = Filter(phrase: "取件码", type: .message, action: .transaction, subAction: .transactionOrder)
        let engine = MatchEngine(filterList: [f])
        let msg = SMSMessage(sender: "10010", text: "取件码 1234")
        let r = engine.match(message: msg)
        XCTAssertEqual(r.matchedFilter?.id, f.id)
    }

    // MARK: - 正则安全（ReDoS 防护，风险点 #6）

    func testUnsafeRegexRejected() {
        XCTAssertTrue(MatchEngine.isUnsafeRegexPattern("(a+)+b"))
        XCTAssertTrue(MatchEngine.isUnsafeRegexPattern(".*.*"))
        XCTAssertTrue(MatchEngine.isUnsafeRegexPattern("a{100000}"))
        XCTAssertFalse(MatchEngine.isUnsafeRegexPattern("\\d{6}"))
        XCTAssertFalse(MatchEngine.isUnsafeRegexPattern("^1069"))
    }

    func testInvalidRegexDoesNotCrash() {
        let engine = MatchEngine(filterList: [
            Filter(phrase: "[", type: .message, action: .junk, useRegex: true)
        ])
        let msg = SMSMessage(sender: "1069", text: "测试")
        XCTAssertEqual(engine.match(message: msg).action, .none)
    }

    // MARK: - 边界情况

    func testEmptyFilterList() {
        let engine = MatchEngine(filterList: [])
        let msg = SMSMessage(sender: "1069", text: "任何内容")
        XCTAssertEqual(engine.match(message: msg).action, .none)
    }

    func testEmptyPhraseNoMatch() {
        let engine = MatchEngine(filterList: [
            Filter(phrase: "", type: .message, action: .junk)
        ])
        let msg = SMSMessage(sender: "1069", text: "内容")
        XCTAssertEqual(engine.match(message: msg).action, .none)
    }

    func testChineseBracketKeyword() {
        // 中文短信常见【品牌】前缀，关键词在括号内也应匹配
        let engine = MatchEngine(filterList: [
            Filter(phrase: "验证码", type: .message, action: .transaction, subAction: .transactionOther)
        ])
        let msg = SMSMessage(sender: "1069", text: "【美团】验证码：666888，请勿泄露")
        XCTAssertEqual(engine.match(message: msg).action, .transaction)
    }

    // MARK: - 全预设规则集成

    func testAllPresetsScamScenario() {
        let engine = MatchEngine(filterList: PresetRules.allFilters)
        let msg = SMSMessage(sender: "+86138", text: "恭喜您获得一等奖，请点击链接领取，退订回T")
        XCTAssertEqual(engine.match(message: msg).action, .junk)
    }

    func testAllPresetsVerificationScenario() {
        let engine = MatchEngine(filterList: PresetRules.allFilters)
        let msg = SMSMessage(sender: "1069", text: "您的验证码为 8888，5分钟内有效")
        let r = engine.match(message: msg)
        XCTAssertEqual(r.action, .transaction)
    }
}
