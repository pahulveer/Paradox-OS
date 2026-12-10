#include "NexusEngine.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QRegularExpression>
#include <QSet>
#include <QStandardPaths>
#include <QTimer>
#include <algorithm>
#include <cmath>
#include <fstream>
#include <string>

NexusEngine::NexusEngine(QObject* parent) : QObject(parent) {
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
}

void NexusEngine::syncTheme() {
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

void NexusEngine::setStatus(const QString& msg) {
    m_status = msg;
    emit statusChanged();
}

void NexusEngine::setBusy(bool b) {
    if (m_busy == b) return;
    m_busy = b;
    emit busyChanged();
}

QString NexusEngine::runCmd(const QString& prog, const QStringList& args, int timeoutMs, int* exitCode) {
    QProcess p;
    p.start(prog, args);
    if (!p.waitForFinished(timeoutMs)) {
        p.kill();
        if (exitCode) *exitCode = -1;
        return {};
    }
    if (exitCode) *exitCode = p.exitCode();
    return QString::fromUtf8(p.readAllStandardOutput()).trimmed();
}

QString NexusEngine::readFileText(const QString& path) {
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) return {};
    return QString::fromUtf8(f.readAll()).trimmed();
}

void NexusEngine::setActivePage(const QString& page) {
    static const QSet<QString> valid = { "network", "bluetooth", "audio", "display", "power", "system" };
    const QString p = page.trimmed().toLower();
    if (!valid.contains(p) || p == m_activePage) return;
    m_activePage = p;
    emit activePageChanged();
    refreshActivePage();
}

void NexusEngine::refreshActivePage() {
    if (m_activePage == "network") refreshNetwork();
    else if (m_activePage == "bluetooth") refreshBluetooth();
    else if (m_activePage == "audio") refreshAudio();
    else if (m_activePage == "display") refreshDisplay();
    else if (m_activePage == "power") refreshPower();
    else if (m_activePage == "system") refreshSystem();
}

void NexusEngine::refreshAll() {
    refreshNetwork();
    refreshBluetooth();
    refreshAudio();
    refreshDisplay();
    refreshPower();
    refreshSystem();
}

// ---------------- NETWORK (Wi-Fi, Ethernet, VPN, USB Tethering) ----------------

void NexusEngine::refreshNetwork() {
    m_wifiEnabled = (runCmd("nmcli", { "radio", "wifi" }).toLower() == "enabled");
    m_wifiAvailable = false;

    QVariantList ifaces;
    const QString devOut = runCmd("nmcli", { "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device", "status" });
    for (const QString& line : devOut.split('\n', Qt::SkipEmptyParts)) {
        const QStringList p = line.split(':');
        if (p.size() < 3) continue;
        const QString dev = p[0];
        const QString rawType = p[1];
        const QString state = p[2];
        const QString conn = p.size() >= 4 ? p[3] : "";
        if (rawType == "loopback" || rawType == "bridge" || rawType == "wifi-p2p") continue;
        if (rawType == "wifi") m_wifiAvailable = true;

        bool isUsbTether = dev.startsWith("usb") || dev.startsWith("rndis") ||
                           dev.contains(QRegularExpression("^en[a-z0-9]*u[0-9]")) ||
                           QFileInfo("/sys/class/net/" + dev + "/device").canonicalFilePath().contains("/usb");

        QString kind = rawType.toUpper();
        if (isUsbTether) kind = "USB TETHERING";
        else if (rawType == "ethernet") kind = "ETHERNET";
        else if (rawType == "wifi") kind = "WI-FI";
        else if (rawType == "wireguard" || rawType == "tun") kind = "VPN";

        QString ip;
        if (state == "connected") {
            const QString ipOut = runCmd("nmcli", { "-g", "IP4.ADDRESS", "device", "show", dev });
            ip = ipOut.section('\n', 0, 0).section('/', 0, 0).trimmed();
        }

        ifaces.append(QVariantMap{
            { "device", dev },
            { "kind", kind },
            { "isUsb", isUsbTether },
            { "state", state },
            { "connected", state == "connected" },
            { "connection", conn.isEmpty() ? "Unassigned" : conn },
            { "ip", ip.isEmpty() ? "No IPv4" : ip }
        });
    }
    m_interfaces = ifaces;

    QVariantList nets;
    if (m_wifiAvailable && m_wifiEnabled) {
        const QString wOut = runCmd("nmcli", { "-t", "-f", "IN-USE,SSID,SIGNAL,SECURITY", "dev", "wifi", "list", "--rescan", "no" });
        QSet<QString> seen;
        for (const QString& line : wOut.split('\n', Qt::SkipEmptyParts)) {
            const QStringList p = line.split(':');
            if (p.size() < 4) continue;
            const bool inUse = (p[0].trimmed() == "*");
            const QString ssid = p[1].trimmed();
            if (ssid.isEmpty() || seen.contains(ssid)) continue;
            seen.insert(ssid);
            const int sig = p[2].toInt();
            const QString sec = p[3].trimmed();
            nets.append(QVariantMap{
                { "ssid", ssid },
                { "signal", sig },
                { "security", sec.isEmpty() ? "Open" : sec },
                { "secured", !sec.isEmpty() && sec != "--" },
                { "active", inUse }
            });
        }
    }
    m_wifiNetworks = nets;

    QVariantList vpnList;
    const QString cOut = runCmd("nmcli", { "-t", "-f", "NAME,TYPE,DEVICE", "connection", "show" });
    for (const QString& line : cOut.split('\n', Qt::SkipEmptyParts)) {
        const QStringList p = line.split(':');
        if (p.size() < 3) continue;
        const QString type = p[1];
        if (type == "vpn" || type == "wireguard") {
            vpnList.append(QVariantMap{
                { "name", p[0] },
                { "type", type.toUpper() },
                { "active", !p[2].trimmed().isEmpty() }
            });
        }
    }
    m_vpns = vpnList;
    emit networkChanged();
}

