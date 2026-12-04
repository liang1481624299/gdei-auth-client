// src/core/OcrBridge.cpp
#include "core/OcrBridge.hpp"

#include "core/ConfigStore.hpp"
#include "core/Logger.hpp"

#include <QCoreApplication>
#include <QDateTime>
#include <QDir>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QProcessEnvironment>
#include <QTimer>

namespace gdei {
namespace {

// 单请求超时：模型首次加载较慢，给 8s；后续识别为本地 CPU 推理。
// Per-request timeout: first model load is slow, allow 8s; later calls are local CPU.
constexpr int kRequestTimeoutMs = 8000;

} // namespace

OcrBridge::OcrBridge(ConfigStore* config, Logger* logger, QObject* parent)
    : QObject(parent), m_config(config), m_log(logger) {
    m_timeout = new QTimer(this);
    m_timeout->setSingleShot(true);
    connect(m_timeout, &QTimer::timeout, this, &OcrBridge::onTimeout);
}

bool OcrBridge::available() const {
#ifdef Q_OS_ANDROID
    return false; // Android 不携带 CPython 侧车 / No CPython sidecar on Android.
#else
    return m_available && m_config && m_config->ocrEnabled();
#endif
}

bool OcrBridge::busy() const {
    return !m_pending.isEmpty();
}

void OcrBridge::recognize(const QString& requestId, const QString& imageDataUrl) {
    if (m_config && !m_config->ocrEnabled()) {
        emit recognized(requestId, QString(), QStringLiteral("disabled"));
        return;
    }
#ifdef Q_OS_ANDROID
    emit recognized(requestId, QString(), QStringLiteral("unsupported"));
    return;
#else
    if (imageDataUrl.trimmed().isEmpty()) {
        emit recognized(requestId, QString(), QStringLiteral("empty-image"));
        return;
    }

    ensureStarted();
    // QProcess 刚 start() 时处于 Starting，需一并放行，待其就绪后写入帧。
    // Right after start() the process is in Starting state; allow it so the
    // frame is queued until the process becomes ready.
    if (!m_proc || (m_proc->state() != QProcess::Running &&
                    m_proc->state() != QProcess::Starting)) {
        emit recognized(requestId, QString(), QStringLiteral("unavailable"));
        return;
    }

    const QString payload = stripDataUrl(imageDataUrl);
    if (payload.isEmpty()) {
        emit recognized(requestId, QString(), QStringLiteral("empty-image"));
        return;
    }

    const QString seq = QString::number(++m_seq);
    m_pending.insert(seq, Pending{requestId, QDateTime::currentMSecsSinceEpoch()});

    QJsonObject req;
    req.insert(QStringLiteral("id"), seq);
    req.insert(QStringLiteral("method"), QStringLiteral("ocr"));
    req.insert(QStringLiteral("image"), payload);
    req.insert(QStringLiteral("beta"), false);

    const QByteArray frame = QJsonDocument(req).toJson(QJsonDocument::Compact) + '\n';
    m_proc->write(frame);
    m_timeout->start(kRequestTimeoutMs);
    emit busyChanged();
#endif
}

void OcrBridge::ensureStarted() {
    if (m_proc && m_proc->state() != QProcess::NotRunning)
        return;
    restart();
}

void OcrBridge::restart() {
    if (m_proc) {
        disconnect(m_proc, nullptr, this, nullptr);
        m_proc->deleteLater();
        m_proc = nullptr;
    }
    failPending(QStringLiteral("process-restart"));

    const QString exe = pythonExecutable();
    const QString script = bridgeScript();
    if (exe.isEmpty() || !QFileInfo::exists(script)) {
        setAvailable(false);
        if (m_log) m_log->warning(QStringLiteral("OCR sidecar: python/script not found"));
        return;
    }

    m_proc = new QProcess(this);
    QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
    env.insert(QStringLiteral("PYTHONIOENCODING"), QStringLiteral("utf-8"));
    m_proc->setProcessEnvironment(env);
    m_proc->setProgram(exe);
    m_proc->setArguments({script});

    connect(m_proc, &QProcess::readyReadStandardOutput, this, &OcrBridge::onStdout);
    connect(m_proc, &QProcess::finished, this, &OcrBridge::onProcessFinished);
    connect(m_proc, &QProcess::errorOccurred, this, &OcrBridge::onProcessError);

    m_proc->start();
    m_startAttempted = true;
    // 进程拉起即视为可用；若后续报缺模块/退出/崩溃，再降级置 false。
    // Provisionally available after spawn; downgrade on missing module, exit
    // or crash reported later.
    setAvailable(true);
    if (m_log) m_log->info(QStringLiteral("OCR sidecar started: %1 %2").arg(exe, script));
}

void OcrBridge::onStdout() {
    if (!m_proc) return;
    m_stdoutBuffer += m_proc->readAllStandardOutput();

    while (true) {
        const int nl = m_stdoutBuffer.indexOf('\n');
        if (nl < 0) break;
        const QByteArray line = m_stdoutBuffer.left(nl);
        m_stdoutBuffer.remove(0, nl + 1);

        const QJsonDocument doc = QJsonDocument::fromJson(line);
        if (!doc.isObject()) continue;
        const QJsonObject obj = doc.object();
        const QString seq = obj.value(QStringLiteral("id")).toString();
        const auto it = m_pending.find(seq);
        if (it == m_pending.end()) continue;

        const Pending pending = it.value();
        m_pending.erase(it);

        const bool ok = obj.value(QStringLiteral("ok")).toBool();
        if (ok) {
            emit recognized(pending.requestId,
                            obj.value(QStringLiteral("text")).toString(),
                            QString());
        } else {
            const QString error = obj.value(QStringLiteral("error")).toString();
            // 缺模块属于运行时不可用：标记降级，后续请求不再反复拉起。
            // Missing module means the runtime is unavailable; mark degraded.
            if (error == QLatin1String("no-module"))
                setAvailable(false);
            emit recognized(pending.requestId, QString(), error);
        }
        if (m_pending.isEmpty())
            m_timeout->stop();
        emit busyChanged();
    }
}

void OcrBridge::onProcessFinished(int exitCode, int exitStatus) {
    Q_UNUSED(exitCode);
    Q_UNUSED(exitStatus);
    failPending(QStringLiteral("process-exited"));
    setAvailable(false);
    m_stdoutBuffer.clear();
}

void OcrBridge::onProcessError() {
    failPending(QStringLiteral("process-error"));
    setAvailable(false);
}

void OcrBridge::onTimeout() {
    failPending(QStringLiteral("timeout"));
    restart();
}

void OcrBridge::failPending(const QString& error) {
    if (m_pending.isEmpty()) return;
    const auto pending = m_pending.values();
    m_pending.clear();
    for (const Pending& p : pending)
        emit recognized(p.requestId, QString(), error);
    m_timeout->stop();
    emit busyChanged();
}

void OcrBridge::setAvailable(bool v) {
    if (m_available == v) return;
    m_available = v;
    emit availableChanged();
}

QString OcrBridge::pythonExecutable() const {
    const QByteArray env = qgetenv("GDEI_OCR_PYTHON");
    if (!env.isEmpty())
        return QString::fromLocal8Bit(env);

#ifdef Q_OS_WIN
    const QString exe = QStringLiteral("python.exe");
#else
    const QString exe = QStringLiteral("python3");
#endif
#ifdef Q_OS_MACOS
    // macOS .app：独立 Python 运行时装在 Contents/Resources/python。
    // macOS bundle: the standalone runtime lives in Contents/Resources/python.
    const QStringList bundledCandidates = {
        QCoreApplication::applicationDirPath()
            + QStringLiteral("/../Resources/python/bin/") + exe,
        QCoreApplication::applicationDirPath()
            + QStringLiteral("/../Frameworks/python/bin/") + exe,
    };
    for (const QString& candidate : bundledCandidates) {
        if (QFileInfo::exists(candidate))
            return candidate;
    }
#endif
    const QString packaged = QCoreApplication::applicationDirPath()
                             + QStringLiteral("/python/") + exe;
    if (QFileInfo::exists(packaged))
        return packaged;

    const QString home = QDir::homePath();
#ifdef Q_OS_WIN
    const QString dev = home + QStringLiteral("/.cache/gdei-toolchain/python/python.exe");
#else
    const QString dev = home + QStringLiteral("/.cache/gdei-toolchain/python/bin/") + exe;
#endif
    if (QFileInfo::exists(dev))
        return dev;

    return exe; // 交 PATH 解析 / Resolve via PATH.
}

QString OcrBridge::bridgeScript() const {
    const QString appDir = QCoreApplication::applicationDirPath();
    const QStringList candidates = {
        appDir + QStringLiteral("/scripts/python/ocr_bridge.py"),
        appDir + QStringLiteral("/../scripts/python/ocr_bridge.py"),
        appDir + QStringLiteral("/python/ocr_bridge.py"),
    };
    for (const QString& candidate : candidates) {
        if (QFileInfo::exists(candidate))
            return QDir::toNativeSeparators(candidate);
    }
    return QDir::toNativeSeparators(candidates.first());
}

QString OcrBridge::stripDataUrl(const QString& imageDataUrl) {
    QString text = imageDataUrl.trimmed();
    const int comma = text.indexOf(',');
    if (comma >= 0 && text.startsWith(QStringLiteral("data:")))
        text = text.mid(comma + 1);
    return text;
}

} // namespace gdei
