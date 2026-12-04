#!/usr/bin/env bash
# provision-ocr-runtime-macos.sh — 准备可随 .app 分发的 OCR Python 运行时。
# Prepare a relocatable OCR Python runtime for the macOS app bundle.
#
# 产物目录默认 artifacts/macos/ocr-runtime，构建脚本会把它安装到
# Contents/Frameworks/python，OcrBridge 运行时优先使用该解释器。
# Output defaults to artifacts/macos/ocr-runtime; build-macos.sh installs it into
# Contents/Frameworks/python and OcrBridge prefers that bundled interpreter.
set -euo pipefail

SRC="$(cd "$(dirname "$0")/.." && pwd)"
RUNTIME_DIR="${GDEI_OCR_RUNTIME_DIR:-$SRC/artifacts/macos/ocr-runtime}"
REQUIREMENTS="$SRC/scripts/python/requirements-ocr.txt"
MARKER="$RUNTIME_DIR/.gdei-ocr-runtime"

PY_VERSION="3.12.16"
PBS_TAG="20261201"
PBS_BASE="https://github.com/astral-sh/python-build-standalone/releases/download/$PBS_TAG"

case "$(uname -m)" in
  arm64) PBS_ARCH="aarch64" ;;
  x86_64) PBS_ARCH="x86_64" ;;
  *)
    echo "ERROR: unsupported macOS architecture: $(uname -m)" >&2
    exit 1
    ;;
esac

if [ -x "$RUNTIME_DIR/bin/python3" ] && [ -f "$MARKER" ] \
   && grep -q "python=$PY_VERSION" "$MARKER"; then
  echo "==> OCR runtime already provisioned: $RUNTIME_DIR"
  exit 0
fi

if [ ! -f "$REQUIREMENTS" ]; then
  echo "ERROR: missing $REQUIREMENTS" >&2
  exit 1
fi

ARCHIVE="cpython-${PY_VERSION}+${PBS_TAG}-${PBS_ARCH}-apple-darwin-install_only_stripped.tar.gz"
URL="$PBS_BASE/$ARCHIVE"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/gdei-ocr-runtime.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

echo "==> 下载独立 Python Downloading standalone Python"
echo "    $URL"
curl -L --fail --retry 3 --silent --show-error -o "$TMP/python.tar.gz" "$URL"

echo "==> 解包 Extracting"
rm -rf "$RUNTIME_DIR"
mkdir -p "$RUNTIME_DIR"
tar -xzf "$TMP/python.tar.gz" -C "$RUNTIME_DIR" --strip-components=1

echo "==> 安装 OCR 依赖 Installing OCR dependencies"
"$RUNTIME_DIR/bin/python3" -m pip install --no-cache-dir --disable-pip-version-check \
  -r "$REQUIREMENTS"

# 只保留默认 OCR 需要的资源：sidecar 使用 det=false、beta=false，
# 因此 common.onnx（beta）与 common_det.onnx（检测）不随包分发。
# The sidecar uses det=false / beta=false, so the beta and detection models
# are not shipped.
rm -f "$RUNTIME_DIR/lib/python3.12/site-packages/ddddocr/common.onnx"
rm -f "$RUNTIME_DIR/lib/python3.12/site-packages/ddddocr/common_det.onnx"

echo "==> 裁剪运行时 Trimming runtime"
rm -rf "$RUNTIME_DIR/include" "$RUNTIME_DIR/share"
rm -rf "$RUNTIME_DIR/lib/python3.12/ensurepip"
rm -rf "$RUNTIME_DIR/lib/python3.12/idlelib"
rm -rf "$RUNTIME_DIR/lib/python3.12/lib2to3"
rm -rf "$RUNTIME_DIR/lib/python3.12/pydoc_data"
rm -rf "$RUNTIME_DIR/lib/python3.12/tkinter"
rm -rf "$RUNTIME_DIR/lib/python3.12/test"
rm -rf "$RUNTIME_DIR/lib/python3.12/config-3.12-darwin"
rm -rf "$RUNTIME_DIR/lib/tcl9.0" "$RUNTIME_DIR/lib/tk9.0"
rm -rf "$RUNTIME_DIR/lib/itcl4.3.8" "$RUNTIME_DIR/lib/thread3.0.6"
rm -f "$RUNTIME_DIR/lib/libtcl9.0.dylib"
rm -f "$RUNTIME_DIR/lib/libtcl9tk9.0.dylib"
rm -f "$RUNTIME_DIR/lib/libtk9.0.dylib"
rm -rf "$RUNTIME_DIR/lib/python3.12/site-packages/pip"
rm -rf "$RUNTIME_DIR/lib/python3.12/site-packages/pip-"*.dist-info
rm -rf "$RUNTIME_DIR/lib/python3.12/site-packages/setuptools"
rm -rf "$RUNTIME_DIR/lib/python3.12/site-packages/setuptools-"*.dist-info
rm -rf "$RUNTIME_DIR/lib/python3.12/site-packages/wheel"
rm -rf "$RUNTIME_DIR/lib/python3.12/site-packages/wheel-"*.dist-info
find "$RUNTIME_DIR/lib/python3.12/site-packages" -type d -name tests -prune -exec rm -rf {} +
rm -f "$RUNTIME_DIR/bin/idle3.12" "$RUNTIME_DIR/bin/pip" "$RUNTIME_DIR/bin/pip3" \
      "$RUNTIME_DIR/bin/pip3.12" "$RUNTIME_DIR/bin/pydoc3.12" \
      "$RUNTIME_DIR/bin/python3.12-config" "$RUNTIME_DIR/bin/f2py" \
      "$RUNTIME_DIR/bin/numpy-config" "$RUNTIME_DIR/bin/onnxruntime_test"
rm -f "$RUNTIME_DIR/bin/2to3" "$RUNTIME_DIR/bin/2to3-3.12" \
      "$RUNTIME_DIR/bin/idle3" "$RUNTIME_DIR/bin/pydoc3" \
      "$RUNTIME_DIR/bin/python3-config"
rm -rf "$RUNTIME_DIR/lib/pkgconfig"

echo "==> 冒烟测试 Smoke test"
"$RUNTIME_DIR/bin/python3" - <<'PY'
import ddddocr
import onnxruntime

DDD = ddddocr.DdddOcr(det=False, ocr=True, beta=False, show_ad=False)
print("ddddocr + onnxruntime", onnxruntime.__version__, "ready")
PY

cat > "$MARKER" <<EOF
python=$PY_VERSION
tag=$PBS_TAG
arch=$PBS_ARCH
requirements=$(shasum -a 256 "$REQUIREMENTS" | awk '{print $1}')
EOF

echo "==> 完成 Done: $RUNTIME_DIR ($(du -sh "$RUNTIME_DIR" | awk '{print $1}'))"
