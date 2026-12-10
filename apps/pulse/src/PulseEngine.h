#pragma once

#include <QAbstractListModel>
#include <QFileSystemWatcher>
#include <QObject>
#include <QTimer>
#include <QVariantList>
#include <cstdint>
#include <unordered_map>
#include <vector>

struct ProcItem {
    int pid = 0;
    QString name;
    QString user;
    QString state;
    double cpu = 0.0;
    double memMb = 0.0;
    QString memText;
    QString cmd;
};

class ProcessModel : public QAbstractListModel {
    Q_OBJECT
public:
    enum Roles {
        PidRole = Qt::UserRole + 1,
        NameRole,
        UserRole,
        StateRole,
        CpuRole,
        MemMbRole,
        MemTextRole,
        CmdRole
    };

    explicit ProcessModel(QObject* parent = nullptr);
    int rowCount(const QModelIndex& parent = QModelIndex()) const override;
    QVariant data(const QModelIndex& index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    void setProcesses(std::vector<ProcItem> items);

private:
    std::vector<ProcItem> m_items;
};

class PulseEngine : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool isLight READ isLight NOTIFY themeChanged)
    Q_PROPERTY(double cpuPercent READ cpuPercent NOTIFY metricsChanged)
    Q_PROPERTY(double memPercent READ memPercent NOTIFY metricsChanged)
    Q_PROPERTY(QString memUsedText READ memUsedText NOTIFY metricsChanged)
    Q_PROPERTY(QString memTotalText READ memTotalText NOTIFY metricsChanged)
    Q_PROPERTY(QString swapText READ swapText NOTIFY metricsChanged)
    Q_PROPERTY(QString netDownText READ netDownText NOTIFY metricsChanged)
    Q_PROPERTY(QString netUpText READ netUpText NOTIFY metricsChanged)
    Q_PROPERTY(QString uptimeText READ uptimeText NOTIFY metricsChanged)
    Q_PROPERTY(QString loadText READ loadText NOTIFY metricsChanged)
    Q_PROPERTY(int procCount READ procCount NOTIFY metricsChanged)
    Q_PROPERTY(int coreCount READ coreCount CONSTANT)
    Q_PROPERTY(QString searchText READ searchText WRITE setSearchText NOTIFY filterChanged)
    Q_PROPERTY(QString sortBy READ sortBy WRITE setSortBy NOTIFY filterChanged)
    Q_PROPERTY(QVariantList cpuHistory READ cpuHistory NOTIFY metricsChanged)
    Q_PROPERTY(QVariantList memHistory READ memHistory NOTIFY metricsChanged)
    Q_PROPERTY(QVariantList netHistory READ netHistory NOTIFY metricsChanged)
    Q_PROPERTY(QVariantList ports READ ports NOTIFY portsChanged)
    Q_PROPERTY(QString statusText READ statusText NOTIFY statusChanged)

public:
    explicit PulseEngine(QObject* parent = nullptr);

    ProcessModel* model() { return &m_model; }
    bool isLight() const { return m_isLight; }
    double cpuPercent() const { return m_cpuPct; }
    double memPercent() const { return m_memPct; }
    QString memUsedText() const { return m_memUsed; }
    QString memTotalText() const { return m_memTotal; }
    QString swapText() const { return m_swapText; }
    QString netDownText() const { return m_netDown; }
    QString netUpText() const { return m_netUp; }
    QString uptimeText() const { return m_uptime; }
    QString loadText() const { return m_load; }
    int procCount() const { return m_procCount; }
    int coreCount() const { return m_cores; }
    QString searchText() const { return m_search; }
    QString sortBy() const { return m_sortBy; }
    QVariantList cpuHistory() const { return m_cpuHist; }
    QVariantList memHistory() const { return m_memHist; }
    QVariantList netHistory() const { return m_netHist; }
    QVariantList ports() const { return m_ports; }
    QString statusText() const { return m_status; }

    void setSearchText(const QString& text);
    void setSortBy(const QString& col);

    Q_INVOKABLE void refreshNow();
    Q_INVOKABLE void refreshPorts();
    Q_INVOKABLE void terminatePid(int pid, const QString& name);
    Q_INVOKABLE void killPid(int pid, const QString& name);
    Q_INVOKABLE void toggleSuspendPid(int pid, const QString& state, const QString& name);
    Q_INVOKABLE void copyText(const QString& text);

signals:
    void themeChanged();
    void metricsChanged();
    void filterChanged();
    void portsChanged();
    void statusChanged();

private:
    void sampleSystem();
    void applyFilterSort();
    void syncTheme();
    void setStatus(const QString& msg);
    QString userForUid(unsigned int uid);
    static QString formatRate(double bytesPerSec);
    static QString formatMb(double mb);

    ProcessModel m_model;
    std::vector<ProcItem> m_allProcs;
    std::unordered_map<int, uint64_t> m_prevProcTicks;
    std::unordered_map<unsigned int, QString> m_uidCache;

    QTimer m_timer;
    QFileSystemWatcher m_themeWatcher;

    uint64_t m_prevTotalCpu = 0;
    uint64_t m_prevIdleCpu = 0;
    uint64_t m_prevRx = 0;
    uint64_t m_prevTx = 0;
    bool m_hasNetSample = false;

    bool m_isLight = false;
    int m_cores = 1;
    int m_procCount = 0;
    double m_cpuPct = 0.0;
    double m_memPct = 0.0;
    QString m_memUsed = "0 GB";
    QString m_memTotal = "0 GB";
    QString m_swapText = "0 MB";
    QString m_netDown = "0 KB/s";
    QString m_netUp = "0 KB/s";
    QString m_uptime = "0m";
    QString m_load = "0.00";
    QString m_search;
    QString m_sortBy = "cpu";
    QString m_status;

    QVariantList m_cpuHist;
    QVariantList m_memHist;
    QVariantList m_netHist;
    QVariantList m_ports;
};
