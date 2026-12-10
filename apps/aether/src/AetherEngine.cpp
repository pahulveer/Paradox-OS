#include "AetherEngine.h"

#include <QDir>
#include <QFile>
#include <QProcess>
#include <QSet>
#include <QStandardPaths>
#include <QVariantMap>

AetherEngine::AetherEngine(QObject* parent) : QObject(parent) {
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
    checkFlathub();
    refreshInstalled();
}

void AetherEngine::syncTheme() {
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

void AetherEngine::setBusy(bool b) {
    if (m_busy == b) return;
    m_busy = b;
    emit busyChanged();
}

void AetherEngine::setStatus(const QString& msg) {
    m_status = msg;
    emit statusChanged();
}

void AetherEngine::checkFlathub() {
    QProcess p;
    p.start("flatpak", { "remotes", "--columns=name" });
    if (p.waitForFinished(1500)) {
        m_flathubEnabled = QString::fromUtf8(p.readAllStandardOutput()).contains("flathub");
        emit statusChanged();
    }
}

void AetherEngine::enableFlathub() {
    runInTerminal("Enable Flathub",
        "flatpak remote-add --if-not-exists --user flathub https://dl.flathub.org/repo/flathub.flatpakrepo && "
        "echo '\n  Flathub enabled! Press Enter to close...' && read -r _");
}

void AetherEngine::search(const QString& query) {
    const QString q = query.trimmed();
    if (q.size() < 2 || m_busy) {
        setStatus("Enter at least 2 characters to search");
        return;
    }
    setBusy(true);
    setStatus("Searching Fedora & Flathub for \"" + q + "\"...");

    auto* proc = new QProcess(this);
    connect(proc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
            this, [this, proc, q](int, QProcess::ExitStatus) {
        setBusy(false);
        QVariantList out;
        QSet<QString> seen;
        const QStringList lines = QString::fromUtf8(proc->readAllStandardOutput()).split('\n', Qt::SkipEmptyParts);
        proc->deleteLater();

        for (const QString& line : lines) {
            const QStringList parts = line.split('\t');
            if (parts.size() < 4) continue;
            const QString src = parts[0];
            const QString id = parts[1];
            const QString key = src + ":" + id;
            if (seen.contains(key)) continue;
            seen.insert(key);
            out.append(QVariantMap{
                { "source", src },
                { "id", id },
                { "name", parts[2] },
                { "version", parts[3] },
                { "summary", parts.size() >= 5 ? parts[4] : "" }
            });
            if (out.size() >= 60) break;
        }
        m_searchResults = out;
        emit searchChanged();
        setStatus(QString::number(out.size()) + " packages found for \"" + q + "\"");
    });

    const QString script =
        "dnf repoquery -q --qf 'RPM\t%{name}\t%{name}\t%{version}-%{release}\t%{summary}\n' \"*$1*\" 2>/dev/null | head -n 35; "
        "if command -v flatpak >/dev/null 2>&1; then "
        "  flatpak search --columns=application,name,version,description \"$1\" 2>/dev/null | awk -F'\t' 'NF>=2 {print \"FLATPAK\t\"$1\"\t\"$2\"\t\"$3\"\t\"$4}' | head -n 25; "
        "fi";
    proc->start("bash", { "-c", script, "_", q });
}

void AetherEngine::refreshInstalled(const QString& filter) {
    if (m_busy) return;
    setBusy(true);
    const QString f = filter.trimmed().toLower();

    auto* proc = new QProcess(this);
    connect(proc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
            this, [this, proc, f](int, QProcess::ExitStatus) {
        setBusy(false);
        QVariantList out;
        const QStringList lines = QString::fromUtf8(proc->readAllStandardOutput()).split('\n', Qt::SkipEmptyParts);
        proc->deleteLater();

        for (const QString& line : lines) {
            const QStringList parts = line.split('\t');
            if (parts.size() < 4) continue;
            if (!f.isEmpty() && !line.toLower().contains(f)) continue;
            out.append(QVariantMap{
                { "source", parts[0] },
                { "id", parts[1] },
                { "name", parts[2] },
                { "version", parts[3] },
                { "summary", parts.size() >= 5 ? parts[4] : "" }
            });
            if (out.size() >= 120) break;
        }
        m_installed = out;
        emit installedChanged();
        setStatus("Showing " + QString::number(out.size()) + " installed packages");
    });

    const QString script =
        "if command -v flatpak >/dev/null 2>&1; then "
        "  flatpak list --app --columns=application,name,version,origin 2>/dev/null | awk -F'\t' 'NF>=2 {print \"FLATPAK\t\"$1\"\t\"$2\"\t\"$3\"\tOrigin: \"$4}'; "
        "fi; "
        "rpm -qa --qf 'RPM\t%{NAME}\t%{NAME}\t%{VERSION}-%{RELEASE}\t%{SUMMARY}\n' | sort";
    proc->start("bash", { "-c", script });
}

void AetherEngine::checkUpdates() {
    if (m_busy) return;
    setBusy(true);
    setStatus("Checking Fedora & Flatpak updates...");

    auto* proc = new QProcess(this);
    connect(proc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
            this, [this, proc](int, QProcess::ExitStatus) {
        setBusy(false);
        QVariantList out;
        const QStringList lines = QString::fromUtf8(proc->readAllStandardOutput()).split('\n', Qt::SkipEmptyParts);
        proc->deleteLater();

        for (const QString& line : lines) {
            const QStringList parts = line.split('\t');
            if (parts.size() < 4) continue;
            out.append(QVariantMap{
                { "source", parts[0] },
                { "id", parts[1] },
                { "name", parts[2] },
                { "version", parts[3] },
                { "summary", parts.size() >= 5 ? parts[4] : "Update available" }
            });
        }
        m_updates = out;
        emit updatesChanged();
        setStatus(out.isEmpty() ? "System is up to date" : (QString::number(out.size()) + " updates available"));
    });

    const QString script =
        "dnf check-update -q 2>/dev/null | awk 'NF>=3 && $1 !~ /^(Last|Obsoleting|Security)/ {print \"RPM\t\"$1\"\t\"$1\"\t\"$2\"\tRepo: \"$3}'; "
        "if command -v flatpak >/dev/null 2>&1; then "
        "  flatpak remote-ls --updates --columns=application,name,version 2>/dev/null | awk -F'\t' 'NF>=2 {print \"FLATPAK\t\"$1\"\t\"$2\"\t\"$3\"\tFlathub update\"}'; "
        "fi";
    proc->start("bash", { "-c", script });
}

void AetherEngine::runInTerminal(const QString& title, const QString& bashCmd) {
    QProcess::startDetached("foot", {
        "--app-id", "paradox-tui",
        "--title", title,
        "-e", "bash", "-c", bashCmd
    });
}

void AetherEngine::installPackage(const QString& source, const QString& pkgId, const QString& name) {
    if (pkgId.isEmpty()) return;
    const QString safeId = "'" + QString(pkgId).replace("'", "'\\''") + "'";
    const QString cmd = (source == "FLATPAK")
        ? QString("echo '  Aether — Installing Flatpak: %1\n'; flatpak install -y flathub %2; read -r -p '\n  Done. Press Enter to close...' _").arg(name, safeId)
        : QString("echo '  Aether — Installing RPM: %1\n'; sudo dnf install -y %2; read -r -p '\n  Done. Press Enter to close...' _").arg(name, safeId);
    runInTerminal("Install " + name, cmd);
    setStatus("Opened installer for " + name);
}

void AetherEngine::removePackage(const QString& source, const QString& pkgId, const QString& name) {
    if (pkgId.isEmpty()) return;
    const QString safeId = "'" + QString(pkgId).replace("'", "'\\''") + "'";
    const QString cmd = (source == "FLATPAK")
        ? QString("echo '  Aether — Removing Flatpak: %1\n'; flatpak uninstall -y %2; read -r -p '\n  Done. Press Enter to close...' _").arg(name, safeId)
        : QString("echo '  Aether — Removing RPM: %1\n'; sudo dnf remove %2; read -r -p '\n  Done. Press Enter to close...' _").arg(name, safeId);
    runInTerminal("Remove " + name, cmd);
    setStatus("Opened uninstaller for " + name);
}

void AetherEngine::upgradeAll() {
    runInTerminal("Aether System Upgrade",
        "echo '  Aether — Upgrading Fedora RPMs & Flatpaks\n'; "
        "sudo dnf upgrade --refresh -y; "
        "if command -v flatpak >/dev/null 2>&1; then flatpak update -y; fi; "
        "read -r -p '\n  System upgrade complete. Press Enter to close...' _");
    setStatus("Running full system upgrade in terminal");
}
