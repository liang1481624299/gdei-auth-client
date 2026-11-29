#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
GDEI 验证码 OCR 侧车桥接 / Captcha OCR sidecar bridge.

常驻 CPython 进程；C++ 侧经 stdin/stdout 用行分隔 JSON 驱动。
Resident CPython process driven by the C++ side over stdin/stdout using
line-delimited JSON frames.

协议 / Protocol:
  C++ -> Python:
    {"id": "<str>", "method": "ocr", "image": "<base64 jpeg/png bytes>",
     "beta": false}
    {"id": "<str>", "method": "ping"}
  Python -> C++:
    {"id": "<str>", "ok": true,  "text": "<recognized code>"}
    {"id": "<str>", "ok": false, "error": "<code>", "message": "<detail>"}

DdddOcr 实例在首次 OCR 请求时惰性创建并复用；模块缺失、初始化失败、
识别异常一律回 ok=false，进程保持存活，供 C++ 侧重试。
The DdddOcr instance is created lazily on first use and reused. Missing
module, init failure and recognition errors are reported as ok=false; the
process stays alive so the C++ side can retry after a captcha refresh.

边界 / Boundary: 本脚本只做离线本地图片识别，不上传图片、不访问外网；
ddddocr 为本地 onnxruntime 推理。Android 不携带本侧车。
Offline local recognition only: no image upload, no outbound network call.
"""

import base64
import json
import sys

_ocr = None
_init_error = None


def _load_ocr(beta: bool):
    """惰性加载并复用 DdddOcr 单例 / Lazily load and reuse the OCR singleton."""
    global _ocr, _init_error
    if _ocr is not None:
        return _ocr
    if _init_error is not None:
        raise _init_error
    try:
        import ddddocr
        # det=False 只启用文字识别；show_ad=False 关闭启动广告输出。
        # det=False: text OCR only; show_ad=False suppresses startup banner.
        _ocr = ddddocr.DdddOcr(det=False, ocr=True, beta=beta, show_ad=False)
    except Exception as exc:  # noqa: BLE001 - sidecar must never kill the loop
        _init_error = exc
        raise
    return _ocr


def _respond(payload: dict) -> None:
    sys.stdout.write(json.dumps(payload, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def _handle_ocr(req: dict) -> None:
    req_id = str(req.get("id", ""))
    image_b64 = str(req.get("image", ""))
    if not image_b64:
        _respond({"id": req_id, "ok": False, "error": "empty-image"})
        return
    try:
        image = base64.b64decode(image_b64)
        if not image:
            _respond({"id": req_id, "ok": False, "error": "empty-image"})
            return
        ocr = _load_ocr(bool(req.get("beta", False)))
        text = ocr.classification(image)
        _respond({"id": req_id, "ok": True, "text": str(text or "").strip()})
    except ModuleNotFoundError as exc:
        _respond({"id": req_id, "ok": False, "error": "no-module",
                  "message": str(exc)})
    except Exception as exc:  # noqa: BLE001
        _respond({"id": req_id, "ok": False, "error": "ocr-failed",
                  "message": str(exc)})


def main() -> None:
    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue
        try:
            req = json.loads(line)
        except json.JSONDecodeError:
            _respond({"id": "", "ok": False, "error": "bad-json"})
            continue

        method = str(req.get("method", "ocr"))
        req_id = str(req.get("id", ""))
        if method == "ping":
            _respond({"id": req_id, "ok": True, "text": "pong"})
            continue
        if method != "ocr":
            _respond({"id": req_id, "ok": False, "error": "unknown-method"})
            continue
        _handle_ocr(req)


if __name__ == "__main__":
    main()
