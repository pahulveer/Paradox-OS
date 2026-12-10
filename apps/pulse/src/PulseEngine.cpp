#include "PulseEngine.h"

#include <QClipboard>
#include <QDir>
#include <QFile>
#include <QGuiApplication>
#include <QProcess>
#include <QRegularExpression>
#include <QVariantMap>
#include <algorithm>
#include <csignal>
#include <fstream>
#include <pwd.h>
#include <sstream>
#include <string>
#include <sys/stat.h>
#include <unistd.h>

namespace {
constexpr int kHistLen = 48;
constexpr int kTickMs = 1500;
}

ProcessModel::ProcessModel(QObject* parent) : QAbstractListModel(parent) {}

int ProcessModel::rowCount(const QModelIndex& parent) const {
    return parent.isValid() ? 0 : static_cast<int>(m_items.size());
}

QVariant ProcessModel::data(const QModelIndex& index, int role) const {
    if (!index.isValid() || index.row() < 0 || index.row() >= static_cast<int>(m_items.size()))
        return {};
    const auto& p = m_items[static_cast<size_t>(index.row())];
    switch (role) {
        case PidRole:     return p.pid;
        case NameRole:    return p.name;
        case UserRole:    return p.user;
        case StateRole:   return p.state;
        case CpuRole:     return p.cpu;
        case MemMbRole:   return p.memMb;
        case MemTextRole: return p.memText;
        case CmdRole:     return p.cmd;
        default:          return {};
    }
}

QHash<int, QByteArray> ProcessModel::roleNames() const {
    return {
        { PidRole, "pid" },
        { NameRole, "name" },
        { UserRole, "user" },
        { StateRole, "state" },
        { CpuRole, "cpu" },
        { MemMbRole, "memMb" },
        { MemTextRole, "memText" },
        { CmdRole, "cmd" },
    };
}

void ProcessModel::setProcesses(std::vector<ProcItem> items) {
    beginResetModel();
    m_items = std::move(items);
    endResetModel();
}

PulseEngine::PulseEngine(QObject* parent) : QObject(parent) {
    long c = ::sysconf(_SC_NPROCESSORS_ONLN);
    m_cores = c > 0 ? static_cast<int>(c) : 1;

    for (int i = 0; i < kHistLen; ++i) {
        m_cpuHist.append(0.0);
        m_memHist.append(0.0);
        m_netHist.append(0.0);
    }

    const QString stateDir = QDir::homePath() + "/.config/paradox";
    QDir().mkpath(stateDir);
    m_themeWatcher.addPath(stateDir);
    const QString modeFile = stateDir + "/theme-mode";
    if (QFile::exists(modeFile)) m_themeWatcher.addPath(modeFile);

    auto recheck = [this, modeFile]() {
        if (QFile::exists(modeFile) && !m_themeWatcher.files().contains(modeFile))
            m_themeWatcher.addPath(modeFile);
        syncTheme();
    };
    connect(&m_themeWatcher, &QFileSystemWatcher::fileChanged, this, recheck);
    connect(&m_themeWatcher, &QFileSystemWatcher::directoryChanged, this, recheck);
    syncTheme();

    connect(&m_timer, &QTimer::timeout, this, &PulseEngine::sampleSystem);
    m_timer.start(kTickMs);
    sampleSystem();
    refreshPorts();
}

void PulseEngine::syncTheme() {
    bool light = false;
    QFile f(QDir::homePath() + "/.config/paradox/theme-mode");
    if (f.open(QIODevice::ReadOnly | QIODevice::Text)) {
        light = QString::fromUtf8(f.readLine()).trimmed().toLower().contains("light");
    }
    if (light != m_isLight) {
        m_isLight = light;
        emit themeChanged();
    }
}

void PulseEngine::setStatus(const QString& msg) {
    m_status = msg;
    emit statusChanged();
}

void PulseEngine::setSearchText(const QString& text) {
    if (m_search == text) return;
    m_search = text;
    emit filterChanged();
    applyFilterSort();
}

void PulseEngine::setSortBy(const QString& col) {
    if (m_sortBy == col) return;
    m_sortBy = col;
    emit filterChanged();
    applyFilterSort();
}

QString PulseEngine::userForUid(unsigned int uid) {
    auto it = m_uidCache.find(uid);
    if (it != m_uidCache.end()) return it->second;
    QString uname = QString::number(uid);
    if (struct passwd* pw = ::getpwuid(uid)) {
        if (pw->pw_name) uname = QString::fromUtf8(pw->pw_name);
    }
    m_uidCache[uid] = uname;
    return uname;
}