void NexusEngine::scanWifi() {
    if (m_busy) return;
    setBusy(true);
    setStatus("Scanning Wi-Fi networks...");
    auto* p = new QProcess(this);
    connect(p, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished), this, [this, p](int, QProcess::ExitStatus) {
        setBusy(false);
        p->deleteLater();
        refreshNetwork();
        setStatus("Wi-Fi scan complete");
    });
    p->start("nmcli", { "dev", "wifi", "rescan" });
}

void NexusEngine::toggleWifi(bool on) {
    runCmd("nmcli", { "radio", "wifi", on ? "on" : "off" });
    setStatus(on ? "Wi-Fi enabled" : "Wi-Fi disabled");
    QTimer::singleShot(450, this, &NexusEngine::refreshNetwork);
}

void NexusEngine::connectWifi(const QString& ssid, const QString& password) {
    if (m_busy || ssid.isEmpty()) return;
    setBusy(true);
    setStatus("Connecting to " + ssid + "...");
    auto* p = new QProcess(this);
    connect(p, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished), this, [this, p, ssid](int code, QProcess::ExitStatus st) {
        setBusy(false);
        const QString err = QString::fromUtf8(p->readAllStandardError()).trimmed();
        p->deleteLater();
        refreshNetwork();
        setStatus((st == QProcess::NormalExit && code == 0) ? ("Connected to " + ssid) : (err.isEmpty() ? "Wi-Fi connection failed" : err));
    });
    QStringList args = { "dev", "wifi", "connect", ssid };
    if (!password.isEmpty()) args << "password" << password;
    p->start("nmcli", args);
}

void NexusEngine::disconnectDevice(const QString& dev) {
    if (dev.isEmpty()) return;
    runCmd("nmcli", { "device", "disconnect", dev });
    setStatus("Disconnected " + dev);
    refreshNetwork();
}

void NexusEngine::toggleVpn(const QString& name, bool activate) {
    if (m_busy || name.isEmpty()) return;
    setBusy(true);
    setStatus((activate ? "Connecting VPN " : "Disconnecting VPN ") + name + "...");
    auto* p = new QProcess(this);
    connect(p, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished), this, [this, p, name, activate](int code, QProcess::ExitStatus st) {
        setBusy(false);
        const QString err = QString::fromUtf8(p->readAllStandardError()).trimmed();
        p->deleteLater();
        refreshNetwork();
        setStatus((st == QProcess::NormalExit && code == 0)
                      ? (name + (activate ? " connected" : " disconnected"))
                      : (err.isEmpty() ? "VPN toggle failed" : err));
    });
    p->start("nmcli", { "connection", activate ? "up" : "down", name });
}

