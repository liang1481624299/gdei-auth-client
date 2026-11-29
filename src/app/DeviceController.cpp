// src/app/DeviceController.cpp
#include "app/DeviceController.hpp"
#include "core/ConfigStore.hpp"
#include "core/DevicePortalClient.hpp"
#include "core/I18n.hpp"
#include "core/Logger.hpp"
#include "core/OcrBridge.hpp"

namespace gdei {

DeviceController::DeviceController(ConfigStore* config, Logger* logger, I18n* i18n,
                                   OcrBridge* ocr, QObject* parent)
    : QObject(parent),
      m_cfg(config),
      m_dev(new DevicePortalClient(config, logger, this)),
      m_i18n(i18n),
      m_ocr(ocr) {
    connect(m_dev, &DevicePortalClient::authenticatedChanged,
            this, &DeviceController::authenticatedChanged);
    connect(m_dev, &DevicePortalClient::busyChanged,
            this, &DeviceController::busyChanged);
    connect(m_dev, &DevicePortalClient::devicesChanged,
            this, &DeviceController::devicesChanged);
    connect(m_dev, &DevicePortalClient::captchaImageChanged,
            this, &DeviceController::captchaImageChanged);
    connect(m_dev, &DevicePortalClient::captchaImageChanged,
            this, &DeviceController::onCaptchaImageArrived);
    connect(m_dev, &DevicePortalClient::lastMessageChanged,
            this, &DeviceController::lastMessageChanged);
    connect(m_dev, &DevicePortalClient::loginFinished,
            this, &DeviceController::loginFinished);
    connect(m_dev, &DevicePortalClient::loginFinished,
            this, &DeviceController::onLoginFinished);
    if (m_ocr) {
        connect(m_ocr, &OcrBridge::recognized,
                this, &DeviceController::onOcrRecognized);
    }
    if (m_i18n) {
        connect(m_i18n, &I18n::langChanged, this, &DeviceController::lastMessageChanged);
    }
}

bool DeviceController::authenticated() const { return m_dev->authenticated(); }
bool DeviceController::busy() const { return m_dev->busy(); }
QVariantList DeviceController::devices() const { return m_dev->devices(); }
QString DeviceController::captchaImage() const { return m_dev->captchaImage(); }
QString DeviceController::lastMessage() const {
    return m_i18n ? m_i18n->localize(m_dev->lastMessage()) : m_dev->lastMessage();
}
bool DeviceController::silentActive() const { return m_silentActive; }
bool DeviceController::needsManual() const { return m_needsManual; }

void DeviceController::fetchCaptcha() { m_dev->fetchCaptcha(); }
void DeviceController::loginWithCode(const QString& code) { m_dev->loginWithCode(code); }
void DeviceController::refreshDevices() { m_dev->refreshDevices(); }
void DeviceController::clearSession() {
    m_dev->clearSession();
    m_silentActive = false;
    m_needsManual = false;
    m_silentRetries = 0;
    emit silentActiveChanged();
    emit needsManualChanged();
}

void DeviceController::startSilentLogin() {
    // 前置条件：已登录本地会话、账号口令齐备、OCR 开关开启且侧车可用；
    // 任一不满足直接转人工，不在后台空跑。
    // Prerequisites: local session signed in, credentials present, OCR enabled and alive.
    if (authenticated() || m_silentActive) {
        return;
    }
    if (!m_cfg || m_cfg->username().isEmpty() || m_cfg->password().isEmpty()) {
        setNeedsManual(true);
        return;
    }
    // 不在此处按 available() 门禁：侧车进程首次识别时才懒启动，冷启动 available 仍为
    // false；运行时缺失会在 recognize 回退错误码，由 onOcrRecognized 降级手输。
    // Do not gate on available() here: the sidecar spawns lazily on first recognize;
    // a missing runtime reports an error code and onOcrRecognized falls back to manual.
    if (!m_cfg->ocrEnabled() || !m_ocr) {
        setNeedsManual(true);
        return;
    }
    m_silentRetries = 0;
    setNeedsManual(false);
    setSilentActive(true);
    m_dev->fetchCaptcha();
}

void DeviceController::onCaptchaImageArrived() {
    if (!m_silentActive || !m_ocr) {
        return;
    }
    const QString img = m_dev->captchaImage();
    if (img.length() > 0) {
        m_ocr->recognize(QStringLiteral("device"), img);
    }
}

void DeviceController::onOcrRecognized(const QString& requestId, const QString& text,
                                      const QString& error) {
    if (!m_silentActive || requestId != QStringLiteral("device")) {
        return;
    }
    // 识别失败或结果为空：不再重试 OCR，直接降级手输。
    // OCR failure / empty result: stop and fall back to manual entry.
    if (error != QStringLiteral("") || text.trimmed().isEmpty()) {
        failSilent();
        return;
    }
    m_dev->loginWithCode(text.trimmed());
}

void DeviceController::onLoginFinished(bool ok, const QString&) {
    if (!m_silentActive) {
        return;
    }
    if (ok) {
        setSilentActive(false);
        m_needsManual = false;
        emit needsManualChanged();
        return;
    }
    // 登录被拒：最多自动重试一次（门户侧已刷新验证码）；二次失败即转人工。
    // Rejected: one automatic retry against the fresh captcha; then fall back to manual.
    if (m_silentRetries < kMaxSilentRetries) {
        ++m_silentRetries;
        m_dev->fetchCaptcha();
    } else {
        failSilent();
    }
}

void DeviceController::setSilentActive(bool v) {
    if (m_silentActive == v) {
        return;
    }
    m_silentActive = v;
    emit silentActiveChanged();
}

void DeviceController::setNeedsManual(bool v) {
    if (m_needsManual == v) {
        return;
    }
    m_needsManual = v;
    emit needsManualChanged();
}

void DeviceController::failSilent() {
    setSilentActive(false);
    setNeedsManual(true);
}

} // namespace gdei
