#!/usr/bin/env bash
# Fund X · iOS TestFlight 打包脚本
#
# 用法：
#   ./scripts/build_ios_testflight.sh
#   ./scripts/build_ios_testflight.sh --build-name 1.0.1 --build-number 3
#   ./scripts/build_ios_testflight.sh --skip-clean
#   ./scripts/build_ios_testflight.sh --upload   # 需配置 App Store Connect API Key
#
# 上传环境变量（可选，配合 --upload）：
#   APP_STORE_CONNECT_API_KEY     API Key ID（如 AB12CD34EF）
#   APP_STORE_CONNECT_ISSUER_ID   Issuer ID
#   APP_STORE_CONNECT_API_KEY_PATH  .p8 私钥路径（默认 ~/.appstoreconnect/private_keys/AuthKey_<KEY_ID>.p8）
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

BUILD_NAME=""
BUILD_NUMBER=""
SKIP_CLEAN=0
DO_UPLOAD=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --build-name)
      BUILD_NAME="${2:?需要 --build-name 的值}"
      shift 2
      ;;
    --build-number)
      BUILD_NUMBER="${2:?需要 --build-number 的值}"
      shift 2
      ;;
    --skip-clean)
      SKIP_CLEAN=1
      shift
      ;;
    --upload)
      DO_UPLOAD=1
      shift
      ;;
    -h|--help)
      sed -n '2,18p' "$0"
      exit 0
      ;;
    *)
      echo "未知参数: $1（用 --help 查看用法）" >&2
      exit 1
      ;;
  esac
done

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "错误：iOS 打包必须在 macOS 上运行。" >&2
  exit 1
fi

command -v flutter >/dev/null || { echo "未找到 flutter，请先安装并加入 PATH。" >&2; exit 1; }
command -v pod >/dev/null || { echo "未找到 CocoaPods（pod）。请执行: sudo gem install cocoapods" >&2; exit 1; }
command -v xcodebuild >/dev/null || { echo "未找到 xcodebuild，请安装 Xcode。" >&2; exit 1; }

echo "==> 工程目录: $ROOT"
echo "==> 目标: App Store / TestFlight（export-method=app-store）"

if [[ "$SKIP_CLEAN" -eq 0 ]]; then
  echo "==> flutter clean"
  flutter clean
else
  echo "==> 跳过 flutter clean"
fi

echo "==> flutter pub get"
flutter pub get

echo "==> pod install"
(
  cd ios
  pod install
)

BUILD_ARGS=(build ipa --release --export-method=app-store)
if [[ -n "$BUILD_NAME" ]]; then
  BUILD_ARGS+=(--build-name="$BUILD_NAME")
fi
if [[ -n "$BUILD_NUMBER" ]]; then
  BUILD_ARGS+=(--build-number="$BUILD_NUMBER")
fi

echo "==> flutter ${BUILD_ARGS[*]}"
flutter "${BUILD_ARGS[@]}"

IPA_DIR="$ROOT/build/ios/ipa"
IPA_FILE="$(find "$IPA_DIR" -maxdepth 1 -name '*.ipa' -print 2>/dev/null | head -n 1 || true)"

if [[ -z "$IPA_FILE" || ! -f "$IPA_FILE" ]]; then
  echo "错误：未找到 IPA。请检查上方构建日志。期望目录: $IPA_DIR" >&2
  exit 1
fi

echo ""
echo "✅ 打包完成"
echo "   IPA: $IPA_FILE"
ls -lh "$IPA_FILE"
echo ""
echo "下一步（TestFlight）："
echo "  1) 打开 Apple Transporter 上传该 IPA，或"
echo "  2) open ios/Runner.xcworkspace → Product → Archive → Distribute → App Store Connect"
echo "  3) 到 App Store Connect → TestFlight 等待处理完成后添加测试员"
echo ""
echo "也可再次运行并加上 --upload（需配置 APP_STORE_CONNECT_API_* 环境变量）自动上传。"

if [[ "$DO_UPLOAD" -eq 1 ]]; then
  KEY_ID="${APP_STORE_CONNECT_API_KEY:-}"
  ISSUER_ID="${APP_STORE_CONNECT_ISSUER_ID:-}"
  KEY_PATH="${APP_STORE_CONNECT_API_KEY_PATH:-}"

  if [[ -z "$KEY_ID" || -z "$ISSUER_ID" ]]; then
    echo "错误：--upload 需要环境环境变量 APP_STORE_CONNECT_API_KEY 与 APP_STORE_CONNECT_ISSUER_ID" >&2
    exit 1
  fi
  if [[ -z "$KEY_PATH" ]]; then
    KEY_PATH="$HOME/.appstoreconnect/private_keys/AuthKey_${KEY_ID}.p8"
  fi
  if [[ ! -f "$KEY_PATH" ]]; then
    echo "错误：找不到 API 私钥: $KEY_PATH" >&2
    exit 1
  fi

  echo "==> 上传到 App Store Connect（TestFlight）…"
  # xcrun notary / altool 旧接口；推荐使用 apple 官方的 API Key 方式
  xcrun altool --upload-app \
    --type ios \
    --file "$IPA_FILE" \
    --apiKey "$KEY_ID" \
    --apiIssuer "$ISSUER_ID"

  echo "✅ 上传命令已执行。请到 App Store Connect → TestFlight 查看处理状态。"
fi