void NexusEngine::importVpn(const QString& filePath) {
    QString clean = filePath.trimmed();
    if (clean.startsWith("~/")) clean = QDir::homePath() + clean.mid(1);
    if (!QFileInfo::exists(clean)) {
        setStatus("VPN file not found: " + clean);
        return;
    }
    const QString type = clean.endsWith(".conf", Qt::CaseInsensitive) ? "wireguard" : "openvpn";
    int rc = 1;
    const QString out = runCmd("nmcli", { "connection", "import", "type", type, "file", clean }, 5000, &rc);
    refreshNetwork();
    setStatus(rc == 0 ? ("Imported " + type + " profile") : (out.isEmpty() ? "Import failed (check OpenVPN/WireGuard plugin)" : out));
}

// ---------------- BLUETOOTH (BlueZ) ----------------

void NexusEngine::refreshBluetooth() {
    const QString show = runCmd("bluetoothctl", { "show" });
    m_btAvailable = show.contains("Controller ");
    m_btPowered = show.contains("Powered: yes");

    QVariantList list;
    if (m_btAvailable) {
        const QString devs = runCmd("bluetoothctl", { "devices" });
        for (const QString& line : devs.split('\n', Qt::SkipEmptyParts)) {
            if (!line.startsWith("Device ")) continue;
            const QString rest = line.mid(7).trimmed();
            const QString mac = rest.section(' ', 0, 0);
            const QString name = rest.section(' ', 1).trimmed();
            if (mac.isEmpty()) continue;

            const QString info = runCmd("bluetoothctl", { "info", mac }, 1200);
            const bool connected = info.contains("Connected: yes");
            const bool paired = info.contains("Paired: yes");
            const bool trusted = info.contains("Trusted: yes");

            int battery = -1;
            static const QRegularExpression batRe(R"(Battery Percentage:.*\(([0-9]+)\))");
            auto bm = batRe.match(info);
            if (bm.hasMatch()) battery = bm.captured(1).toInt();

            list.append(QVariantMap{
                { "mac", mac },
                { "name", name.isEmpty() ? mac : name },
                { "connected", connected },
                { "paired", paired },
                { "trusted", trusted },
                { "battery", battery }
            });
        }
    }
    m_btDevices = list;
    emit bluetoothChanged();
}

void NexusEngine::toggleBluetooth(bool on) {
    runCmd("bluetoothctl", { "power", on ? "on" : "off" });
    setStatus(on ? "Bluetooth powered on" : "Bluetooth powered off");
    QTimer::singleShot(400, this, &NexusEngine::refreshBluetooth);
}

void NexusEngine::scanBluetooth() {
    if (m_btScanning || !m_btAvailable) return;
    m_btScanning = true;
    emit bluetoothChanged();
    setStatus("Scanning for Bluetooth devices (6s)...");

    auto* p = new QProcess(this);
    connect(p, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished), this, [this, p](int, QProcess::ExitStatus) {
        m_btScanning = false;
        p->deleteLater();
        refreshBluetooth();
        setStatus("Bluetooth scan finished");
    });
    p->start("bluetoothctl", { "--timeout", "6", "scan", "on" });
}

void NexusEngine::connectBt(const QString& mac) {
    if (m_busy || mac.isEmpty()) return;
    setBusy(true);
    setStatus("Connecting " + mac + "...");
    auto* p = new QProcess(this);
    connect(p, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished), this, [this, p, mac](int code, QProcess::ExitStatus st) {
        setBusy(false);
        p->deleteLater();
        refreshBluetooth();
        setStatus((st == QProcess::NormalExit && code == 0) ? ("Connected " + mac) : ("Could not connect " + mac));
    });
    p->start("bluetoothctl", { "connect", mac });
}

void NexusEngine::disconnectBt(const QString& mac) {
    runCmd("bluetoothctl", { "disconnect", mac });
    setStatus("Disconnected " + mac);
    refreshBluetooth();
}

