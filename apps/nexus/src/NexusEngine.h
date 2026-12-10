#pragma once

#include <QFileSystemWatcher>
#include <QObject>
#include <QStringList>
#include <QVariantList>
#include <QVariantMap>

class NexusEngine : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool isLight READ isLight NOTIFY themeChanged)
    Q_PROPERTY(QString activePage READ activePage WRITE setActivePage NOTIFY activePageChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(QString statusText READ statusText NOTIFY statusChanged)

    // Network
    Q_PROPERTY(bool wifiEnabled READ wifiEnabled NOTIFY networkChanged)
    Q_PROPERTY(bool wifiAvailable READ wifiAvailable NOTIFY networkChanged)
    Q_PROPERTY(QVariantList interfaces READ interfaces NOTIFY networkChanged)
    Q_PROPERTY(QVariantList wifiNetworks READ wifiNetworks NOTIFY networkChanged)
    Q_PROPERTY(QVariantList vpns READ vpns NOTIFY networkChanged)

    // Bluetooth
    Q_PROPERTY(bool btAvailable READ btAvailable NOTIFY bluetoothChanged)
    Q_PROPERTY(bool btPowered READ btPowered NOTIFY bluetoothChanged)
    Q_PROPERTY(bool btScanning READ btScanning NOTIFY bluetoothChanged)
    Q_PROPERTY(QVariantList btDevices READ btDevices NOTIFY bluetoothChanged)

    // Audio
    Q_PROPERTY(int masterVolume READ masterVolume NOTIFY audioChanged)
    Q_PROPERTY(bool masterMuted READ masterMuted NOTIFY audioChanged)
    Q_PROPERTY(int micVolume READ micVolume NOTIFY audioChanged)
    Q_PROPERTY(bool micMuted READ micMuted NOTIFY audioChanged)
    Q_PROPERTY(QVariantList audioSinks READ audioSinks NOTIFY audioChanged)
    Q_PROPERTY(QVariantList audioSources READ audioSources NOTIFY audioChanged)
    Q_PROPERTY(QVariantList audioStreams READ audioStreams NOTIFY audioChanged)

    // Display
    Q_PROPERTY(QVariantList monitors READ monitors NOTIFY displayChanged)
    Q_PROPERTY(int brightness READ brightness NOTIFY displayChanged)
    Q_PROPERTY(bool brightnessAvailable READ brightnessAvailable NOTIFY displayChanged)
    Q_PROPERTY(bool nightLightActive READ nightLightActive NOTIFY displayChanged)
    Q_PROPERTY(int nightLightTemp READ nightLightTemp NOTIFY displayChanged)

    // Power
    Q_PROPERTY(QString powerProfile READ powerProfile NOTIFY powerChanged)
    Q_PROPERTY(QStringList availableProfiles READ availableProfiles NOTIFY powerChanged)
    Q_PROPERTY(bool batteryPresent READ batteryPresent NOTIFY powerChanged)
    Q_PROPERTY(int batteryPercent READ batteryPercent NOTIFY powerChanged)
    Q_PROPERTY(QString batteryStatus READ batteryStatus NOTIFY powerChanged)
    Q_PROPERTY(QString batteryWatts READ batteryWatts NOTIFY powerChanged)
    Q_PROPERTY(QString batteryHealth READ batteryHealth NOTIFY powerChanged)

    // System & About
    Q_PROPERTY(QVariantMap systemInfo READ systemInfo NOTIFY systemChanged)
    Q_PROPERTY(QVariantList keybinds READ keybinds CONSTANT)

public:
    explicit NexusEngine(QObject* parent = nullptr);

    bool isLight() const { return m_isLight; }
    QString activePage() const { return m_activePage; }
    bool busy() const { return m_busy; }
    QString statusText() const { return m_status; }

    bool wifiEnabled() const { return m_wifiEnabled; }
    bool wifiAvailable() const { return m_wifiAvailable; }
    QVariantList interfaces() const { return m_interfaces; }
    QVariantList wifiNetworks() const { return m_wifiNetworks; }
    QVariantList vpns() const { return m_vpns; }

    bool btAvailable() const { return m_btAvailable; }
    bool btPowered() const { return m_btPowered; }
    bool btScanning() const { return m_btScanning; }
    QVariantList btDevices() const { return m_btDevices; }

    int masterVolume() const { return m_masterVol; }
    bool masterMuted() const { return m_masterMuted; }
    int micVolume() const { return m_micVol; }
    bool micMuted() const { return m_micMuted; }
    QVariantList audioSinks() const { return m_sinks; }
    QVariantList audioSources() const { return m_sources; }
    QVariantList audioStreams() const { return m_streams; }

    QVariantList monitors() const { return m_monitors; }
    int brightness() const { return m_brightness; }
    bool brightnessAvailable() const { return m_brightnessAvail; }
    bool nightLightActive() const { return m_nightLight; }
    int nightLightTemp() const { return m_nightTemp; }

    QString powerProfile() const { return m_powerProfile; }
    QStringList availableProfiles() const { return m_availProfiles; }
    bool batteryPresent() const { return m_batPresent; }
    int batteryPercent() const { return m_batPct; }
    QString batteryStatus() const { return m_batStatus; }
    QString batteryWatts() const { return m_batWatts; }
    QString batteryHealth() const { return m_batHealth; }

    QVariantMap systemInfo() const { return m_sysInfo; }
    QVariantList keybinds() const;

    void setActivePage(const QString& page);

    Q_INVOKABLE void refreshActivePage();
    Q_INVOKABLE void refreshAll();

    // Network actions
    Q_INVOKABLE void refreshNetwork();
    Q_INVOKABLE void scanWifi();
    Q_INVOKABLE void toggleWifi(bool on);
    Q_INVOKABLE void connectWifi(const QString& ssid, const QString& password);
    Q_INVOKABLE void disconnectDevice(const QString& dev);
    Q_INVOKABLE void toggleVpn(const QString& name, bool activate);
    Q_INVOKABLE void importVpn(const QString& filePath);

    // Bluetooth actions
    Q_INVOKABLE void refreshBluetooth();
    Q_INVOKABLE void toggleBluetooth(bool on);
    Q_INVOKABLE void scanBluetooth();
    Q_INVOKABLE void connectBt(const QString& mac);
    Q_INVOKABLE void disconnectBt(const QString& mac);
    Q_INVOKABLE void pairBt(const QString& mac);
    Q_INVOKABLE void removeBt(const QString& mac);

    // Audio actions
    Q_INVOKABLE void refreshAudio();
    Q_INVOKABLE void setMasterVolume(int percent);
    Q_INVOKABLE void toggleMasterMute();
    Q_INVOKABLE void setMicVolume(int percent);
    Q_INVOKABLE void toggleMicMute();
    Q_INVOKABLE void setDefaultSink(const QString& sinkName);
    Q_INVOKABLE void setDefaultSource(const QString& sourceName);
    Q_INVOKABLE void setStreamVolume(int streamId, int percent);
    Q_INVOKABLE void toggleStreamMute(int streamId);

    // Display actions
    Q_INVOKABLE void refreshDisplay();
    Q_INVOKABLE void applyMonitor(const QString& name, const QString& mode, const QString& scale);
    Q_INVOKABLE void setBrightness(int percent);
    Q_INVOKABLE void setNightLight(bool enabled, int tempK);

    // Power actions
    Q_INVOKABLE void refreshPower();
    Q_INVOKABLE void setPowerProfile(const QString& profile);

    // System actions
    Q_INVOKABLE void refreshSystem();
    Q_INVOKABLE void setThemeMode(bool light);
    Q_INVOKABLE void launchTool(const QString& binary);

signals:
    void themeChanged();
    void activePageChanged();
    void busyChanged();
    void statusChanged();
    void networkChanged();
    void bluetoothChanged();
    void audioChanged();
    void displayChanged();
    void powerChanged();
    void systemChanged();

private:
    void syncTheme();
    void setStatus(const QString& msg);
    void setBusy(bool b);
    static QString runCmd(const QString& prog, const QStringList& args, int timeoutMs = 2500, int* exitCode = nullptr);
    static QString readFileText(const QString& path);

    QFileSystemWatcher m_themeWatcher;
    QString m_activePage = "network";
    QString m_status;
    bool m_isLight = false;
    bool m_busy = false;

    // Network
    bool m_wifiEnabled = false;
    bool m_wifiAvailable = false;
    QVariantList m_interfaces;
    QVariantList m_wifiNetworks;
    QVariantList m_vpns;

    // Bluetooth
    bool m_btAvailable = false;
    bool m_btPowered = false;
    bool m_btScanning = false;
    QVariantList m_btDevices;

    // Audio
    int m_masterVol = 50;
    bool m_masterMuted = false;
    int m_micVol = 50;
    bool m_micMuted = false;
    QVariantList m_sinks;
    QVariantList m_sources;
    QVariantList m_streams;

    // Display
    QVariantList m_monitors;
    int m_brightness = 100;
    bool m_brightnessAvail = false;
    bool m_nightLight = false;
    int m_nightTemp = 4200;

    // Power
    QString m_powerProfile = "balanced";
    QStringList m_availProfiles;
    bool m_batPresent = false;
    int m_batPct = 100;
    QString m_batStatus = "AC Power";
    QString m_batWatts;
    QString m_batHealth;

    // System
    QVariantMap m_sysInfo;
};
