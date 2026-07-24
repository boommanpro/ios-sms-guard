<div align="center">
  <img src="SMSGuard/Assets.xcassets/AppIcon.appiconset/icon-1024.png" width="120" alt="SMSGuard Logo">
  <h1>SMSGuard</h1>
  <p>iOS 中文短信过滤器 · 纯本地处理，无网络、无数据上传</p>
  <p>
    <a href="https://github.com/boommanpro/ios-sms-guard/actions"><img src="https://img.shields.io/badge/build-passing-brightgreen" alt="Build"></a>
    <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="License"></a>
    <a href="https://boommanpro.github.io/ios-sms-guard/"><img src="https://img.shields.io/badge/docs-GitHub%20Pages-orange" alt="Docs"></a>
    <img src="https://img.shields.io/badge/platform-iOS%2016%2B-lightgrey" alt="Platform">
    <img src="https://img.shields.io/badge/language-Swift-orange" alt="Language">
  </p>
</div>

基于 `ILMessageFilterExtension`，参考 [Bouncer](https://github.com/afterxleep/Bouncer) 的设计思路，针对中文短信场景重写了规则引擎与预设规则库。

## ✨ 功能特性

- **关键词 / 正则匹配** — 支持匹配发件人或正文，正则带安全检查与超时保护
- **四类归类动作** — 放行 / 垃圾 / 交易（订单·财务·提醒·其他）/ 促销（优惠·优惠券·其他）
- **内置中文预设规则库** — 诈骗、验证码、快递、金融、营销话术、号段
- **规则可编辑** — 新增 / 编辑 / 删除，即时生效
- **App 内测试模拟器** — 输入发件人 + 正文，立即查看命中规则与归类，无需真发短信
- **诊断页** — App Group 健康检查、规则统计、系统日志查看指引

## 📸 截图

| 规则管理 | 预设导入 |
|---|---|
| <img src="docs/1.jpg" width="280" alt="规则管理"> | <img src="docs/2.jpg" width="280" alt="预设导入"> |

| 测试模拟器 | 诊断 |
|---|---|
| <img src="docs/3.jpg" width="280" alt="测试模拟器"> | <img src="docs/4.jpg" width="280" alt="诊断"> |

| 使用引导 |
|---|
| <img src="docs/5.jpg" width="280" alt="使用引导"> |

## 🤖 AI Coding 提示词

本项目通过 AI Coding 完成。完整的提示词演进（三版：从朴素需求 → 可测架构 → 把踩过的坑前置成约束）与经验总结见：

👉 **[docs/prompt.md](docs/prompt.md)**

想复现本项目、或借鉴「如何用 AI Coding 做一个 iOS App」的方法论，可直接参考该文档。配套讲解与截图展示见 [GitHub Pages](https://boommanpro.github.io/ios-sms-guard/)。

## 🏗 架构

```
iPhone 收到短信
      │
      ▼
iOS: 发件人在通讯录？ ── 是 ──► 直接进主收件箱（扩展不触发）
      │ 否
      ▼
唤醒 SMS Filter 扩展（SMSShieldFilter）
      │
      ▼
扩展读 App Group 的 filters.json → MatchEngine 匹配
      │
      ▼
返回 ILMessageFilterAction
  allow / junk / transaction / promotion / none
      │
      ▼
主收件箱 / 垃圾 / 交易 / 促销 / 未知发件人
```

| 层 | 目录 | 职责 | 可测试性 |
|----|------|------|---------|
| **内核** | `Shared/` | `MatchEngine`（纯函数匹配）、`FilterStoreFile`（App Group 读写）、`PresetRules`（预设）、数据模型 | ✅ 单元测试覆盖 |
| **主 App** | `SMSGuard/` | 规则管理 / 预设导入 / 测试模拟器 / 诊断 / 引导 | UI |
| **过滤扩展** | `SMSShieldFilter/` | `ILMessageFilterExtension` 入口，系统回调时调用内核 | 系统集成 |

主 App 与扩展通过 **App Group**（`group.com.boommanpro.smsfilter`）共享 `filters.json`，扩展每次收信现读。

## 📱 iOS SMS Filter 工作原理

1. **只有未知发件人（不在通讯录）的短信才会经过扩展**。通讯录联系人的短信 iOS 直接送主收件箱，扩展不触发。
2. 需在「设置 > 信息 > 未知与过滤信息」开启「过滤未知发件人」并选中 SMSGuard。
3. 扩展返回的 action 决定短信去向：
   - `.allow` → 主收件箱
   - `.junk` → 垃圾信息（通常不通知）
   - `.transaction` → 交易列表
   - `.promotion` → 促销列表
   - `.none` → 未知发件人区
4. **通知由 iOS 系统控制，扩展无法抑制**。促销/交易类短信仍可能提示，仅垃圾类默认静音。

## 🚀 快速开始

### 环境要求

| 要求 | 版本 |
|---|---|
| macOS + Xcode | 16+ |
| xcodegen | 最新（`brew install xcodegen`） |
| Apple ID | 免费开发者签名可用（扩展 7 天过期需重装） |

### 安装步骤

```bash
# 1. 克隆
git clone https://github.com/boommanpro/ios-sms-guard.git
cd ios-sms-guard

# 2. 生成 Xcode 工程
xcodegen generate

# 3. 用 Xcode 打开，在 SMSGuard 与 SMSShieldFilter 两个 target 的 Signing 选自己的 Team
open SMSGuard.xcodeproj
```

**真机一键安装**（需 iPhone 已解锁并信任电脑）：

```bash
# 修改 build_and_install.sh 里的 DEVICE_UDID 为你的设备 UDID
./build_and_install.sh
```

### 在 iPhone 上开启过滤（必做）

1. 设置 > 通用 > VPN与设备管理 > 信任开发者证书
2. 打开 SMSGuard >「预设」>「一键导入全部预设」
3. 设置 > 信息 > 未知与过滤信息 > 开启「过滤未知发件人」> SMS 过滤列表选 **SMSGuard**

## 🧪 测试

```bash
xcodebuild -scheme SMSGuard \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -configuration Debug test CODE_SIGNING_ALLOWED=NO
```

单元测试覆盖诈骗 / 验证码 / 快递 / 促销 / 白名单优先级 / 号段正则等中文短信场景，见 `SMSGuardTests/MatchEngineTests.swift`。

## ⚠️ 风险点与限制

| 风险 | 说明 | 应对 |
|------|------|------|
| 免费签名 7 天过期 | 扩展会失效 | 运行 `./build_and_install.sh` 重装 |
| 仅过滤未知发件人 | 通讯录联系人短信不经过扩展 | iOS 机制限制，无法绕过 |
| 通知不可控 | 扩展只能分类，不能抑制通知 | 想静音促销可把规则 action 改为「垃圾」 |
| 扩展代码可能被缓存 | 安装新版后系统或用旧二进制 | 重启 iPhone 强制加载新扩展 |
| 扩展沙箱无网络 | 不能云端查询规则 | 纯本地规则，主 App 负责更新 |

## 📁 项目结构

```
.
├── docs/                      # 截图 + AI Coding 提示词 + GitHub Pages
│   ├── prompt.md              # 三版提示词演进与经验总结
│   └── 1~5.jpg                # App 截图
├── project.yml                # xcodegen 工程配置（工程源文件）
├── build_and_install.sh       # 一键构建安装脚本
├── Shared/                    # 内核（App + 扩展 + 测试共用）
│   ├── MatchEngine.swift      # 纯函数匹配引擎
│   ├── FilterStoreFile.swift  # App Group 读写
│   ├── PresetRules.swift      # 中文预设规则库
│   └── Models/                # Filter / SMSMessage 模型
├── SMSGuard/                  # 主 App
│   ├── App/                   # RootView / RuleStore / 入口
│   └── Views/                 # 规则 / 预设 / 测试 / 诊断 / 引导
├── SMSShieldFilter/           # ILMessageFilterExtension
│   └── MessageFilterExtension.swift
└── SMSGuardTests/             # 单元测试
```

## 🤝 贡献

1. Fork 本项目
2. 创建功能分支（`git checkout -b feature/xxx`）
3. 提交更改（`git commit -m 'Add xxx'`）
4. 推送到分支（`git push origin feature/xxx`）
5. 开启 Pull Request

## 📄 许可证

本项目采用 MIT 许可证 — 详见 [LICENSE](LICENSE) 文件。

---

<div align="center">

[**GitHub Pages**](https://boommanpro.github.io/ios-sms-guard/) · [**AI Coding 提示词**](docs/prompt.md) · [**Issues**](https://github.com/boommanpro/ios-sms-guard/issues)

<sub>由 AI Coding 驱动 ☕️</sub>

</div>
