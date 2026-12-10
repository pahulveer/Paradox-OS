#include "GateEngine.h"

#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QJsonArray>
#include <QJsonDocument>
#include <QProcess>
#include <cstring>
#include <pwd.h>

GateEngine::GateEngine(bool forcePreview, QObject* parent) : QObject(parent) {
    m_sockPath = qEnvironmentVariable("GREETD_SOCK");
    m_preview = forcePreview || m_sockPath.isEmpty();

    loadRealmTheme();
    discoverUsers();
    updateClock();

    connect(&m_clockTimer, &QTimer::timeout, this, &GateEngine::updateClock);
    m_clockTimer.start(1000);

    if (!m_preview) {
        connect(&m_sock, &QLocalSocket::readyRead, this, &GateEngine::onSocketReadyRead);
        connect(&m_sock, &QLocalSocket::errorOccurred, this, [this](QLocalSocket::LocalSocketError) {
            m_busy = false;
            m_error = "greetd IPC error: " + m_sock.errorString();
            emit stateChanged();
        });
        connectGreetd();
    } else {
        m_status = "Preview Mode  \u00B7  Live Realm Theme Active";
    }
}

void GateEngine::loadRealmTheme() {
    QStringList candidates = {
        "/var/lib/paradox-gate/realm.json",
        QDir::homePath() + "/.config/paradox/realm.json"
    };
    if (m_preview && QFile::exists(candidates[1])) {
        std::swap(candidates[0], candidates[1]);
    }

    for (const QString& path : candidates) {
        QFile f(path);
        if (!f.open(QIODevice::ReadOnly)) continue;
        const QJsonObject root = QJsonDocument::fromJson(f.readAll()).object();
        if (root.isEmpty()) continue;

        m_realmName = root.value("name").toString("Moss");
        m_realmTagline = root.value("tagline").toString("Organic Sanctuary");
        m_light = root.value("light").toBool(false);
        m_cardRadius = root.value("cardRadius").toInt(12);
        m_pillRadius = root.value("pillRadius").toInt(8);
        m_borderWidth = root.value("borderWidth").toInt(1);
        m_specularRim = root.value("specularRim").toBool(false);

        const QString wp = root.value("wallpaper").toString();
        if (!wp.isEmpty() && QFileInfo::exists(wp)) m_wallpaper = wp;

        const QJsonObject pal = root.value("palette").toObject();
        auto col = [&pal](const char* k, const char* def) { return QColor(pal.value(k).toString(def)); };
        m_bg       = col("bg", "#0D1210");
        m_rail     = col("rail", "#111715");
        m_surface  = col("surface", "#161E1B");
        m_elevated = col("elevated", "#1E2824");
        m_stroke   = col("stroke", "#222E29");
        m_fg       = col("fg", "#ECEAE4");
        m_muted    = col("muted", "#7F8E87");
        m_accent   = col("accent", "#EFA27A");
        m_accentFg = col("accentFg", "#0D1210");
        m_moss     = col("moss", "#8FB89F");
        m_danger   = col("danger", "#D47A6A");
        break;
    }
}

void GateEngine::discoverUsers() {
    ::setpwent();
    while (struct passwd* pw = ::getpwent()) {
        if (pw->pw_uid >= 1000 && pw->pw_uid < 60000 && pw->pw_name) {
            const QString sh = QString::fromUtf8(pw->pw_shell);
            if (!sh.endsWith("nologin") && !sh.endsWith("/false")) {
                m_users.append(QString::fromUtf8(pw->pw_name));
            }
        }
    }
    ::endpwent();

    if (m_users.isEmpty()) m_users << "creberus";
    m_selectedUser = m_users.contains("creberus") ? "creberus" : m_users.first();
}

void GateEngine::updateClock() {
    const QDateTime now = QDateTime::currentDateTime();
    m_time = now.toString("HH:mm");
    m_date = now.toString("dddd, dd MMMM yyyy");
    emit clockChanged();
}

void GateEngine::setSelectedUser(const QString& user) {
    if (user == m_selectedUser || !m_users.contains(user)) return;
    m_selectedUser = user;
    emit userChanged();
    resetSession();
}

void GateEngine::setSessionIndex(int idx) {
    if (idx < 0 || idx >= m_sessionNames.size() || idx == m_sessionIdx) return;
    m_sessionIdx = idx;
    emit sessionChanged();
}

void GateEngine::connectGreetd() {
    m_sock.abort();
    m_rxBuf.clear();
    m_sock.connectToServer(m_sockPath);
    if (!m_sock.waitForConnected(2000)) {
        m_error = "Unable to connect to greetd";
        emit stateChanged();
        return;
    }
    resetSession();
}