void NexusEngine::pairBt(const QString& mac) {
    if (m_busy || mac.isEmpty()) return;
    setBusy(true);
    setStatus("Pairing & trusting " + mac + "...");
    auto* p = new QProcess(this);
    connect(p, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished), this, [this, p, mac](int code, QProcess::ExitStatus st) {
        setBusy(false);
        p->deleteLater();
        if (st == QProcess::NormalExit && code == 0) {
            runCmd("bluetoothctl", { "trust", mac });
            runCmd("bluetoothctl", { "connect", mac }, 4000);
            setStatus("Paired & connected " + mac);
        } else {
            setStatus("Pairing failed for " + mac);
        }
        refreshBluetooth();
    });
    p->start("bluetoothctl", { "pair", mac });
}

void NexusEngine::removeBt(const QString& mac) {
    runCmd("bluetoothctl", { "remove", mac });
    setStatus("Forgot device " + mac);
    refreshBluetooth();
}

// ---------------- AUDIO (PipeWire / PulseAudio JSON) ----------------

static int extractPactlVolume(const QJsonObject& obj) {
    const QJsonObject vol = obj.value("volume").toObject();
    for (auto it = vol.begin(); it != vol.end(); ++it) {
        const QString pct = it.value().toObject().value("value_percent").toString();
        if (!pct.isEmpty()) {
            QString digits = pct;
            digits.remove('%');
            return std::clamp(digits.toInt(), 0, 150);
        }
    }
    return 0;
}

void NexusEngine::refreshAudio() {
    const QString infoOut = runCmd("pactl", { "-f", "json", "info" });
    const QJsonObject infoObj = QJsonDocument::fromJson(infoOut.toUtf8()).object();
    const QString defSink = infoObj.value("default_sink_name").toString();
    const QString defSource = infoObj.value("default_source_name").toString();

    QVariantList sinkList;
    const QJsonArray sinks = QJsonDocument::fromJson(runCmd("pactl", { "-f", "json", "list", "sinks" }).toUtf8()).array();
    for (const QJsonValue& v : sinks) {
        const QJsonObject o = v.toObject();
        const QString name = o.value("name").toString();
        const QString desc = o.value("description").toString();
        const bool isDef = (name == defSink);
        const int vol = extractPactlVolume(o);
        const bool muted = o.value("mute").toBool();
        if (isDef) {
            m_masterVol = vol;
            m_masterMuted = muted;
        }
        sinkList.append(QVariantMap{
            { "name", name },
            { "desc", desc.isEmpty() ? name : desc },
            { "isDefault", isDef },
            { "volume", vol },
            { "muted", muted }
        });
    }
    m_sinks = sinkList;

    QVariantList srcList;
    const QJsonArray sources = QJsonDocument::fromJson(runCmd("pactl", { "-f", "json", "list", "sources" }).toUtf8()).array();
    for (const QJsonValue& v : sources) {
        const QJsonObject o = v.toObject();
        const QString name = o.value("name").toString();
        if (name.endsWith(".monitor")) continue;
        const QString desc = o.value("description").toString();
        const bool isDef = (name == defSource);
        const int vol = extractPactlVolume(o);
        const bool muted = o.value("mute").toBool();
        if (isDef) {
            m_micVol = vol;
            m_micMuted = muted;
        }
        srcList.append(QVariantMap{
            { "name", name },
            { "desc", desc.isEmpty() ? name : desc },
            { "isDefault", isDef },
            { "volume", vol },
            { "muted", muted }
        });
    }
    m_sources = srcList;

    QVariantList streamList;
    const QJsonArray inputs = QJsonDocument::fromJson(runCmd("pactl", { "-f", "json", "list", "sink-inputs" }).toUtf8()).array();
    for (const QJsonValue& v : inputs) {
        const QJsonObject o = v.toObject();
        const QJsonObject props = o.value("properties").toObject();
        QString appName = props.value("application.name").toString();
        if (appName.isEmpty()) appName = props.value("node.name").toString("Audio Stream");
        const QString media = props.value("media.name").toString();
        streamList.append(QVariantMap{
            { "id", o.value("index").toInt() },
            { "appName", appName },
            { "mediaName", media },
            { "volume", extractPactlVolume(o) },
            { "muted", o.value("mute").toBool() }
        });
    }
    m_streams = streamList;
    emit audioChanged();
}

