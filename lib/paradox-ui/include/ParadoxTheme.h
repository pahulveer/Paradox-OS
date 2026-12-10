#pragma once

#include <QColor>
#include <QDir>
#include <QFile>
#include <QFileSystemWatcher>
#include <QJsonDocument>
#include <QJsonObject>
#include <QObject>

namespace Paradox {

class PxTheme : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString realmId READ realmId NOTIFY changed)
    Q_PROPERTY(QString realmName READ realmName NOTIFY changed)
    Q_PROPERTY(QString realmTagline READ realmTagline NOTIFY changed)
    Q_PROPERTY(bool isLight READ isLight NOTIFY changed)
    Q_PROPERTY(double radiusScale READ radiusScale NOTIFY changed)
    Q_PROPERTY(int cardRadius READ cardRadius NOTIFY changed)
    Q_PROPERTY(int pillRadius READ pillRadius NOTIFY changed)
    Q_PROPERTY(int borderWidth READ borderWidth NOTIFY changed)
    Q_PROPERTY(bool specularRim READ specularRim NOTIFY changed)

    Q_PROPERTY(QColor bg READ bg NOTIFY changed)
    Q_PROPERTY(QColor rail READ rail NOTIFY changed)
    Q_PROPERTY(QColor surface READ surface NOTIFY changed)
    Q_PROPERTY(QColor elevated READ elevated NOTIFY changed)
    Q_PROPERTY(QColor stroke READ stroke NOTIFY changed)
    Q_PROPERTY(QColor fg READ fg NOTIFY changed)
    Q_PROPERTY(QColor muted READ muted NOTIFY changed)
    Q_PROPERTY(QColor accent READ accent NOTIFY changed)
    Q_PROPERTY(QColor accentFg READ accentFg NOTIFY changed)
    Q_PROPERTY(QColor moss READ moss NOTIFY changed)
    Q_PROPERTY(QColor slate READ slate NOTIFY changed)
    Q_PROPERTY(QColor danger READ danger NOTIFY changed)

public:
    static PxTheme& instance() {
        static PxTheme inst;
        return inst;
    }

    QString realmId() const { return m_id; }
    QString realmName() const { return m_name; }
    QString realmTagline() const { return m_tagline; }
    bool isLight() const { return m_light; }
    double radiusScale() const { return m_radiusScale; }
    int cardRadius() const { return m_cardRadius; }
    int pillRadius() const { return m_pillRadius; }
    int borderWidth() const { return m_borderWidth; }
    bool specularRim() const { return m_specularRim; }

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
    QColor slate() const { return m_slate; }
    QColor danger() const { return m_danger; }

signals:
    void changed();

private:
    explicit PxTheme(QObject* parent = nullptr) : QObject(parent) {
        const QString dir = QDir::homePath() + "/.config/paradox";
        QDir().mkpath(dir);
        m_watcher.addPath(dir);
        const QString jsonPath = dir + "/realm.json";
        const QString modePath = dir + "/theme-mode";
        if (QFile::exists(jsonPath)) m_watcher.addPath(jsonPath);
        if (QFile::exists(modePath)) m_watcher.addPath(modePath);

        auto recheck = [this, jsonPath, modePath]() {
            if (QFile::exists(jsonPath) && !m_watcher.files().contains(jsonPath))
                m_watcher.addPath(jsonPath);
            if (QFile::exists(modePath) && !m_watcher.files().contains(modePath))
                m_watcher.addPath(modePath);
            reload();
        };
        connect(&m_watcher, &QFileSystemWatcher::fileChanged, this, recheck);
        connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, recheck);
        reload();
    }

    void reload() {
        const QString jsonPath = QDir::homePath() + "/.config/paradox/realm.json";
        QFile f(jsonPath);
        if (!f.open(QIODevice::ReadOnly)) return;
        const QJsonObject root = QJsonDocument::fromJson(f.readAll()).object();
        if (root.isEmpty()) return;

        m_id = root.value("id").toString("moss");
        m_name = root.value("name").toString("Moss");
        m_tagline = root.value("tagline").toString("Organic Sanctuary");
        m_light = root.value("light").toBool(false);
        m_radiusScale = root.value("radiusScale").toDouble(1.0);
        m_cardRadius = root.value("cardRadius").toInt(12);
        m_pillRadius = root.value("pillRadius").toInt(8);
        m_borderWidth = root.value("borderWidth").toInt(1);
        m_specularRim = root.value("specularRim").toBool(false);

        const QJsonObject pal = root.value("palette").toObject();
        auto col = [&pal](const char* key, const char* def) {
            return QColor(pal.value(key).toString(def));
        };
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
        m_slate    = col("slate", "#86AAB8");
        m_danger   = col("danger", "#D47A6A");

        emit changed();
    }

    QFileSystemWatcher m_watcher;
    QString m_id = "moss";
    QString m_name = "Moss";
    QString m_tagline = "Organic Sanctuary";
    bool m_light = false;
    double m_radiusScale = 1.0;
    int m_cardRadius = 12;
    int m_pillRadius = 8;
    int m_borderWidth = 1;
    bool m_specularRim = false;

    QColor m_bg{"#0D1210"}, m_rail{"#111715"}, m_surface{"#161E1B"}, m_elevated{"#1E2824"};
    QColor m_stroke{"#222E29"}, m_fg{"#ECEAE4"}, m_muted{"#7F8E87"}, m_accent{"#EFA27A"};
    QColor m_accentFg{"#0D1210"}, m_moss{"#8FB89F"}, m_slate{"#86AAB8"}, m_danger{"#D47A6A"};
};

} // namespace Paradox
