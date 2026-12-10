#pragma once

#include <QFileSystemWatcher>
#include <QObject>
#include <QVariantList>

class AetherEngine : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool isLight READ isLight NOTIFY themeChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(bool flathubEnabled READ flathubEnabled NOTIFY statusChanged)
    Q_PROPERTY(QString statusText READ statusText NOTIFY statusChanged)
    Q_PROPERTY(QVariantList searchResults READ searchResults NOTIFY searchChanged)
    Q_PROPERTY(QVariantList installedPackages READ installedPackages NOTIFY installedChanged)
    Q_PROPERTY(QVariantList updates READ updates NOTIFY updatesChanged)

public:
    explicit AetherEngine(QObject* parent = nullptr);

    bool isLight() const { return m_isLight; }
    bool busy() const { return m_busy; }
    bool flathubEnabled() const { return m_flathubEnabled; }
    QString statusText() const { return m_status; }
    QVariantList searchResults() const { return m_searchResults; }
    QVariantList installedPackages() const { return m_installed; }
    QVariantList updates() const { return m_updates; }

    Q_INVOKABLE void search(const QString& query);
    Q_INVOKABLE void refreshInstalled(const QString& filter = QString());
    Q_INVOKABLE void checkUpdates();
    Q_INVOKABLE void enableFlathub();
    Q_INVOKABLE void installPackage(const QString& source, const QString& pkgId, const QString& name);
    Q_INVOKABLE void removePackage(const QString& source, const QString& pkgId, const QString& name);
    Q_INVOKABLE void upgradeAll();

signals:
    void themeChanged();
    void busyChanged();
    void statusChanged();
    void searchChanged();
    void installedChanged();
    void updatesChanged();

private:
    void syncTheme();
    void setBusy(bool b);
    void setStatus(const QString& msg);
    void checkFlathub();
    void runInTerminal(const QString& title, const QString& bashCmd);

    QFileSystemWatcher m_themeWatcher;
    QVariantList m_searchResults;
    QVariantList m_installed;
    QVariantList m_updates;
    QString m_status;
    bool m_isLight = false;
    bool m_busy = false;
    bool m_flathubEnabled = false;
};