void NexusEngine::setMasterVolume(int percent) {
    const int clamped = std::clamp(percent, 0, 150);
    m_masterVol = clamped;
    runCmd("pactl", { "set-sink-volume", "@DEFAULT_SINK@", QString::number(clamped) + "%" });
    emit audioChanged();
}

void NexusEngine::toggleMasterMute() {
    runCmd("pactl", { "set-sink-mute", "@DEFAULT_SINK@", "toggle" });
    refreshAudio();
}

void NexusEngine::setMicVolume(int percent) {
    const int clamped = std::clamp(percent, 0, 150);
    m_micVol = clamped;
    runCmd("pactl", { "set-source-volume", "@DEFAULT_SOURCE@", QString::number(clamped) + "%" });
    emit audioChanged();
}

void NexusEngine::toggleMicMute() {
    runCmd("pactl", { "set-source-mute", "@DEFAULT_SOURCE@", "toggle" });
    refreshAudio();
}

void NexusEngine::setDefaultSink(const QString& sinkName) {
    runCmd("pactl", { "set-default-sink", sinkName });
    setStatus("Output device switched");
    refreshAudio();
}

void NexusEngine::setDefaultSource(const QString& sourceName) {
    runCmd("pactl", { "set-default-source", sourceName });
    setStatus("Input device switched");
    refreshAudio();
}

void NexusEngine::setStreamVolume(int streamId, int percent) {
    const int clamped = std::clamp(percent, 0, 150);
    runCmd("pactl", { "set-sink-input-volume", QString::number(streamId), QString::number(clamped) + "%" });
    for (QVariant& item : m_streams) {
        QVariantMap m = item.toMap();
        if (m.value("id").toInt() == streamId) {
            m["volume"] = clamped;
            item = m;
            break;
        }
    }
    emit audioChanged();
}

void NexusEngine::toggleStreamMute(int streamId) {
    runCmd("pactl", { "set-sink-input-mute", QString::number(streamId), "toggle" });
    refreshAudio();
}

// ---------------- DISPLAY (Hyprland Monitors, Brightness, Night Light) ----------------

void NexusEngine::refreshDisplay() {
    QVariantList mons;
    const QJsonArray arr = QJsonDocument::fromJson(runCmd("hyprctl", { "monitors", "-j" }).toUtf8()).array();
    for (const QJsonValue& v : arr) {
        const QJsonObject o = v.toObject();
        const int w = o.value("width").toInt();
        const int h = o.value("height").toInt();
        const double hz = o.value("refreshRate").toDouble();
        const double scale = o.value("scale").toDouble(1.0);

        QStringList modeList;
        const QJsonArray avail = o.value("availableModes").toArray();
        for (const QJsonValue& mv : avail) {
            const QString mStr = mv.toString();
            if (!mStr.isEmpty() && !modeList.contains(mStr)) modeList.append(mStr);
            if (modeList.size() >= 10) break;
        }
        const QString curMode = QString::number(w) + "x" + QString::number(h) + "@" + QString::number(hz, 'f', 2) + "Hz";
        if (!modeList.contains(curMode)) modeList.prepend(curMode);

        mons.append(QVariantMap{
            { "name", o.value("name").toString() },
            { "desc", o.value("description").toString() },
            { "width", w },
            { "height", h },
            { "refresh", QString::number(hz, 'f', 1) + " Hz" },
            { "scale", QString::number(scale, 'f', 2) },
            { "currentMode", curMode },
            { "modes", modeList }
        });
    }
    m_monitors = mons;

    int rc = 1;
    const QString curB = runCmd("brightnessctl", { "get" }, 1000, &rc);
    const QString maxB = (rc == 0) ? runCmd("brightnessctl", { "max" }, 1000, &rc) : "";
    if (rc == 0 && maxB.toInt() > 0) {
        m_brightnessAvail = true;
        m_brightness = std::clamp(static_cast<int>(std::round(100.0 * curB.toDouble() / maxB.toDouble())), 1, 100);
    } else {
        m_brightnessAvail = false;
    }

    int nlRc = 1;
    runCmd("pgrep", { "-x", "hyprsunset" }, 800, &nlRc);
    if (nlRc != 0) runCmd("pgrep", { "-x", "wlsunset" }, 800, &nlRc);
    m_nightLight = (nlRc == 0);
    emit displayChanged();
}

