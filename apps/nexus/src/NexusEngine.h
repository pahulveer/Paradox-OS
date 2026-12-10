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

    // Network & Firewall
    Q_PROPERTY(bool wifiEnabled READ wifiEnabled NOTIFY networkChanged)
    Q_PROPERTY(bool wifiAvailable READ wifiAvailable NOTIFY networkChanged)
    Q_PROPERTY(QString activeConnName READ activeConnName NOTIFY networkChanged)
    Q_PROPERTY(QString activeIp READ activeIp NOTIFY networkChanged)
    Q_PROPERTY(QString activeGateway READ activeGateway NOTIFY networkChanged)
    Q_PROPERTY(QString activeDns READ activeDns NOTIFY networkChanged)
    Q_PROPERTY(QString dnsPreset READ dnsPreset NOTIFY networkChanged)
    Q_PROPERTY(bool firewallActive READ firewallActive NOTIFY networkChanged)
    Q_PROPERTY(QString firewallZone READ firewallZone NOTIFY networkChanged)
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

    // Personalization
    Q_PROPERTY(QString activeRealm READ activeRealm NOTIFY personalizationChanged)
    Q_PROPERTY(QString activeWallpaper READ activeWallpaper NOTIFY personalizationChanged)
    Q_PROPERTY(QVariantList wallpapers READ wallpapers NOTIFY personalizationChanged)
    Q_PROPERTY(int gapsIn READ gapsIn NOTIFY personalizationChanged)
    Q_PROPERTY(int gapsOut READ gapsOut NOTIFY personalizationChanged)
    Q_PROPERTY(int cornerRadius READ cornerRadius NOTIFY personalizationChanged)
    Q_PROPERTY(int borderSize READ borderSize NOTIFY personalizationChanged)

    // Mouse, Touchpad & Keyboard
    Q_PROPERTY(double pointerSpeed READ pointerSpeed NOTIFY inputChanged)
    Q_PROPERTY(QString accelProfile READ accelProfile NOTIFY inputChanged)
    Q_PROPERTY(bool naturalScroll READ naturalScroll NOTIFY inputChanged)
    Q_PROPERTY(bool touchpadNaturalScroll READ touchpadNaturalScroll NOTIFY inputChanged)
    Q_PROPERTY(bool tapToClick READ tapToClick NOTIFY inputChanged)
    Q_PROPERTY(int repeatRate READ repeatRate NOTIFY inputChanged)
    Q_PROPERTY(int repeatDelay READ repeatDelay NOTIFY inputChanged)

    // Power
    Q_PROPERTY(QString powerProfile READ powerProfile NOTIFY powerChanged)
    Q_PROPERTY(QStringList availableProfiles READ availableProfiles NOTIFY powerChanged)
    Q_PROPERTY(bool batteryPresent READ batteryPresent NOTIFY powerChanged)
    Q_PROPERTY(int batteryPercent READ batteryPercent NOTIFY powerChanged)
    Q_PROPERTY(QString batteryStatus READ batteryStatus NOTIFY powerChanged)
    Q_PROPERTY(QString batteryWatts READ batteryWatts NOTIFY powerChanged)
    Q_PROPERTY(QString batteryHealth READ batteryHealth NOTIFY powerChanged)

    // System & Privacy
    Q_PROPERTY(QVariantMap systemInfo READ systemInfo NOTIFY systemChanged)
    Q_PROPERTY(bool sshdActive READ sshdActive NOTIFY systemChanged)
    Q_PROPERTY(QStringList firewallServices READ firewallServices NOTIFY networkChanged)
    Q_PROPERTY(QVariantList keybinds READ keybinds CONSTANT)
    Q_PROPERTY(QVariantList searchCatalog READ searchCatalog CONSTANT)