QString PulseEngine::formatRate(double bps) {
    if (bps < 1024.0) return QString::number(static_cast<int>(bps)) + " B/s";
    double kb = bps / 1024.0;
    if (kb < 1024.0) return QString::number(kb, 'f', kb < 10.0 ? 1 : 0) + " KB/s";
    double mb = kb / 1024.0;
    return QString::number(mb, 'f', 1) + " MB/s";
}

QString PulseEngine::formatMb(double mb) {
    if (mb >= 1024.0) return QString::number(mb / 1024.0, 'f', 2) + " GB";
    return QString::number(mb, 'f', mb < 10.0 ? 1 : 0) + " MB";
}

void PulseEngine::sampleSystem() {
    // 1. CPU totals from /proc/stat
    uint64_t totalCpu = 0, idleCpu = 0;
    {
        std::ifstream f("/proc/stat");
        std::string lbl;
        uint64_t u=0, n=0, s=0, id=0, io=0, irq=0, sirq=0, st=0;
        if (f >> lbl >> u >> n >> s >> id >> io >> irq >> sirq >> st) {
            idleCpu = id + io;
            totalCpu = u + n + s + id + io + irq + sirq + st;
        }
    }
    uint64_t totalDelta = (m_prevTotalCpu > 0 && totalCpu > m_prevTotalCpu) ? (totalCpu - m_prevTotalCpu) : 0;
    uint64_t idleDelta  = (m_prevIdleCpu > 0 && idleCpu >= m_prevIdleCpu) ? (idleCpu - m_prevIdleCpu) : 0;
    if (totalDelta > 0) {
        m_cpuPct = std::clamp(100.0 * static_cast<double>(totalDelta - idleDelta) / static_cast<double>(totalDelta), 0.0, 100.0);
    }
    m_prevTotalCpu = totalCpu;
    m_prevIdleCpu = idleCpu;

    // 2. Memory & Swap from /proc/meminfo
    uint64_t memTotalKb = 1, memAvailKb = 0, swapTotalKb = 0, swapFreeKb = 0;
    {
        std::ifstream f("/proc/meminfo");
        std::string key, unit;
        uint64_t val = 0;
        while (f >> key >> val >> unit) {
            if (key == "MemTotal:") memTotalKb = val;
            else if (key == "MemAvailable:") memAvailKb = val;
            else if (key == "SwapTotal:") swapTotalKb = val;
            else if (key == "SwapFree:") swapFreeKb = val;
        }
    }
    uint64_t memUsedKb = memTotalKb > memAvailKb ? (memTotalKb - memAvailKb) : 0;
    m_memPct = std::clamp(100.0 * static_cast<double>(memUsedKb) / static_cast<double>(memTotalKb), 0.0, 100.0);
    m_memUsed = QString::number(static_cast<double>(memUsedKb) / (1024.0 * 1024.0), 'f', 1) + " GB";
    m_memTotal = QString::number(static_cast<double>(memTotalKb) / (1024.0 * 1024.0), 'f', 1) + " GB";
    uint64_t swapUsedKb = swapTotalKb > swapFreeKb ? (swapTotalKb - swapFreeKb) : 0;
    m_swapText = formatMb(static_cast<double>(swapUsedKb) / 1024.0) + " / " + formatMb(static_cast<double>(swapTotalKb) / 1024.0);

    // 3. Network Rx/Tx from /proc/net/dev
    uint64_t rxSum = 0, txSum = 0;
    {
        std::ifstream f("/proc/net/dev");
        std::string line;
        std::getline(f, line);
        std::getline(f, line);
        while (std::getline(f, line)) {
            auto colon = line.find(':');
            if (colon == std::string::npos) continue;
            std::string iface = line.substr(0, colon);
            iface.erase(0, iface.find_first_not_of(" \t"));
            if (iface == "lo") continue;
            std::istringstream ss(line.substr(colon + 1));
            uint64_t rxB = 0, d1, d2, d3, d4, d5, d6, d7, txB = 0;
            if (ss >> rxB >> d1 >> d2 >> d3 >> d4 >> d5 >> d6 >> d7 >> txB) {
                rxSum += rxB;
                txSum += txB;
            }
        }
    }
    double netNorm = 0.0;
    if (m_hasNetSample) {
        const double sec = static_cast<double>(kTickMs) / 1000.0;
        double downBps = rxSum >= m_prevRx ? static_cast<double>(rxSum - m_prevRx) / sec : 0.0;
        double upBps   = txSum >= m_prevTx ? static_cast<double>(txSum - m_prevTx) / sec : 0.0;
        m_netDown = formatRate(downBps);
        m_netUp = formatRate(upBps);
        netNorm = std::clamp((downBps + upBps) / (5.0 * 1024.0 * 1024.0), 0.0, 1.0);
    }
    m_prevRx = rxSum;
    m_prevTx = txSum;
    m_hasNetSample = true;

    // 4. Uptime & Load Average
    {
        std::ifstream f("/proc/uptime");
        double upSec = 0.0;
        if (f >> upSec) {
            int totalMin = static_cast<int>(upSec) / 60;
            int hrs = totalMin / 60;
            int mins = totalMin % 60;
            m_uptime = hrs > 0 ? (QString::number(hrs) + "h " + QString::number(mins) + "m")
                               : (QString::number(mins) + "m");
        }
    }
    {
        std::ifstream f("/proc/loadavg");
        double l1 = 0.0, l5 = 0.0, l15 = 0.0;
        if (f >> l1 >> l5 >> l15) {
            m_load = QString::number(l1, 'f', 2) + "  " + QString::number(l5, 'f', 2);
        }
    }

    // Push history ring
    auto pushHist = [](QVariantList& list, double val) {
        if (list.size() >= kHistLen) list.removeFirst();
        list.append(std::clamp(val, 0.0, 1.0));
    };
    pushHist(m_cpuHist, m_cpuPct / 100.0);
    pushHist(m_memHist, m_memPct / 100.0);
    pushHist(m_netHist, netNorm);

    // 5. Enumerate /proc/<pid>
    const long pageBytes = ::sysconf(_SC_PAGESIZE);
    std::vector<ProcItem> procs;
    std::unordered_map<int, uint64_t> nextProcTicks;

    QDir procDir("/proc");
    const QStringList entries = procDir.entryList(QDir::Dirs | QDir::NoDotAndDotDot);
    procs.reserve(static_cast<size_t>(entries.size()));

    for (const QString& entry : entries) {
        bool ok = false;
        int pid = entry.toInt(&ok);
        if (!ok || pid <= 0) continue;

        std::string base = "/proc/" + entry.toStdString();
        std::ifstream sf(base + "/stat");
        if (!sf) continue;
        std::string statLine;
        std::getline(sf, statLine);
        auto lp = statLine.find('(');
        auto rp = statLine.rfind(')');
        if (lp == std::string::npos || rp == std::string::npos || rp <= lp) continue;

        ProcItem item;
        item.pid = pid;
        item.name = QString::fromStdString(statLine.substr(lp + 1, rp - lp - 1));

        std::istringstream rest(statLine.substr(rp + 2));
        std::string stateStr;
        rest >> stateStr;
        item.state = QString::fromStdString(stateStr);

        // Skip fields 4..13 (10 tokens), read 14 (utime) and 15 (stime), skip 16..23 (8 tokens), read 24 (rss)
        std::string skip;
        for (int i = 0; i < 10; ++i) rest >> skip;
        uint64_t utime = 0, stime = 0;
        rest >> utime >> stime;
        for (int i = 0; i < 8; ++i) rest >> skip;
        int64_t rssPages = 0;
        rest >> rssPages;

        uint64_t procTicks = utime + stime;
        nextProcTicks[pid] = procTicks;
        if (totalDelta > 0) {
            auto prevIt = m_prevProcTicks.find(pid);
            if (prevIt != m_prevProcTicks.end() && procTicks >= prevIt->second) {
                double delta = static_cast<double>(procTicks - prevIt->second);
                item.cpu = std::clamp(100.0 * delta / static_cast<double>(totalDelta), 0.0, 100.0);
            }
        }

        item.memMb = rssPages > 0 ? (static_cast<double>(rssPages) * static_cast<double>(pageBytes)) / (1024.0 * 1024.0) : 0.0;
        item.memText = formatMb(item.memMb);

        struct stat st{};
        if (::stat(base.c_str(), &st) == 0) {
            item.user = userForUid(st.st_uid);
        }

        std::ifstream cf(base + "/cmdline", std::ios::binary);
        if (cf) {
            std::string raw((std::istreambuf_iterator<char>(cf)), std::istreambuf_iterator<char>());
            for (char& ch : raw) {
                if (ch == '\0') ch = ' ';
            }
            while (!raw.empty() && raw.back() == ' ') raw.pop_back();
            item.cmd = raw.empty() ? item.name : QString::fromStdString(raw);
        } else {
            item.cmd = item.name;
        }

        procs.push_back(std::move(item));
    }

    m_prevProcTicks = std::move(nextProcTicks);
    m_procCount = static_cast<int>(procs.size());
    m_allProcs = std::move(procs);
    applyFilterSort();
    emit metricsChanged();
}