void NexusEngine::applyMonitor(const QString& name, const QString& mode, const QString& scale) {
    if (name.isEmpty()) return;
    QString cleanMode = mode;
    cleanMode.remove("Hz");
    const QString spec = name + "," + cleanMode + ",auto," + scale;
    runCmd("hyprctl", { "keyword", "monitor", spec });
    setStatus("Applied display profile: " + spec);
    QTimer::singleShot(350, this, &NexusEngine::refreshDisplay);
}

void NexusEngine::setBrightness(int percent) {
    if (!m_brightnessAvail) return;
    const int clamped = std::clamp(percent, 5, 100);
    m_brightness = clamped;
    runCmd("brightnessctl", { "set", QString::number(clamped) + "%" });
    emit displayChanged();
}

void NexusEngine::setNightLight(bool enabled, int tempK) {
    m_nightTemp = std::clamp(tempK, 2500, 6500);
    runCmd("pkill", { "-x", "hyprsunset" });
    runCmd("pkill", { "-x", "wlsunset" });

    if (!enabled) {
        m_nightLight = false;
        setStatus("Night Light off");
        emit displayChanged();
        return;
    }

    if (!QStandardPaths::findExecutable("hyprsunset").isEmpty()) {
        QProcess::startDetached("hyprsunset", { "-t", QString::number(m_nightTemp) });
        m_nightLight = true;
        setStatus("Night Light active (" + QString::number(m_nightTemp) + "K)");
    } else if (!QStandardPaths::findExecutable("wlsunset").isEmpty()) {
        QProcess::startDetached("wlsunset", { "-T", QString::number(m_nightTemp + 1), "-t", QString::number(m_nightTemp) });
        m_nightLight = true;
        setStatus("Night Light active (" + QString::number(m_nightTemp) + "K)");
    } else {
        m_nightLight = false;
        setStatus("Install hyprsunset or wlsunset for Night Light");
    }
    emit displayChanged();
}

// ---------------- POWER & BATTERY ----------------

void NexusEngine::refreshPower() {
    int rc = 1;
    const QString cur = runCmd("powerprofilesctl", { "get" }, 1200, &rc);
    if (rc == 0 && !cur.isEmpty()) m_powerProfile = cur;

    QStringList avail;
    const QString listOut = runCmd("powerprofilesctl", { "list" }, 1200);
    for (const QString& prof : { "power-saver", "balanced", "performance" }) {
        if (listOut.contains(QString(prof) + ":")) avail.append(prof);
    }
    if (avail.isEmpty()) avail = { "power-saver", "balanced" };
    m_availProfiles = avail;

    m_batPresent = false;
    m_batWatts.clear();
    m_batHealth.clear();
    QDir psDir("/sys/class/power_supply");
    for (const QString& entry : psDir.entryList(QDir::Dirs | QDir::NoDotAndDotDot)) {
        const QString base = "/sys/class/power_supply/" + entry;
        if (readFileText(base + "/type") != "Battery") continue;
        m_batPresent = true;
        m_batPct = readFileText(base + "/capacity").toInt();
        m_batStatus = readFileText(base + "/status");

        const double powerUw = readFileText(base + "/power_now").toDouble();
        if (powerUw > 0) {
            m_batWatts = QString::number(powerUw / 1000000.0, 'f', 1) + " W";
        } else {
            const double curUa = readFileText(base + "/current_now").toDouble();
            const double voltUv = readFileText(base + "/voltage_now").toDouble();
            if (curUa > 0 && voltUv > 0)
                m_batWatts = QString::number((curUa * voltUv) / 1e12, 'f', 1) + " W";
        }

        const double full = readFileText(base + "/energy_full").toDouble();
        const double design = readFileText(base + "/energy_full_design").toDouble();
        if (full > 0 && design > 0)
            m_batHealth = QString::number(std::clamp(static_cast<int>(std::round(100.0 * full / design)), 1, 100)) + "% design capacity";
        break;
    }
    if (!m_batPresent) {
        m_batStatus = "AC / Virtual Power";
    }
    emit powerChanged();
}

