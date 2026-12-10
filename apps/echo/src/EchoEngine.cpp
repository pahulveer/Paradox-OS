#include "EchoEngine.h"

#include <QDir>
#include <QFile>
#include <QFileDialog>
#include <QFileInfo>
#include <QSet>
#include <QUrl>

EchoEngine::EchoEngine(QObject* parent) : QObject(parent) {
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

void EchoEngine::syncTheme() {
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

void EchoEngine::openMedia(const QString& path) {
    QFileInfo fi(path);
    if (!fi.exists() || !fi.isFile()) return;
    m_path = fi.canonicalFilePath().isEmpty() ? fi.absoluteFilePath() : fi.canonicalFilePath();
    m_url = QUrl::fromLocalFile(m_path).toString();
    m_title = fi.completeBaseName();

    static const QSet<QString> audioExts = { "mp3", "flac", "wav", "ogg", "m4a", "opus", "aac" };
    m_audioOnly = audioExts.contains(fi.suffix().toLower());

    QDir parentDir = fi.absoluteDir();
    const QFileInfoList items = parentDir.entryInfoList(
        { "*.mp4", "*.mkv", "*.webm", "*.mov", "*.mp3", "*.flac", "*.wav", "*.ogg", "*.m4a", "*.opus" },
        QDir::Files, QDir::Name);
    m_playlist.clear();
    for (const QFileInfo& it : items) m_playlist.append(it.absoluteFilePath());
    m_index = m_playlist.indexOf(m_path);
    emit mediaChanged();
}

void EchoEngine::openFileDialog() {
    const QString fp = QFileDialog::getOpenFileName(
        nullptr, "Open Audio or Video in Echo", QDir::homePath(),
        "Media Files (*.mp4 *.mkv *.webm *.mov *.mp3 *.flac *.wav *.ogg *.m4a *.opus)");
    if (!fp.isEmpty()) openMedia(fp);
}

void EchoEngine::nextTrack() {
    if (m_playlist.isEmpty()) return;
    openMedia(m_playlist[(m_index + 1) % m_playlist.size()]);
}

void EchoEngine::prevTrack() {
    if (m_playlist.isEmpty()) return;
    openMedia(m_playlist[(m_index - 1 + m_playlist.size()) % m_playlist.size()]);
}

QString EchoEngine::formatMs(qint64 ms) const {
    if (ms <= 0) return "00:00";
    qint64 totalSec = ms / 1000;
    qint64 mins = totalSec / 60;
    qint64 secs = totalSec % 60;
    return QString("%1:%2").arg(mins, 2, 10, QChar('0')).arg(secs, 2, 10, QChar('0'));
}

QString EchoEngine::baseNameFor(const QString& path) const {
    return QFileInfo(path).completeBaseName();
}