void PulseEngine::applyFilterSort() {
    std::vector<ProcItem> view;
    const QString needle = m_search.trimmed().toLower();
    if (needle.isEmpty()) {
        view = m_allProcs;
    } else {
        for (const auto& p : m_allProcs) {
            if (p.name.toLower().contains(needle) ||
                p.cmd.toLower().contains(needle) ||
                QString::number(p.pid).contains(needle)) {
                view.push_back(p);
            }
        }
    }

    std::sort(view.begin(), view.end(), [this](const ProcItem& a, const ProcItem& b) {
        if (m_sortBy == "mem") {
            if (a.memMb != b.memMb) return a.memMb > b.memMb;
        } else if (m_sortBy == "name") {
            int cmp = QString::compare(a.name, b.name, Qt::CaseInsensitive);
            if (cmp != 0) return cmp < 0;
        } else if (m_sortBy == "pid") {
            return a.pid < b.pid;
        } else {
            if (a.cpu != b.cpu) return a.cpu > b.cpu;
            if (a.memMb != b.memMb) return a.memMb > b.memMb;
        }
        return a.pid < b.pid;
    });

    m_model.setProcesses(std::move(view));
}

void PulseEngine::refreshNow() {
    sampleSystem();
    refreshPorts();
}

void PulseEngine::refreshPorts() {
    QProcess proc;
    proc.start("ss", { "-tulnpH" });
    if (!proc.waitForFinished(1500)) return;

    QVariantList out;
    static const QRegularExpression procRe(R"(\"([^\"]+)\",pid=(\d+))");
    const QStringList lines = QString::fromUtf8(proc.readAllStandardOutput()).split('\n', Qt::SkipEmptyParts);
    for (const QString& line : lines) {
        const QStringList parts = line.simplified().split(' ');
        if (parts.size() < 5) continue;
        const QString proto = parts[0].toUpper();
        const QString local = parts[4];
        int colon = local.lastIndexOf(':');
        const QString port = colon >= 0 ? local.mid(colon + 1) : local;
        const QString addr = colon >= 0 ? local.left(colon) : local;

        QString pname = "system";
        int pid = 0;
        auto m = procRe.match(line);
        if (m.hasMatch()) {
            pname = m.captured(1);
            pid = m.captured(2).toInt();
        }
        out.append(QVariantMap{
            { "proto", proto },
            { "port", port },
            { "addr", addr },
            { "name", pname },
            { "pid", pid }
        });
    }
    m_ports = out;
    emit portsChanged();
}

