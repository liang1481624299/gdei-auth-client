// src/app/DeviceController.hpp
// 设备控制器 / Device controller: exposes self-service device client to QML.
#ifndef GDEI_DEVICE_CONTROLLER_HPP
#define GDEI_DEVICE_CONTROLLER_HPP

#include <QObject>
#include <QString>
#include <QVariantList>

namespace gdei {

class ConfigStore;
class Logger;
class I18n;
class DevicePortalClient;
class OcrBridge;

class DeviceController : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool authenticated READ authenticated NOTIFY authenticatedChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(QVariantList devices READ devices NOTIFY devicesChanged)
    Q_PROPERTY(QString captchaImage READ captchaImage NOTIFY captchaImageChanged)
    Q_PROPERTY(QString lastMessage READ lastMessage NOTIFY lastMessageChanged)
    // 静默自动登录进行中：后台拉码→OCR→提交，界面给进度态，不展开手输表单。
    // Silent auto-login in flight: fetch captcha → OCR → submit in background.
    Q_PROPERTY(bool silentActive READ silentActive NOTIFY silentActiveChanged)
    // 静默链路已放弃，需要人工输入验证码兜底。
    // Silent chain gave up; fall back to the manual captcha form.
    Q_PROPERTY(bool needsManual READ needsManual NOTIFY needsManualChanged)

public:
    DeviceController(ConfigStore* config, Logger* logger, I18n* i18n,
                     OcrBridge* ocr, QObject* parent = nullptr);

    bool authenticated() const;
    bool busy() const;
    QVariantList devices() const;
    QString captchaImage() const;
    QString lastMessage() const;
    bool silentActive() const;
    bool needsManual() const;

    Q_INVOKABLE void fetchCaptcha();
    Q_INVOKABLE void loginWithCode(const QString& code);
    Q_INVOKABLE void refreshDevices();
    Q_INVOKABLE void clearSession();
    // 进入设备页时后台自动走一遍「拉码→识别→提交」；不满足前置条件则直接降级手输。
    // Kick the background silent chain on page entry; degrades to manual when prerequisites miss.
    Q_INVOKABLE void startSilentLogin();

signals:
    void authenticatedChanged();
    void busyChanged();
    void devicesChanged();
    void captchaImageChanged();
    void lastMessageChanged();
    void loginFinished(bool ok, QString message);
    void silentActiveChanged();
    void needsManualChanged();

private slots:
    void onCaptchaImageArrived();
    void onOcrRecognized(const QString& requestId, const QString& text, const QString& error);
    void onLoginFinished(bool ok, const QString& message);

private:
    void setSilentActive(bool v);
    void setNeedsManual(bool v);
    void failSilent();

    ConfigStore* m_cfg;
    DevicePortalClient* m_dev;
    I18n* m_i18n;
    OcrBridge* m_ocr;
    bool m_silentActive = false;
    bool m_needsManual = false;
    int m_silentRetries = 0;
    // 静默链路最多自动重试一次：二次失败即停手转人工，避免撞门户登录失败次数。
    // At most one silent retry; stop and fall back after the second failure to avoid lockout.
    static constexpr int kMaxSilentRetries = 1;
};

} // namespace gdei

#endif // GDEI_DEVICE_CONTROLLER_HPP
