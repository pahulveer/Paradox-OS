#pragma once

#include <QFileSystemWatcher>
#include <QObject>
#include <QVariantList>

class VaultEngine : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool isLight READ isLight NOTIFY themeChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(QVariantList disks READ disks NOTIFY disksChanged)
    Q_PROPERTY(QString statusText READ statusText NOTIFY statusChanged)
    Q_PROPERTY(QString smartOutput READ smartOutput NOTIFY smartChanged)

public:
    explicit VaultEngine(QObject* parent = nullptr);

    bool isLight() const { return m_isLight; }
    bool busy() const { return m_busy; }
    QVariantList disks() const { return m_disks; }
    QString statusText() const { return m_status; }
    QString smartOutput() const { return m_smartOutput; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void mountPartition(const QString& devPath);
    Q_INVOKABLE void unmountPartition(const QString& devPath);
    Q_INVOKABLE void ejectDisk(const QString& devPath);
    Q_INVOKABLE void openInRift(const QString& mountPoint);
    Q_INVOKABLE void checkSmart(const QString& diskPath);
    Q_INVOKABLE void formatPartition(const QString& devPath, const QString& fsType, const QString& label);
    Q_INVOKABLE void flashIsoToUsb(const QString& diskPath, const QString& isoPath);

signals:
    void themeChanged();
    void busyChanged();
    void disksChanged();
    void statusChanged();
    void smartChanged();

private:
    void syncTheme();
    void setStatus(const QString& msg);
    void setBusy(bool b);
    static QString formatBytes(qint64 bytes);
    static bool isProtectedMount(const QString& mp);

    QFileSystemWatcher m_themeWatcher;
    QVariantList m_disks;
    QString m_status;
    QString m_smartOutput;
    bool m_isLight = false;
    bool m_busy = false;
};