void PulseEngine::terminatePid(int pid, const QString& name) {
    if (pid <= 1) return;
    if (::kill(pid, SIGTERM) == 0) {
        setStatus("Terminated " + name + " (PID " + QString::number(pid) + ")");
        QTimer::singleShot(250, this, &PulseEngine::refreshNow);
    } else {
        setStatus("Permission denied for PID " + QString::number(pid));
    }
}

void PulseEngine::killPid(int pid, const QString& name) {
    if (pid <= 1) return;
    if (::kill(pid, SIGKILL) == 0) {
        setStatus("Force killed " + name + " (PID " + QString::number(pid) + ")");
        QTimer::singleShot(250, this, &PulseEngine::refreshNow);
    } else {
        setStatus("Permission denied for PID " + QString::number(pid));
    }
}

void PulseEngine::toggleSuspendPid(int pid, const QString& state, const QString& name) {
    if (pid <= 1) return;
    const bool resume = (state == "T");
    if (::kill(pid, resume ? SIGCONT : SIGSTOP) == 0) {
        setStatus((resume ? "Resumed " : "Paused ") + name + " (PID " + QString::number(pid) + ")");
        QTimer::singleShot(200, this, &PulseEngine::sampleSystem);
    } else {
        setStatus("Permission denied for PID " + QString::number(pid));
    }
}

void PulseEngine::copyText(const QString& text) {
    if (auto* cb = QGuiApplication::clipboard()) cb->setText(text);
    setStatus("Copied to clipboard");
}
