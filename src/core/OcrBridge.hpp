// src/core/OcrBridge.hpp
// 验证码 OCR 侧车桥接 / Captcha OCR sidecar bridge.
//
// 形态 / Shape: 子进程侧车（subprocess sidecar）。C++ 拉起常驻 CPython 进程跑
// ddddocr，经 stdin/stdout 行分隔 JSON 帧交互；不链接 Python.h、不嵌入解释器。
// Spawns a resident CPython process for ddddocr, talking line-delimited JSON over
// stdio; no Python.h linkage, no in-process interpreter embedding.
//
// 降级 / Degradation: 找不到 Python、缺 ddddocr 模块、进程崩溃或超时，统一回退
// 为手动输入；OCR 结果只回填输入框，不自动提交登录。
// Missing runtime/module, crash or timeout degrades to manual entry; results are
// prefilled only, the client never auto-submits login from OCR.
#ifndef GDEI_OCR_BRIDGE_HPP
#define GDEI_OCR_BRIDGE_HPP

#include <QObject>
#include <QHash>
#include <QString>

class QProcess;
class QTimer;

namespace gdei {

class ConfigStore;
class Logger;

class OcrBridge : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool available READ available NOTIFY availableChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)

public:
    OcrBridge(ConfigStore* config, Logger* logger, QObject* parent = nullptr);

    bool available() const;
    bool busy() const;

    // 识别 data URL（data:image/...;base64,....）或裸 base64 图片字节。
    // Recognize a data URL or bare base64 image bytes. requestId 原样回传，供 UI 区分
    // 来源（账户门户 / 设备门户）。
    Q_INVOKABLE void recognize(const QString& requestId, const QString& imageDataUrl);

signals:
    void availableChanged();
    void busyChanged();
    // 识别完成：error 为空串表示成功，text 为回填文本；否则 error 为失败码。
    // Finished: empty error means success with text filled; otherwise error is a code.
    void recognized(QString requestId, QString text, QString error);

private slots:
    void onStdout();
    void onProcessFinished(int exitCode, int exitStatus);
    void onProcessError();
    void onTimeout();

private:
    struct Pending {
        QString requestId;
        qint64 startedMs = 0;
    };

    void ensureStarted();
    void restart();
    void failPending(const QString& error);
    void setAvailable(bool v);
    QString pythonExecutable() const;
    QString bridgeScript() const;
    static QString stripDataUrl(const QString& imageDataUrl);

    ConfigStore* m_config;
    Logger* m_log;
    QProcess* m_proc = nullptr;
    QTimer* m_timeout = nullptr;
    QHash<QString, Pending> m_pending; // 内部序号 -> 待决请求 / seq -> pending
    QByteArray m_stdoutBuffer;
    bool m_available = false;
    bool m_startAttempted = false;
    qint64 m_seq = 0;
};

} // namespace gdei

#endif // GDEI_OCR_BRIDGE_HPP
