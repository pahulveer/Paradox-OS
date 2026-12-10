#include "VaultEngine.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QRegularExpression>
#include <QVariantMap>
#include <algorithm>
#include <functional>

VaultEngine::VaultEngine(QObject* parent) : QObject(parent) {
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
    refresh();
}

void VaultEngine::syncTheme() {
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

void VaultEngine::setStatus(const QString& msg) {
    m_status = msg;
    emit statusChanged();
}

void VaultEngine::setBusy(bool b) {
    if (m_busy == b) return;
    m_busy = b;
    emit busyChanged();
}

QString VaultEngine::formatBytes(qint64 bytes) {
    if (bytes <= 0) return "0 B";
    double val = static_cast<double>(bytes);
    const char* units[] = { "B", "KB", "MB", "GB", "TB" };
    int u = 0;
    while (val >= 1024.0 && u < 4) {
        val /= 1024.0;
        ++u;
    }
    return QString::number(val, 'f', val < 10.0 ? 1 : 0) + " " + units[u];
}

bool VaultEngine::isProtectedMount(const QString& mp) {
    return mp == "/" || mp == "/boot" || mp == "/boot/efi" || mp == "/home" || mp == "[SWAP]";
}

void VaultEngine::refresh() {
    QProcess proc;
    proc.start("lsblk", {
        "-J", "-b", "-o",
        "NAME,PATH,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINT,MODEL,TRAN,RM,RO,UUID,FSUSED,FSSIZE"
    });
    if (!proc.waitForFinished(3000)) {
        setStatus("lsblk timed out");
        return;
    }

    const QJsonDocument doc = QJsonDocument::fromJson(proc.readAllStandardOutput());
    const QJsonArray devs = doc.object().value("blockdevices").toArray();

    auto toInt64 = [](const QJsonValue& v) -> qint64 {
        if (v.isDouble()) return static_cast<qint64>(v.toDouble());
        return v.toString().toLongLong();
    };
    auto toBool = [](const QJsonValue& v) -> bool {
        if (v.isBool()) return v.toBool();
        return v.toInt() == 1 || v.toString() == "1" || v.toString() == "true";
    };

    QVariantList out;
    for (const QJsonValue& dv : devs) {
        const QJsonObject obj = dv.toObject();
        const QString type = obj.value("type").toString();
        if (type != "disk") continue;

        const qint64 diskSize = toInt64(obj.value("size"));
        const bool removable = toBool(obj.value("rm"));
        QString model = obj.value("model").toString().trimmed();
        if (model.isEmpty()) model = obj.value("name").toString();
        QString tran = obj.value("tran").toString().toUpper();
        if (tran.isEmpty()) tran = removable ? "USB" : "DISK";

        QVariantList parts;
        bool hasSystemMount = false;

        std::function<void(const QJsonArray&)> walk = [&](const QJsonArray& arr) {
            for (const QJsonValue& pv : arr) {
                const QJsonObject po = pv.toObject();
                const QString ptype = po.value("type").toString();
                const qint64 psize = toInt64(po.value("size"));
                const qint64 fsUsed = toInt64(po.value("fsused"));
                const qint64 fsSize = toInt64(po.value("fssize"));
                const QString mp = po.value("mountpoint").toString();
                const bool prot = isProtectedMount(mp);
                if (prot) hasSystemMount = true;

                const double share = diskSize > 0 ? std::clamp(static_cast<double>(psize) / static_cast<double>(diskSize), 0.03, 1.0) : 0.0;
                const double usedRatio = fsSize > 0 ? std::clamp(static_cast<double>(fsUsed) / static_cast<double>(fsSize), 0.0, 1.0) : 0.0;

                parts.append(QVariantMap{
                    { "name", po.value("name").toString() },
                    { "path", po.value("path").toString() },
                    { "type", ptype },
                    { "fstype", po.value("fstype").toString().isEmpty() ? "unformatted" : po.value("fstype").toString() },
                    { "label", po.value("label").toString() },
                    { "mountpoint", mp },
                    { "mounted", !mp.isEmpty() },
                    { "protected", prot },
                    { "uuid", po.value("uuid").toString() },
                    { "sizeText", formatBytes(psize) },
                    { "usedText", fsSize > 0 ? (formatBytes(fsUsed) + " / " + formatBytes(fsSize)) : "" },
                    { "share", share },
                    { "usedRatio", usedRatio }
                });

                if (po.contains("children")) walk(po.value("children").toArray());
            }
        };

        if (obj.contains("children")) {
            walk(obj.value("children").toArray());
        } else {
            // Disk without partition table (superfloppy USB)
            const QString mp = obj.value("mountpoint").toString();
            const bool prot = isProtectedMount(mp);
            if (prot) hasSystemMount = true;
            parts.append(QVariantMap{
                { "name", obj.value("name").toString() },
                { "path", obj.value("path").toString() },
                { "type", "disk" },
                { "fstype", obj.value("fstype").toString().isEmpty() ? "raw" : obj.value("fstype").toString() },
                { "label", obj.value("label").toString() },
                { "mountpoint", mp },
                { "mounted", !mp.isEmpty() },
                { "protected", prot },
                { "uuid", obj.value("uuid").toString() },
                { "sizeText", formatBytes(diskSize) },
                { "usedText", "" },
                { "share", 1.0 },
                { "usedRatio", 0.0 }
            });
        }

        out.append(QVariantMap{
            { "name", obj.value("name").toString() },
            { "path", obj.value("path").toString() },
            { "model", model },
            { "tran", tran },
            { "removable", removable },
            { "readOnly", toBool(obj.value("ro")) },
            { "isSystemDisk", hasSystemMount },
            { "sizeText", formatBytes(diskSize) },
            { "partitions", parts }
        });
    }

    m_disks = out;
    emit disksChanged();
}

void VaultEngine::mountPartition(const QString& devPath) {
    if (m_busy || devPath.isEmpty()) return;
    setBusy(true);
    setStatus("Mounting " + devPath + "...");
    auto* proc = new QProcess(this);
    connect(proc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
            this, [this, proc, devPath](int code, QProcess::ExitStatus st) {
        setBusy(false);
        const QString out = QString::fromUtf8(proc->readAllStandardOutput() + proc->readAllStandardError()).trimmed();
        proc->deleteLater();
        refresh();
        setStatus((st == QProcess::NormalExit && code == 0) ? ("Mounted " + devPath) : (out.isEmpty() ? "Mount failed" : out));
    });
    proc->start("udisksctl", { "mount", "-b", devPath });
}

void VaultEngine::unmountPartition(const QString& devPath) {
    if (m_busy || devPath.isEmpty()) return;
    setBusy(true);
    setStatus("Unmounting " + devPath + "...");
    auto* proc = new QProcess(this);
    connect(proc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
            this, [this, proc, devPath](int code, QProcess::ExitStatus st) {
        setBusy(false);
        const QString out = QString::fromUtf8(proc->readAllStandardOutput() + proc->readAllStandardError()).trimmed();
        proc->deleteLater();
        refresh();
        setStatus((st == QProcess::NormalExit && code == 0) ? ("Unmounted " + devPath) : (out.isEmpty() ? "Unmount failed" : out));
    });
    proc->start("udisksctl", { "unmount", "-b", devPath });
}

void VaultEngine::ejectDisk(const QString& devPath) {
    if (m_busy || devPath.isEmpty()) return;
    setBusy(true);
    setStatus("Powering off " + devPath + "...");
    auto* proc = new QProcess(this);
    connect(proc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
            this, [this, proc, devPath](int code, QProcess::ExitStatus st) {
        setBusy(false);
        const QString out = QString::fromUtf8(proc->readAllStandardOutput() + proc->readAllStandardError()).trimmed();
        proc->deleteLater();
        refresh();
        setStatus((st == QProcess::NormalExit && code == 0) ? ("Safe to remove " + devPath) : (out.isEmpty() ? "Eject failed (unmount partitions first)" : out));
    });
    proc->start("udisksctl", { "power-off", "-b", devPath });
}

void VaultEngine::openInRift(const QString& mountPoint) {
    if (mountPoint.isEmpty() || mountPoint == "[SWAP]") return;
    QProcess::startDetached(QDir::homePath() + "/.local/bin/rift", { mountPoint });
}

void VaultEngine::checkSmart(const QString& diskPath) {
    if (m_busy || diskPath.isEmpty()) return;
    setBusy(true);
    m_smartOutput = "Probing SMART health for " + diskPath + "...";
    emit smartChanged();

    auto* proc = new QProcess(this);
    connect(proc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
            this, [this, proc](int, QProcess::ExitStatus) {
        setBusy(false);
        QString text = QString::fromUtf8(proc->readAllStandardOutput() + proc->readAllStandardError()).trimmed();
        proc->deleteLater();
        if (text.isEmpty()) text = "SMART telemetry unavailable (common on virtual disks).";
        m_smartOutput = text;
        emit smartChanged();
        setStatus("SMART check finished");
    });
    proc->start("pkexec", { "smartctl", "-H", "-i", diskPath });
}

void VaultEngine::formatPartition(const QString& devPath, const QString& fsType, const QString& label) {
    if (m_busy || !devPath.startsWith("/dev/")) return;

    // Hard safety guard: re-verify partition is not mounted or protected
    for (const QVariant& dv : m_disks) {
        for (const QVariant& pv : dv.toMap().value("partitions").toList()) {
            const QVariantMap pm = pv.toMap();
            if (pm.value("path").toString() == devPath) {
                if (pm.value("protected").toBool() || pm.value("mounted").toBool()) {
                    setStatus("Refused: unmount partition first (system partitions are protected)");
                    return;
                }
            }
        }
    }

    QString cleanLabel = label.trimmed();
    cleanLabel.remove(QRegularExpression("[^A-Za-z0-9_\\- ]"));

    QStringList args;
    if (fsType == "ext4") {
        args = { "mkfs.ext4", "-F" };
        if (!cleanLabel.isEmpty()) args << "-L" << cleanLabel.left(16);
        args << devPath;
    } else if (fsType == "exfat") {
        args = { "mkfs.exfat" };
        if (!cleanLabel.isEmpty()) args << "-L" << cleanLabel.left(15);
        args << devPath;
    } else if (fsType == "vfat") {
        args = { "mkfs.vfat", "-F", "32" };
        if (!cleanLabel.isEmpty()) args << "-n" << cleanLabel.toUpper().left(11);
        args << devPath;
    } else if (fsType == "btrfs") {
        args = { "mkfs.btrfs", "-f" };
        if (!cleanLabel.isEmpty()) args << "-L" << cleanLabel.left(16);
        args << devPath;
    } else {
        setStatus("Unsupported filesystem: " + fsType);
        return;
    }

    setBusy(true);
    setStatus("Formatting " + devPath + " as " + fsType + "...");
    auto* proc = new QProcess(this);
    connect(proc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
            this, [this, proc, devPath, fsType](int code, QProcess::ExitStatus st) {
        setBusy(false);
        const QString err = QString::fromUtf8(proc->readAllStandardError()).trimmed();
        proc->deleteLater();
        refresh();
        setStatus((st == QProcess::NormalExit && code == 0)
                      ? ("Formatted " + devPath + " (" + fsType + ")")
                      : (err.isEmpty() ? "Format canceled or failed" : err.section('\n', -1)));
    });
    proc->start("pkexec", args);
}

void VaultEngine::flashIsoToUsb(const QString& diskPath, const QString& isoPath) {
    QString cleanIso = isoPath.trimmed();
    if (cleanIso.startsWith("~/")) cleanIso = QDir::homePath() + cleanIso.mid(1);
    if (!QFileInfo::exists(cleanIso) || !QFileInfo(cleanIso).isFile()) {
        setStatus("ISO file not found: " + cleanIso);
        return;
    }

    // Hard safety guard: ONLY allow flashing to removable non-system disks
    bool allowed = false;
    for (const QVariant& dv : m_disks) {
        const QVariantMap dm = dv.toMap();
        if (dm.value("path").toString() == diskPath && dm.value("removable").toBool() && !dm.value("isSystemDisk").toBool()) {
            allowed = true;
            break;
        }
    }
    if (!allowed) {
        setStatus("Refused: ISO flashing is restricted to removable non-system USB drives");
        return;
    }

    const QString cmd = QString(
        "echo '  Paradox Vault â€” ISO Flasher'; "
        "echo '  Source: %1'; echo '  Target: %2'; echo ''; "
        "read -r -p '  Type FLASH to overwrite %2: ' ans; "
        "if [ \"$ans\" = 'FLASH' ]; then "
        "  pkexec dd if=%3 of=%4 bs=4M status=progress oflag=sync && sync && echo '\n  Flash complete!'; "
        "else echo '  Aborted.'; fi; "
        "read -r -p '  Press Enter to close...' _"
    ).arg(cleanIso, diskPath,
          "'" + QString(cleanIso).replace("'", "'\\''") + "'",
          "'" + QString(diskPath).replace("'", "'\\''") + "'");

    QProcess::startDetached("foot", { "--app-id", "paradox-tui", "--title", "Vault ISO Flasher", "-e", "bash", "-c", cmd });
    setStatus("Opened ISO flash confirmation terminal");
}