void NexusEngine::setPowerProfile(const QString& profile) {
    int rc = 1;
    runCmd("powerprofilesctl", { "set", profile }, 1500, &rc);
    if (rc == 0) {
        m_powerProfile = profile;
        setStatus("Power profile set to " + profile);
        emit powerChanged();
    } else {
        setStatus("Failed to switch power profile");
    }
}

// ---------------- SYSTEM, APPEARANCE & ABOUT ----------------

void NexusEngine::refreshSystem() {
    QVariantMap info;
    info["os"] = "Paradox OS (Fedora 45 Base)";
    info["kernel"] = runCmd("uname", { "-r" });
    info["host"] = runCmd("hostname", {});

    QString cpuModel = "Unknown CPU";
    {
        std::ifstream f("/proc/cpuinfo");
        std::string line;
        while (std::getline(f, line)) {
            if (line.rfind("model name", 0) == 0) {
                auto pos = line.find(':');
                if (pos != std::string::npos) {
                    cpuModel = QString::fromStdString(line.substr(pos + 1)).trimmed();
                    break;
                }
            }
        }
    }
    info["cpu"] = cpuModel;

    uint64_t memKb = 0;
    {
        std::ifstream f("/proc/meminfo");
        std::string k, u;
        uint64_t v = 0;
        while (f >> k >> v >> u) {
            if (k == "MemTotal:") { memKb = v; break; }
        }
    }
    info["ram"] = QString::number(static_cast<double>(memKb) / (1024.0 * 1024.0), 'f', 1) + " GB";

    QString gpu = "Wayland GPU";
    const QString pci = runCmd("lspci", {});
    for (const QString& line : pci.split('\n')) {
        if (line.contains("VGA compatible controller:") || line.contains("3D controller:")) {
            gpu = line.section(':', 2).trimmed();
            break;
        }
    }
    info["gpu"] = gpu;

    const QString hyprVer = runCmd("hyprctl", { "version" }).section('\n', 0, 0).trimmed();
    info["compositor"] = hyprVer.isEmpty() ? "Hyprland (Lua)" : hyprVer;
    m_sysInfo = info;
    emit systemChanged();
}

QVariantList NexusEngine::keybinds() const {
    return {
        QVariantMap{ { "keys", "Super + Space" }, { "desc", "Paradox Applications Launcher" } },
        QVariantMap{ { "keys", "Alt + W" }, { "desc", "Summon Radial Command Crown" } },
        QVariantMap{ { "keys", "Super + E" }, { "desc", "Open Rift File Manager" } },
        QVariantMap{ { "keys", "Super + I" }, { "desc", "Open Nexus Settings Hub" } },
        QVariantMap{ { "keys", "Ctrl + Shift + Esc" }, { "desc", "Open Pulse Task Manager" } },
        QVariantMap{ { "keys", "Print / Super + Shift + S" }, { "desc", "Shutter Screenshot & Screen Recorder" } },
        QVariantMap{ { "keys", "Super + V" }, { "desc", "Clipboard History Drawer" } },
        QVariantMap{ { "keys", "Super + W" }, { "desc", "Your Spaces Overview" } },
        QVariantMap{ { "keys", "Super + Ctrl + D / F4" }, { "desc", "Create / Close Dynamic Workspace" } },
        QVariantMap{ { "keys", "Super + M / Alt + M" }, { "desc", "Minimize to Clock Dock / Restore" } },
        QVariantMap{ { "keys", "Alt + F / Alt + Esc" }, { "desc", "Toggle Fullscreen / Force Revert" } },
    };
}

void NexusEngine::setThemeMode(bool light) {
    const QString bin = QDir::homePath() + "/.local/bin/paradox-theme-sync";
    QProcess::startDetached(bin, { light ? "light" : "dark" });
    setStatus(light ? "Switched OS to Chalk-Light" : "Switched OS to Moss-Dark");
}

void NexusEngine::launchTool(const QString& binary) {
    QProcess::startDetached(QDir::homePath() + "/.local/bin/" + binary, {});
}