void GateEngine::sendJson(const QJsonObject& obj) {
    if (m_sock.state() != QLocalSocket::ConnectedState) return;
    const QByteArray payload = QJsonDocument(obj).toJson(QJsonDocument::Compact);
    uint32_t len = static_cast<uint32_t>(payload.size());
    QByteArray frame(sizeof(uint32_t) + payload.size(), Qt::Uninitialized);
    std::memcpy(frame.data(), &len, sizeof(uint32_t));
    std::memcpy(frame.data() + sizeof(uint32_t), payload.constData(), payload.size());
    m_sock.write(frame);
    m_sock.flush();
}

void GateEngine::resetSession() {
    m_error.clear();
    m_secret = true;
    m_prompt = "Password";
    m_awaitingAuthReply = false;
    if (m_preview) {
        emit stateChanged();
        return;
    }
    m_busy = true;
    emit stateChanged();
    sendJson(QJsonObject{ { "type", "cancel_session" } });
    sendJson(QJsonObject{
        { "type", "create_session" },
        { "username", m_selectedUser }
    });
}

void GateEngine::submitResponse(const QString& input) {
    if (m_busy) return;
    m_error.clear();

    if (m_preview) {
        if (input.isEmpty()) {
            m_error = "Enter any password to test preview unlock";
            emit stateChanged();
            return;
        }
        m_status = "Authenticated " + m_selectedUser + " -> " + m_sessionNames[m_sessionIdx];
        emit stateChanged();
        QTimer::singleShot(500, qApp, &QGuiApplication::quit);
        return;
    }

    m_busy = true;
    emit stateChanged();

    if (m_awaitingAuthReply) {
        m_awaitingAuthReply = false;
        sendJson(QJsonObject{
            { "type", "post_auth_message_response" },
            { "response", input }
        });
    } else {
        sendJson(QJsonObject{
            { "type", "create_session" },
            { "username", m_selectedUser }
        });
    }
}

void GateEngine::onSocketReadyRead() {
    m_rxBuf.append(m_sock.readAll());
    while (m_rxBuf.size() >= static_cast<int>(sizeof(uint32_t))) {
        uint32_t len = 0;
        std::memcpy(&len, m_rxBuf.constData(), sizeof(uint32_t));
        if (m_rxBuf.size() < static_cast<int>(sizeof(uint32_t) + len)) break;
        const QByteArray body = m_rxBuf.mid(sizeof(uint32_t), static_cast<int>(len));
        m_rxBuf.remove(0, static_cast<int>(sizeof(uint32_t) + len));
        const QJsonObject msg = QJsonDocument::fromJson(body).object();
        if (!msg.isEmpty()) handleGreetdMessage(msg);
    }
}

void GateEngine::handleGreetdMessage(const QJsonObject& msg) {
    const QString type = msg.value("type").toString();

    if (type == "auth_message") {
        const QString mtype = msg.value("auth_message_type").toString();
        const QString text = msg.value("auth_message").toString().trimmed();
        if (mtype == "secret" || mtype == "visible") {
            m_busy = false;
            m_awaitingAuthReply = true;
            m_secret = (mtype == "secret");
            m_prompt = text.isEmpty() ? "Password" : text;
            emit stateChanged();
        } else if (mtype == "error") {
            m_error = text;
            sendJson(QJsonObject{ { "type", "post_auth_message_response" } });
        } else {
            m_status = text;
            sendJson(QJsonObject{ { "type", "post_auth_message_response" } });
        }
    } else if (type == "success") {
        m_busy = false;
        m_status = "Launching " + m_sessionNames[m_sessionIdx] + "...";
        emit stateChanged();
        emit authenticated();

        QJsonArray cmdArr;
        for (const QString& tok : m_sessionCmds[m_sessionIdx]) cmdArr.append(tok);
        sendJson(QJsonObject{
            { "type", "start_session" },
            { "cmd", cmdArr },
            { "env", QJsonArray() }
        });
        QTimer::singleShot(350, qApp, &QGuiApplication::quit);
    } else if (type == "error") {
        m_busy = false;
        m_awaitingAuthReply = false;
        const QString etype = msg.value("error_type").toString();
        m_error = (etype == "auth_error") ? "Incorrect password" : msg.value("description").toString("Authentication failed");
        emit stateChanged();
        sendJson(QJsonObject{ { "type", "cancel_session" } });
        sendJson(QJsonObject{
            { "type", "create_session" },
            { "username", m_selectedUser }
        });
    }
}

void GateEngine::poweroff() {
    if (m_preview) { qApp->quit(); return; }
    QProcess::startDetached("systemctl", { "poweroff" });
}

void GateEngine::reboot() {
    if (m_preview) { qApp->quit(); return; }
    QProcess::startDetached("systemctl", { "reboot" });
}
