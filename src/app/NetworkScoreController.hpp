// src/app/NetworkScoreController.hpp
// 今日网络评分 / Today's network score.
// 口径（方案 A）：在线占比 40 + 延迟 30 + 丢包 20 + 抖动 10，满分 100。
// 采样来自 PortalClient 的保活探测（150–210 秒一次），不新增轮询。
// Scheme A: uptime 40 + latency 30 + loss 20 + jitter 10 = 100. Samples come from
// the existing keep-alive probes (every 150–210s); no extra polling is introduced.
#ifndef GDEI_NETWORK_SCORE_CONTROLLER_HPP
#define GDEI_NETWORK_SCORE_CONTROLLER_HPP

#include <QDate>
#include <QObject>
#include <QString>
#include <QVector>

class QTimer;

namespace gdei {

class AuthController;

class NetworkScoreController : public QObject {
    Q_OBJECT
    Q_PROPERTY(int score READ score NOTIFY scoreChanged)
    Q_PROPERTY(QString grade READ grade NOTIFY scoreChanged)
    // 文案色板语义：success / warning / danger / muted，QML 据此选主题色。
    // Text tone: success / warning / danger / muted, mapped to Theme colors in QML.
    Q_PROPERTY(QString tone READ tone NOTIFY scoreChanged)
    Q_PROPERTY(bool sampling READ sampling NOTIFY scoreChanged)
    Q_PROPERTY(int sampleCount READ sampleCount NOTIFY scoreChanged)
    Q_PROPERTY(int anomalyCount READ anomalyCount NOTIFY scoreChanged)
    // 均值延迟（毫秒）；无成功样本时为 -1。
    // Mean latency in ms; -1 when there is no successful sample.
    Q_PROPERTY(int latencyMs READ latencyMs NOTIFY scoreChanged)
    Q_PROPERTY(double lossPercent READ lossPercent NOTIFY scoreChanged)
    // 延迟标准差（毫秒）；成功样本少于 2 个时为 -1。
    // RTT standard deviation in ms; -1 when fewer than two successful samples.
    Q_PROPERTY(int jitterMs READ jitterMs NOTIFY scoreChanged)
    Q_PROPERTY(int onlineDurationSeconds READ onlineDurationSeconds NOTIFY onlineDurationChanged)
    Q_PROPERTY(QString onlineDurationText READ onlineDurationText NOTIFY onlineDurationChanged)

public:
    explicit NetworkScoreController(AuthController* auth, QObject* parent = nullptr);

    int score() const { return m_score; }
    QString grade() const { return m_grade; }
    QString tone() const { return m_tone; }
    bool sampling() const { return m_sampling; }
    int sampleCount() const { return m_samples.size(); }
    int anomalyCount() const { return m_anomalyCount; }
    int latencyMs() const { return m_latencyMs; }
    double lossPercent() const { return m_lossPercent; }
    int jitterMs() const { return m_jitterMs; }
    int onlineDurationSeconds() const;
    QString onlineDurationText() const;

    // 纯函数，便于人工/后续单测核对口径边界（无副作用）。
    // Pure helpers so the boundary behaviour can be checked without side effects.
    static int latencyPoints(double avgMs);
    static int lossPoints(double lossPercent);
    static int jitterPoints(double stddevMs);

signals:
    void scoreChanged();
    void onlineDurationChanged();

private slots:
    void onProbeFinished(bool online, qint64 rttMs, QString reason);
    void onOnlineChanged();
    void onTick();

private:
    struct Sample {
        qint64 atMs = 0;
        int rttMs = 0;
        bool ok = false;
    };

    // 延迟/丢包/抖动只看最近 50 次探测，避免旧样本长期拖住评分。
    // Latency/loss/jitter use the last 50 probes only.
    static constexpr int kWindowSize = 50;
    // 少于 5 次探测时标为「采样中」，未知维度记 0 分（不伪造满分）。
    // Below 5 probes the card says "sampling" and unknown dimensions score 0.
    static constexpr int kMinSamples = 5;
    // 挂起/休眠保护：单次时间累计最多记 10 分钟，避免睡眠后把整夜空档算成在线。
    // Suspend guard: cap one accrual at 10 minutes so a sleep gap is not counted as uptime.
    static constexpr qint64 kMaxAccrualMs = 10 * 60 * 1000;

    AuthController* m_auth;
    QTimer* m_tick;
    QTimer* m_saveTimer;

    QDate m_day;
    QVector<Sample> m_samples;
    qint64 m_observedMs = 0;   // 今日客户端观测到的总时长 / observed app time today
    qint64 m_onlineMs = 0;     // 其中在线时长 / time online among observed
    qint64 m_lastAccountedMs = 0;
    qint64 m_onlineSinceMs = 0; // 当前连续在线起点；离线为 0 / current online streak start
    bool m_online = false;
    int m_anomalyCount = 0;

    int m_score = 0;
    QString m_grade;
    QString m_tone = QStringLiteral("muted");
    bool m_sampling = true;
    int m_latencyMs = -1;
    double m_lossPercent = 0.0;
    int m_jitterMs = -1;

    void load();
    void save();
    void resetDay();
    bool rollDayIfNeeded();
    void accountObservedTime(qint64 nowMs);
    void recompute();
    static QString formatDuration(qint64 seconds);
};

} // namespace gdei

#endif // GDEI_NETWORK_SCORE_CONTROLLER_HPP
