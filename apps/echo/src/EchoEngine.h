#pragma once

#include <QFileSystemWatcher>
#include <QObject>
#include <QStringList>

class EchoEngine : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool isLight READ isLight NOTIFY themeChanged)
    Q_PROPERTY(QString currentPath READ currentPath NOTIFY mediaChanged)
    Q_PROPERTY(QString currentUrl READ currentUrl NOTIFY mediaChanged)
    Q_PROPERTY(QString trackTitle READ trackTitle NOTIFY mediaChanged)
    Q_PROPERTY(bool isAudioOnly READ isAudioOnly NOTIFY mediaChanged)
    Q_PROPERTY(QStringList playlist READ playlist NOTIFY mediaChanged)
    Q_PROPERTY(int currentIndex READ currentIndex NOTIFY mediaChanged)

public:
    explicit EchoEngine(QObject* parent = nullptr);

    bool isLight() const { return m_isLight; }
    QString currentPath() const { return m_path; }
    QString currentUrl() const { return m_url; }
    QString trackTitle() const { return m_title; }
    bool isAudioOnly() const { return m_audioOnly; }
    QStringList playlist() const { return m_playlist; }
    int currentIndex() const { return m_index; }

    Q_INVOKABLE void openMedia(const QString& path);
    Q_INVOKABLE void openFileDialog();
    Q_INVOKABLE void nextTrack();
    Q_INVOKABLE void prevTrack();
    Q_INVOKABLE QString formatMs(qint64 ms) const;
    Q_INVOKABLE QString baseNameFor(const QString& path) const;

signals:
    void themeChanged();
    void mediaChanged();

private:
    void syncTheme();

    QFileSystemWatcher m_themeWatcher;
    QString m_path;
    QString m_url;
    QString m_title = "No Media Loaded";
    QStringList m_playlist;
    int m_index = -1;
    bool m_audioOnly = false;
    bool m_isLight = false;
};
