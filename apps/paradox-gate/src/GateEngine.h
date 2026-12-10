#pragma once

#include <QColor>
#include <QJsonObject>
#include <QLocalSocket>
#include <QObject>
#include <QStringList>
#include <QTimer>
#include <cstdint>

class GateEngine : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool previewMode READ previewMode CONSTANT)
    Q_PROPERTY(bool busy READ busy NOTIFY stateChanged)
    Q_PROPERTY(QString promptText READ promptText NOTIFY stateChanged)
    Q_PROPERTY(bool secretInput READ secretInput NOTIFY stateChanged)
    Q_PROPERTY(QString errorText READ errorText NOTIFY stateChanged)
    Q_PROPERTY(QString statusText READ statusText NOTIFY stateChanged)
    Q_PROPERTY(QString timeText READ timeText NOTIFY clockChanged)
    Q_PROPERTY(QString dateText READ dateText NOTIFY clockChanged)

    Q_PROPERTY(QStringList users READ users CONSTANT)
    Q_PROPERTY(QString selectedUser READ selectedUser WRITE setSelectedUser NOTIFY userChanged)
    Q_PROPERTY(QStringList sessionNames READ sessionNames CONSTANT)
    Q_PROPERTY(int sessionIndex READ sessionIndex WRITE setSessionIndex NOTIFY sessionChanged)

    // Active Realm styling loaded from /var/lib/paradox-gate/realm.json
    Q_PROPERTY(QString realmName READ realmName CONSTANT)
    Q_PROPERTY(QString realmTagline READ realmTagline CONSTANT)
    Q_PROPERTY(bool isLight READ isLight CONSTANT)
    Q_PROPERTY(int cardRadius READ cardRadius CONSTANT)
    Q_PROPERTY(int pillRadius READ pillRadius CONSTANT)
    Q_PROPERTY(int borderWidth READ borderWidth CONSTANT)
    Q_PROPERTY(bool specularRim READ specularRim CONSTANT)
    Q_PROPERTY(QString wallpaperPath READ wallpaperPath CONSTANT)

    Q_PROPERTY(QColor bg READ bg CONSTANT)
    Q_PROPERTY(QColor rail READ rail CONSTANT)
    Q_PROPERTY(QColor surface READ surface CONSTANT)
    Q_PROPERTY(QColor elevated READ elevated CONSTANT)
    Q_PROPERTY(QColor stroke READ stroke CONSTANT)
    Q_PROPERTY(QColor fg READ fg CONSTANT)
    Q_PROPERTY(QColor muted READ muted CONSTANT)
    Q_PROPERTY(QColor accent READ accent CONSTANT)
    Q_PROPERTY(QColor accentFg READ accentFg CONSTANT)
    Q_PROPERTY(QColor moss READ moss CONSTANT)
    Q_PROPERTY(QColor danger READ danger CONSTANT)

public:
    explicit GateEngine(bool forcePreview, QObject* parent = nullptr);

    bool previewMode() const { return m_preview; }
    bool busy() const { return m_busy; }
    QString promptText() const { return m_prompt; }
    bool secretInput() const { return m_secret; }
    QString errorText() const { return m_error; }
    QString statusText() const { return m_status; }
    QString timeText() const { return m_time; }
    QString dateText() const { return m_date; }

    QStringList users() const { return m_users; }
    QString selectedUser() const { return m_selectedUser; }
    QStringList sessionNames() const { return m_sessionNames; }
    int sessionIndex() const { return m_sessionIdx; }

    QString realmName() const { return m_realmName; }
    QString realmTagline() const { return m_realmTagline; }
    bool isLight() const { return m_light; }
    int cardRadius() const { return m_cardRadius; }
    int pillRadius() const { return m_pillRadius; }
    int borderWidth() const { return m_borderWidth; }
    bool specularRim() const { return m_specularRim; }
    QString wallpaperPath() const { return m_wallpaper; }

    QColor bg() const { return m_bg; }
    QColor rail() const { return m_rail; }
    QColor surface() const { return m_surface; }
    QColor elevated() const { return m_elevated; }
    QColor stroke() const { return m_stroke; }
    QColor fg() const { return m_fg; }
    QColor muted() const { return m_muted; }
    QColor accent() const { return m_accent; }
    QColor accentFg() const { return m_accentFg; }
    QColor moss() const { return m_moss; }
    QColor danger() const { return m_danger; }

    void setSelectedUser(const QString& user);
    void setSessionIndex(int idx);

    Q_INVOKABLE void submitResponse(const QString& input);
    Q_INVOKABLE void resetSession();
    Q_INVOKABLE void poweroff();
    Q_INVOKABLE void reboot();

signals:
    void stateChanged();
    void clockChanged();
    void userChanged();
    void sessionChanged();
    void authenticated();

private:
    void loadRealmTheme();
    void discoverUsers();
    void updateClock();
    void connectGreetd();
    void sendJson(const QJsonObject& obj);
    void onSocketReadyRead();
    void handleGreetdMessage(const QJsonObject& msg);

    QLocalSocket m_sock;
    QByteArray m_rxBuf;
    QTimer m_clockTimer;

    bool m_preview = false;
    bool m_busy = false;
    bool m_awaitingAuthReply = false;
    bool m_secret = true;
    QString m_sockPath;
    QString m_prompt = "Password";
    QString m_error;
    QString m_status;
    QString m_time;
    QString m_date;

    QStringList m_users;
    QString m_selectedUser;
    QStringList m_sessionNames = { "Paradox OS  (Hyprland)", "Wayland Shell  (TTY)" };
    QList<QStringList> m_sessionCmds = { { "Hyprland" }, { "foot" } };
    int m_sessionIdx = 0;

    QString m_realmName = "Moss";
    QString m_realmTagline = "Organic Sanctuary";
    bool m_light = false;
    int m_cardRadius = 12;
    int m_pillRadius = 8;
    int m_borderWidth = 1;
    bool m_specularRim = false;
    QString m_wallpaper;

    QColor m_bg{"#0D1210"}, m_rail{"#111715"}, m_surface{"#161E1B"}, m_elevated{"#1E2824"};
    QColor m_stroke{"#222E29"}, m_fg{"#ECEAE4"}, m_muted{"#7F8E87"}, m_accent{"#EFA27A"};
    QColor m_accentFg{"#0D1210"}, m_moss{"#8FB89F"}, m_danger{"#D47A6A"};
};
