#!/usr/bin/env bash
# build-macos.sh — 在 macOS 上构建并打包 dmg。
# CMake 已接入 qt_generate_deploy_qml_app_script，安装时自动执行
# 等价于 macdeployqt 的收编（Qt 框架、插件、QML 导入都进 .app）。
#
# 用法：
#   QTDIR=$HOME/Qt/6.8.0/macos ./scripts/build-macos.sh
set -euo pipefail

SRC="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="${BUILD_DIR:-$SRC/build-macos}"
PREFIX="${PREFIX:-$SRC/artifacts/macos/macos-staging}"
DMG="$SRC/artifacts/macos/gdei-auth-client-macos.dmg"
OCR_RUNTIME="${GDEI_OCR_RUNTIME_DIR:-$SRC/artifacts/macos/ocr-runtime}"

CMAKE_ARGS=(-S "$SRC" -B "$BUILD" -G Ninja -DCMAKE_BUILD_TYPE=Release
            -DCMAKE_INSTALL_PREFIX="$PREFIX"
            -DGDEI_OCR_RUNTIME_DIR="$OCR_RUNTIME")
if [ -n "${QTDIR:-}" ]; then
  CMAKE_ARGS+=(-DCMAKE_PREFIX_PATH="$QTDIR")
fi
# 额外 CMake 参数（空格分隔），供 CI 指定 -DCMAKE_OSX_ARCHITECTURES=arm64。
# Extra CMake args (space-separated); CI uses it to pass -DCMAKE_OSX_ARCHITECTURES=arm64.
if [ -n "${GDEI_CMAKE_ARGS:-}" ]; then
  read -r -a _extra_args <<< "$GDEI_CMAKE_ARGS"
  CMAKE_ARGS+=("${_extra_args[@]}")
fi

if [ "${GDEI_SKIP_OCR_RUNTIME:-0}" != "1" ]; then
  echo "==> 准备 OCR 运行时 Provision OCR runtime"
  GDEI_OCR_RUNTIME_DIR="$OCR_RUNTIME" bash "$SRC/scripts/provision-ocr-runtime-macos.sh"
elif [ ! -x "$OCR_RUNTIME/bin/python3" ]; then
  echo "WARN: OCR runtime missing; DMG will fall back to a local Python installation."
fi

echo "==> 配置 Configure"
cmake "${CMAKE_ARGS[@]}"

echo "==> 编译 Build"
cmake --build "$BUILD"

echo "==> 部署 (macdeployqt 等效步骤由 CMake 自动完成)"
# 在临时目录完成安装/部署：部分工作区挂载会让 install_name_tool 的
# 临时文件 rename 失败，导致 Qt 框架仍指向 Homebrew 且签名失效。
# Deploy in a temp dir first; some workspace mounts break the rename used by
# install_name_tool, which leaves Homebrew paths and invalid signatures behind.
STAGE="$(mktemp -d "${TMPDIR:-/tmp}/gdei-auth-client-install.XXXXXX")"
trap 'rm -rf "$STAGE"' EXIT
# Finder/Spotlight 可能在删除期间重建 .DS_Store，导致 rm -rf 报 "Directory not empty"。
# Finder/Spotlight can recreate .DS_Store mid-delete, making rm -rf fail spuriously.
for _attempt in 1 2 3; do
  rm -rf "$PREFIX" 2>/dev/null && break
  sleep 1
done
if [ -d "$PREFIX" ]; then
  echo "ERROR: failed to clear $PREFIX" >&2
  exit 1
fi
cmake --install "$BUILD" --prefix "$STAGE"

STAGED_APP="$(find "$STAGE" -maxdepth 2 -name 'gdei-auth-client.app' -print -quit)"
if [ -z "$STAGED_APP" ]; then
  echo "ERROR: gdei-auth-client.app not found under $STAGE" >&2
  exit 1
fi

mkdir -p "$PREFIX"
ditto "$STAGED_APP" "$PREFIX/gdei-auth-client.app"
APP="$PREFIX/gdei-auth-client.app"
if [ ! -d "$APP" ]; then
  echo "ERROR: failed to copy gdei-auth-client.app to $PREFIX" >&2
  exit 1
fi
codesign --verify --deep --strict "$APP"

echo "==> 制作 dmg"
mkdir -p "$(dirname "$DMG")"
rm -f "$DMG"
hdiutil create -volname "gdei-auth-client" -srcfolder "$APP" -ov -format UDZO "$DMG"

echo
echo "完成: $DMG"
echo "打开 dmg 后把 gdei-auth-client.app 拖入应用程序即可运行。"
