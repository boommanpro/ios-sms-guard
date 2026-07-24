#!/bin/bash
# SMSGuard 一键构建并安装到 iPhone（用于免费签名 7 天过期后重装）
# 用法: ./build_and_install.sh
set -e

DEVICE_UDID="${DEVICE_UDID:-00008140-0006690E1A47001C}"
TEAM_ID="${TEAM_ID:-V93WYL4VRP}"
PROJ_DIR="$(cd "$(dirname "$0")" && pwd)"

echo "==> 生成 Xcode 工程"
if ! command -v xcodegen >/dev/null 2>&1; then
  echo "❌ 未找到 xcodegen，请先安装: brew install xcodegen"; exit 1
fi
xcodegen generate

echo "==> 清理旧构建"
rm -rf ~/Library/Developer/Xcode/DerivedData/SMSGuard-*

echo "==> 为真机构建签名"
xcodebuild -scheme SMSGuard \
  -destination "id=$DEVICE_UDID" \
  -configuration Debug \
  build

APP=$(find ~/Library/Developer/Xcode/DerivedData/SMSGuard-* -path "*/Debug-iphoneos/SMSGuard.app" -maxdepth 6 | head -1)
if [ -z "$APP" ]; then
  echo "❌ 未找到构建产物"; exit 1
fi
echo "==> 构建产物: $APP"

echo "==> 安装到设备"
xcrun devicectl device install app --device "$DEVICE_UDID" "$APP"

echo ""
echo "✅ 安装完成。"
echo "   首次/重装后需在 iPhone: 设置 > 通用 > VPN与设备管理 > 信任开发者"
echo "   过滤生效需: 设置 > 信息 > 未知与过滤信息 > 选 SMSGuard"