public:
    explicit NexusEngine(QObject* parent = nullptr);

    bool isLight() const { return m_isLight; }
    QString activePage() const { return m_activePage; }
    bool busy() const { return m_busy; }
    QString statusText() const { return m_status; }

    bool wifiEnabled() const { return m_wifiEnabled; }
    bool wifiAvailable() const { return m_wifiAvailable; }
    QString activeConnName() const { return m_activeConnName; }
    QString activeIp() const { return m_activeIp; }
    QString activeGateway() const { return m_activeGateway; }
    QString activeDns() const { return m_activeDns; }
    QString dnsPreset() const { return m_dnsPreset; }
    bool firewallActive() const { return m_firewallActive; }
    QString firewallZone() const { return m_firewallZone; }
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

    QString activeRealm() const { return m_activeRealm; }
    QString activeWallpaper() const { return m_activeWallpaper; }
    QVariantList wallpapers() const { return m_wallpapers; }
    int gapsIn() const { return m_gapsIn; }
    int gapsOut() const { return m_gapsOut; }
    int cornerRadius() const { return m_cornerRadius; }
    int borderSize() const { return m_borderSize; }

    double pointerSpeed() const { return m_pointerSpeed; }
    QString accelProfile() const { return m_accelProfile; }
    bool naturalScroll() const { return m_naturalScroll; }
    bool touchpadNaturalScroll() const { return m_tpNaturalScroll; }
    bool tapToClick() const { return m_tapToClick; }
    int repeatRate() const { return m_repeatRate; }
    int repeatDelay() const { return m_repeatDelay; }

    QString powerProfile() const { return m_powerProfile; }
    QStringList availableProfiles() const { return m_availProfiles; }
    bool batteryPresent() const { return m_batPresent; }
    int batteryPercent() const { return m_batPct; }
    QString batteryStatus() const { return m_batStatus; }
    QString batteryWatts() const { return m_batWatts; }
    QString batteryHealth() const { return m_batHealth; }

    QVariantMap systemInfo() const { return m_sysInfo; }
    bool sshdActive() const { return m_sshdActive; }
    QStringList firewallServices() const { return m_firewallServices; }
    QVariantList keybinds() const;
    QVariantList searchCatalog() const;

    void setActivePage(const QString& page);

    Q_INVOKABLE void refreshActivePage();
    Q_INVOKABLE void refreshAll();

    // Network & Security
    Q_INVOKABLE void refreshNetwork();
    Q_INVOKABLE void scanWifi();
    Q_INVOKABLE void toggleWifi(bool on);
    Q_INVOKABLE void connectWifi(const QString& ssid, const QString& password);
    Q_INVOKABLE void disconnectDevice(const QString& dev);
    Q_INVOKABLE void setDnsPreset(const QString& preset);
    Q_INVOKABLE void toggleVpn(const QString& name, bool activate);
    Q_INVOKABLE void importVpn(const QString& filePath);
    Q_INVOKABLE void toggleFirewall(bool enable);

    // Bluetooth
    Q_INVOKABLE void refreshBluetooth();
    Q_INVOKABLE void toggleBluetooth(bool on);
    Q_INVOKABLE void scanBluetooth();
    Q_INVOKABLE void connectBt(const QString& mac);
    Q_INVOKABLE void disconnectBt(const QString& mac);
    Q_INVOKABLE void pairBt(const QString& mac);
    Q_INVOKABLE void removeBt(const QString& mac);

    // Audio
    Q_INVOKABLE void refreshAudio();
    Q_INVOKABLE void setMasterVolume(int percent);
    Q_INVOKABLE void toggleMasterMute();
    Q_INVOKABLE void setMicVolume(int percent);
    Q_INVOKABLE void toggleMicMute();
    Q_INVOKABLE void setDefaultSink(const QString& sinkName);
    Q_INVOKABLE void setDefaultSource(const QString& sourceName);
    Q_INVOKABLE void setStreamVolume(int streamId, int percent);
    Q_INVOKABLE void toggleStreamMute(int streamId);
    Q_INVOKABLE void playTestSound();

    // Display
    Q_INVOKABLE void refreshDisplay();
    Q_INVOKABLE void applyMonitor(const QString& name, const QString& mode, const QString& scale);
    Q_INVOKABLE void setBrightness(int percent);
    Q_INVOKABLE void setNightLight(bool enabled, int tempK);

    // Personalization
    Q_INVOKABLE void refreshPersonalization();
    Q_INVOKABLE void setRealm(const QString& realmId);
    Q_INVOKABLE void setThemeMode(bool light);
    Q_INVOKABLE void applyWallpaper(const QString& path);
    Q_INVOKABLE void setWindowGeometry(int gapsIn, int gapsOut, int radius, int border);

    // Input (Mouse, Touchpad, Keyboard)
    Q_INVOKABLE void refreshInput();
    Q_INVOKABLE void setPointerSpeed(double speed);
    Q_INVOKABLE void setAccelProfile(const QString& profile);
    Q_INVOKABLE void setNaturalScroll(bool enabled);
    Q_INVOKABLE void setTouchpadNaturalScroll(bool enabled);
    Q_INVOKABLE void setTapToClick(bool enabled);
    Q_INVOKABLE void setKeyboardRepeat(int rate, int delay);

    // Power
    Q_INVOKABLE void refreshPower();
    Q_INVOKABLE void setPowerProfile(const QString& profile);

    // System & Privacy
    Q_INVOKABLE void refreshSystem();
    Q_INVOKABLE void setHostname(const QString& newHost);
    Q_INVOKABLE void toggleSshd(bool enable);
    Q_INVOKABLE void lockScreenNow();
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
    void personalizationChanged();
    void inputChanged();
    void powerChanged();
    void systemChanged();

private:
    void syncTheme();
    void setStatus(const QString& msg);
    void setBusy(bool b);
    void persistOverrides();
    static QString runCmd(const QString& prog, const QStringList& args, int timeoutMs = 2500, int* exitCode = nullptr);
    static QString readFileText(const QString& path);
    static QVariant getHyprOption(const QString& option, const QVariant& fallback);

    QFileSystemWatcher m_themeWatcher;
    QString m_activePage = "system";
    QString m_status;
    bool m_isLight = false;
    bool m_busy = false;

    // Network
    bool m_wifiEnabled = false;
    bool m_wifiAvailable = false;
    QString m_activeConnName = "Offline";
    QString m_activeIp = "—";
    QString m_activeGateway = "—";
    QString m_activeDns = "Automatic";
    QString m_dnsPreset = "auto";
    bool m_firewallActive = false;
    QString m_firewallZone = "public";
    QStringList m_firewallServices;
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

    // Personalization
    QString m_activeRealm = "moss";
    QString m_activeWallpaper;
    QVariantList m_wallpapers;
    int m_gapsIn = 6;
    int m_gapsOut = 12;
    int m_cornerRadius = 12;
    int m_borderSize = 1;

    // Input
    double m_pointerSpeed = 0.0;
    QString m_accelProfile = "flat";
    bool m_naturalScroll = false;
    bool m_tpNaturalScroll = true;
    bool m_tapToClick = true;
    int m_repeatRate = 35;
    int m_repeatDelay = 250;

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
    bool m_sshdActive = false;
};
