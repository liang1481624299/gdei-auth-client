// src/app/NetworkScoreController.cpp
#include "app/NetworkScoreController.hpp"

#include "app/AuthController.hpp"
#include "core/Constants.hpp"

#include <QCoreApplication>
#include <QDateTime>
#include <QJsonArray>
#include <QJsonDocument>
#include <QSettings>
#include <QTimer>

#include <cmath>

namespace gdei {

namespace {
constexpr char kSettingsPrefix[] = "networkScore/";
}

NetworkScoreController::NetworkScoreController(AuthController* auth, QObject* parent)
    : QObject(parent), m_auth(auth) {
    load();

    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    m_lastAccountedMs = now;
    m_online = m_auth && m_auth->online();
    m_onlineSinceMs = m_online ? now : 0;

    if (m_auth) {
        connect(m_auth, &AuthController::onlineChanged,
                this, &NetworkScoreController::onOnlineChanged);
        connect(m_auth, &AuthController::probeFinished,
                this, &NetworkScoreController::onProbeFinished);
    }

    // 只用于刷新“稳定连接 X 小时 Y 分”文案与在线占比；不触发探测。
    // Only refreshes the duration label and uptime ratio; never triggers probes.
    m_tick = new QTimer(this);
    m_tick->setInterval(30 * 1000);
    connect(m_tick, &QTimer::timeout, this, &NetworkScoreController::onTick);
    m_tick->start();

    // 当日聚合落盘节奏：5 分钟；退出时再强制保存一次。
    // Persist aggregates every five minutes, with a forced save on quit.
    m_saveTimer = new QTimer(this);
    m_saveTimer->setInterval(5 * 60 * 1000);
    connect(m_saveTimer, &QTimer::timeout, this, &NetworkScoreController::save);
    m_saveTimer->start();
    if (auto* app = QCoreApplication::instance()) {
        connect(app, &QCoreApplication::aboutToQuit,
                this, &NetworkScoreController::save);
    }

    recompute();
    emit onlineDurationChanged();
}

// ---- 口径 / Scoring rules -------------------------------------------------

int NetworkScoreController::latencyPoints(double avgMs) {
    if (avgMs <= 50.0) return 30;
    if (avgMs <= 150.0)
        return qRound(15.0 + (150.0 - avgMs) / 100.0 * 15.0);
    if (avgMs <= 400.0)
        return qRound((400.0 - avgMs) / 250.0 * 15.0);
    return 0;
}

int NetworkScoreController::lossPoints(double lossPercent) {
    if (lossPercent <= 0.0) return 20;
    if (lossPercent >= 10.0) return 0;
    return qRound(20.0 - lossPercent * 2.0);
}

int NetworkScoreController::jitterPoints(double stddevMs) {
    if (stddevMs <= 10.0) return 10;
    if (stddevMs >= 100.0) return 0;
    return qRound(10.0 - (stddevMs - 10.0) / 90.0 * 10.0);
}

// ---- 采样与聚合 / Sampling and aggregation --------------------------------

void NetworkScoreController::onProbeFinished(bool online, qint64 rttMs, QString /*reason*/) {
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    rollDayIfNeeded();
    accountObservedTime(now);

    Sample sample;
    sample.atMs = now;
    sample.rttMs = static_cast<int>(qBound<qint64>(qint64(0), rttMs, qint64(600000)));
    sample.ok = online;
    m_samples.append(sample);
    if (m_samples.size() > kWindowSize)
        m_samples.remove(0, m_samples.size() - kWindowSize);

    if (!online) ++m_anomalyCount;

    recompute();
    save();
}

void NetworkScoreController::onOnlineChanged() {
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    rollDayIfNeeded();
    accountObservedTime(now);

    const bool online = m_auth && m_auth->online();
    if (online && !m_online)
        m_onlineSinceMs = now;
    else if (!online)
        m_onlineSinceMs = 0;
    m_online = online;

    recompute();
    emit onlineDurationChanged();
    save();
}

void NetworkScoreController::onTick() {
    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    if (rollDayIfNeeded())
        recompute();
    accountObservedTime(now);
    recompute();
    emit onlineDurationChanged();
}

void NetworkScoreController::accountObservedTime(qint64 nowMs) {
    if (m_lastAccountedMs <= 0) {
        m_lastAccountedMs = nowMs;
        return;
    }
    qint64 delta = nowMs - m_lastAccountedMs;
    m_lastAccountedMs = nowMs;
    if (delta <= 0) return;
    if (delta > kMaxAccrualMs) delta = kMaxAccrualMs;
    m_observedMs += delta;
    if (m_online) m_onlineMs += delta;
}

void NetworkScoreController::recompute() {
    int okCount = 0;
    int failCount = 0;
    double rttSum = 0.0;
    double rttSumSq = 0.0;
    for (const Sample& s : m_samples) {
        if (!s.ok) {
            ++failCount;
            continue;
        }
        ++okCount;
        rttSum += s.rttMs;
        rttSumSq += static_cast<double>(s.rttMs) * s.rttMs;
    }
    const int total = m_samples.size();

    const int oldLatency = m_latencyMs;
    const double oldLoss = m_lossPercent;
    const int oldJitter = m_jitterMs;
    const int oldScore = m_score;
    const QString oldGrade = m_grade;
    const QString oldTone = m_tone;
    const bool oldSampling = m_sampling;
    const int oldAnomalies = m_anomalyCount;

    if (okCount > 0) {
        const double mean = rttSum / okCount;
        m_latencyMs = static_cast<int>(qRound(mean));
        if (okCount >= 2) {
            double variance = rttSumSq / okCount - mean * mean;
            if (variance < 0.0) variance = 0.0;
            m_jitterMs = static_cast<int>(qRound(std::sqrt(variance)));
        } else {
            m_jitterMs = -1;
        }
    } else {
        m_latencyMs = -1;
        m_jitterMs = -1;
    }
    m_lossPercent = total > 0 ? (100.0 * failCount / total) : 0.0;

    double onlineRatio = 0.0;
    if (m_observedMs > 0)
        onlineRatio = static_cast<double>(m_onlineMs) / static_cast<double>(m_observedMs);
    else
        onlineRatio = m_online ? 1.0 : 0.0;
    onlineRatio = qBound(0.0, onlineRatio, 1.0);

    const int onlinePoints = static_cast<int>(qRound(onlineRatio * 40.0));
    const int latencyComponent = m_latencyMs >= 0 ? latencyPoints(m_latencyMs) : 0;
    // 没有样本时丢包率未知，记 0 分，不能当成“0% 丢包”白送 20 分。
    // With no samples loss is unknown and scores 0 rather than an unearned 20.
    const int lossComponent = total > 0 ? lossPoints(m_lossPercent) : 0;
    const int jitterComponent = m_jitterMs >= 0 ? jitterPoints(m_jitterMs) : 0;
    m_score = qBound(0, onlinePoints + latencyComponent + lossComponent + jitterComponent, 100);
    m_sampling = total < kMinSamples;

    if (m_sampling) {
        m_grade = tr("采样中 %1/%2").arg(total).arg(kMinSamples);
        m_tone = QStringLiteral("muted");
    } else if (m_score >= 90) {
        m_grade = tr("表现优秀");
        m_tone = QStringLiteral("success");
    } else if (m_score >= 75) {
        m_grade = tr("表现良好");
        m_tone = QStringLiteral("success");
    } else if (m_score >= 60) {
        m_grade = tr("表现一般");
        m_tone = QStringLiteral("warning");
    } else {
        m_grade = tr("需要关注");
        m_tone = QStringLiteral("danger");
    }

    if (oldScore != m_score || oldGrade != m_grade || oldTone != m_tone
        || oldSampling != m_sampling || oldLatency != m_latencyMs
        || oldLoss != m_lossPercent || oldJitter != m_jitterMs
        || oldAnomalies != m_anomalyCount) {
        emit scoreChanged();
    }
}

// ---- 在线时长 / Online duration -------------------------------------------

int NetworkScoreController::onlineDurationSeconds() const {
    if (!m_online || m_onlineSinceMs <= 0) return 0;
    const qint64 sec =
        (QDateTime::currentMSecsSinceEpoch() - m_onlineSinceMs) / 1000;
    return static_cast<int>(qMax<qint64>(0, sec));
}

QString NetworkScoreController::onlineDurationText() const {
    if (!m_online) return tr("当前离线");
    return formatDuration(onlineDurationSeconds());
}

QString NetworkScoreController::formatDuration(qint64 seconds) {
    if (seconds < 60) return tr("稳定连接不足 1 分钟");
    const qint64 hours = seconds / 3600;
    const qint64 minutes = (seconds % 3600) / 60;
    if (hours > 0 && minutes > 0)
        return tr("稳定连接 %1 小时 %2 分").arg(hours).arg(minutes);
    if (hours > 0) return tr("稳定连接 %1 小时").arg(hours);
    return tr("稳定连接 %1 分钟").arg(minutes);
}

// ---- 当日持久化 / Same-day persistence ------------------------------------
// 存于现有 QSettings（ORG_NAME / APP_NAME）的 networkScore/ 前缀下：
//   day=ISO 日期；observedMs/onlineMs=今日累计毫秒；anomalyCount=失败探测数；
//   samples=最近 50 次探测的 JSON 数组 [[epochMs,rttMs,ok],...]。
// 跨天在 load()/rollDayIfNeeded() 中整体清零，无需额外清理；样本窗口固定 50 条。

void NetworkScoreController::load() {
    QSettings s(constants::ORG_NAME, constants::APP_NAME);
    const QDate today = QDate::currentDate();
    const QDate storedDay =
        QDate::fromString(s.value(QString::fromLatin1(kSettingsPrefix) + "day").toString(),
                          Qt::ISODate);
    if (storedDay != today) {
        resetDay();
        return;
    }

    m_day = today;
    m_observedMs = qMax<qint64>(
        0, s.value(QString::fromLatin1(kSettingsPrefix) + "observedMs", 0).toLongLong());
    m_onlineMs = qBound<qint64>(
        0, s.value(QString::fromLatin1(kSettingsPrefix) + "onlineMs", 0).toLongLong(),
        m_observedMs);
    m_anomalyCount = qMax(
        0, s.value(QString::fromLatin1(kSettingsPrefix) + "anomalyCount", 0).toInt());

    const QByteArray json =
        s.value(QString::fromLatin1(kSettingsPrefix) + "samples").toString().toUtf8();
    const QJsonDocument doc = QJsonDocument::fromJson(json);
    if (doc.isArray()) {
        const QJsonArray array = doc.array();
        for (const QJsonValue& value : array) {
            const QJsonArray row = value.toArray();
            if (row.size() < 3) continue;
            Sample sample;
            sample.atMs = static_cast<qint64>(row.at(0).toDouble());
            sample.rttMs = row.at(1).toInt();
            sample.ok = row.at(2).toInt() != 0;
            if (sample.atMs <= 0) continue;
            if (QDateTime::fromMSecsSinceEpoch(sample.atMs).date() != today) continue;
            m_samples.append(sample);
        }
    }
    if (m_samples.size() > kWindowSize)
        m_samples.remove(0, m_samples.size() - kWindowSize);
}

void NetworkScoreController::save() {
    rollDayIfNeeded();
    accountObservedTime(QDateTime::currentMSecsSinceEpoch());

    QJsonArray array;
    for (const Sample& s : m_samples) {
        QJsonArray row;
        row.append(static_cast<double>(s.atMs));
        row.append(s.rttMs);
        row.append(s.ok ? 1 : 0);
        array.append(row);
    }
    const QString samples =
        QString::fromUtf8(QJsonDocument(array).toJson(QJsonDocument::Compact));

    QSettings s(constants::ORG_NAME, constants::APP_NAME);
    const QString prefix = QString::fromLatin1(kSettingsPrefix);
    s.setValue(prefix + "day", m_day.toString(Qt::ISODate));
    s.setValue(prefix + "observedMs", m_observedMs);
    s.setValue(prefix + "onlineMs", m_onlineMs);
    s.setValue(prefix + "anomalyCount", m_anomalyCount);
    s.setValue(prefix + "samples", samples);
    s.sync();
}

void NetworkScoreController::resetDay() {
    m_day = QDate::currentDate();
    m_samples.clear();
    m_observedMs = 0;
    m_onlineMs = 0;
    m_anomalyCount = 0;
    m_latencyMs = -1;
    m_lossPercent = 0.0;
    m_jitterMs = -1;
    m_lastAccountedMs = QDateTime::currentMSecsSinceEpoch();
    if (m_online)
        m_onlineSinceMs = m_lastAccountedMs;
    else
        m_onlineSinceMs = 0;
}

bool NetworkScoreController::rollDayIfNeeded() {
    if (m_day == QDate::currentDate()) return false;
    resetDay();
    return true;
}

} // namespace gdei
