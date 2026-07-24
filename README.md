# SMSGuard

中文短信过滤器（iOS），基于 `ILMessageFilterExtension` 实现，**纯本地处理，无网络、无数据上传**。

参考 [Bouncer](https://github.com/afterxleep/Bouncer) 的设计思路，针对中文短信场景重写了规则引擎与预设规则库。

## 功能

- **关键词 / 正则匹配**：支持匹配发件人或正文，正则带安全检查与超时保护
- **四类归类动作**：放行 / 垃圾 / 交易（订单·财务·提醒·其他）/ 促销（优惠·优惠券·其他）
- **内置中文预设规则库**：诈骗、验证码、快递、金融、营销话术、号段
- **规则可编辑**：新增 / 编辑 / 删除，即时生效
- **App 内测试模拟器**：输入发件人 + 正文，立即查看命中规则与归类，无需真发短信
- **诊断页**：App Group 健康检查、规则统计、系统日志查看指引

## 架构

```
┌─────────────────────────────────────────────────────────┐
│                        iPhone 收到短信                    │
└────────────────────────────┬────────────────────────────┘
                             │
                             ▼
              ┌──────────────────────────────┐
              │ iOS: 发件人在通讯录？          │
              └──────────────┬───────────────┘
                  是 │                │ 否
        直接进主收件箱 │                ▼
                  │     ┌────────────────────────────┐
                  │     │ 唤醒 SMS Filter 扩展        │
                  │     │ (SMSShieldFilter)           │
                  │     └──────────────┬─────────────┘
                  │                    ▼
                  │     ┌────────────────────────────┐
                  │     │ 扩展读 App Group 的 filters │
                  │     │ .json → MatchEngine 匹配    │
                  │     └──────────────┬─────────────┘
                  │                    ▼
                  │     ┌────────────────────────────┐
                  │     │ 返回 ILMessageFilterAction  │
                  │     │  allow / junk / transaction │
                  │     │  / promotion / none         │
                  │     └──────────────┬─────────────┘
                  │                    ▼
                  │   主收件箱 / 垃圾 / 交易 / 促销 / 未知
                  └────────────────────────────────────────
```

### 三层结构

| 层 | 目录 | 职责 | 可测试性 |
|----|------|------|---------|
| **内核** | `Shared/` | `MatchEngine`（纯函数匹配）、`FilterStoreFile`（App Group 读写）、`PresetRules`（预设）、数据模型 | ✅ 单元测试覆盖 |
| **主 App** | `SMSGuard/` | 规则管理 / 预设导入 / 测试模拟器 / 诊断 / 引导 | UI |
| **过滤扩展** | `SMSShieldFilter/` | `ILMessageFilterExtension` 入口，系统回调时调用内核 | 系统集成 |

主 App 与扩展通过 **App Group**（`group.com.boommanpro.smsfilter`）共享 `filters.json`，扩展每次收信现读。

## iOS SMS Filter 工作原理

1. **只有未知发件人（不在通讯录）的短信才会经过扩展**。通讯录联系人的短信 iOS 直接送主收件箱，扩展不触发。
2. 需在「设置 > 信息 > 未知与过滤信息」开启「过滤未知发件人」并选中 SMSGuard。
3. 扩展返回的 action 决定短信去向：
   - `.allow` → 主收件箱
   - `.junk` → 垃圾信息（通常不通知）
   - `.transaction` → 交易列表
   - `.promotion` → 促销列表
   - `.none` → 未知发件人区
4. **通知由 iOS 系统控制，扩展无法抑制**。促销/交易类短信仍可能提示，仅垃圾类默认静音。

## 安装

### 环境要求

- macOS + Xcode 16+
- [xcodegen](https://github.com/yonaskolb/XcodeGen)：`brew install xcodegen`
- Apple ID（免费开发者签名可用，但扩展签名 7 天过期需重装）

### 步骤

```bash
# 1. 克隆
git clone https://github.com/boommanpro/ios-sms-guard.git
cd ios-sms-guard

# 2. 生成 Xcode 工程
xcodegen generate

# 3. 用 Xcode 打开，在 SMSGuard 与 SMSShieldFilter 两个 target 的 Signing & Capabilities 里选自己的 Team
open SMSGuard.xcodeproj
```

**真机安装**（需 iPhone 已解锁并信任电脑）：

```bash
# 修改 build_and_install.sh 里的 DEVICE_UDID 为你的设备 UDID
./build_and_install.sh
```

### 在 iPhone 上开启过滤（必做）

1. 设置 > 通用 > VPN与设备管理 > 信任开发者证书
2. 打开 SMSGuard > 「预设」>「一键导入全部预设」
3. 设置 > 信息 > 未知与过滤信息 > 开启「过滤未知发件人」> SMS 过滤列表选 **SMSGuard**

## 使用

- **规则 tab**：新增 / 编辑 / 删除自定义规则
- **预设 tab**：一键导入内置中文规则库
- **测试 tab**：输入发件人 + 正文，模拟扩展匹配结果，查看命中哪条规则
- **诊断 tab**：检查 App Group 读写、规则统计、查看系统日志方法

被分类的短信在「信息」App 左上角筛选里查看：垃圾 / 交易 / 促销 / 未知发件人。

## 测试

```bash
xcodebuild -scheme SMSGuard \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -configuration Debug test CODE_SIGNING_ALLOWED=NO
```

单元测试覆盖诈骗 / 验证码 / 快递 / 促销 / 白名单优先级 / 号段正则等中文短信场景，见 `SMSGuardTests/MatchEngineTests.swift`。

## 风险点与限制

| 风险 | 说明 | 应对 |
|------|------|------|
| 免费签名 7 天过期 | 扩展会失效 | 运行 `./build_and_install.sh` 重装 |
| 仅过滤未知发件人 | 通讯录联系人短信不经过扩展 | iOS 机制限制，无法绕过 |
| 通知不可控 | 扩展只能分类，不能抑制通知 | 想静音促销可把规则 action 改为「垃圾」 |
| 扩展代码可能被缓存 | 安装新版后系统或用旧二进制 | 重启 iPhone 强制加载新扩展 |
| 扩展沙箱无网络 | 不能云端查询规则 | 纯本地规则，主 App 负责更新 |

## 项目结构

```
.
├── project.yml                 # xcodegen 工程配置（工程源文件）
├── build_and_install.sh        # 一键构建安装脚本
├── Shared/                     # 内核（App + 扩展 + 测试共用）
│   ├── MatchEngine.swift       # 纯函数匹配引擎
│   ├── FilterStoreFile.swift   # App Group 读写
│   ├── PresetRules.swift       # 中文预设规则库
│   ├── AppGroupConfig.swift    # App Group 配置
│   └── Models/                 # Filter / SMSMessage 模型
├── SMSGuard/                   # 主 App
│   ├── App/                    # RootView / RuleStore / 入口
│   └── Views/                  # 规则 / 预设 / 测试 / 诊断 / 引导
├── SMSShieldFilter/            # ILMessageFilterExtension
│   └── MessageFilterExtension.swift
└── SMSGuardTests/              # 单元测试
```

## License

MIT
