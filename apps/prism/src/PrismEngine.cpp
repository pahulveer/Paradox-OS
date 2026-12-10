#include "PrismEngine.h"

#include <QClipboard>
#include <QDir>
#include <QFile>
#include <QFileDialog>
#include <QFileInfo>
#include <QGuiApplication>
#include <QProcess>
#include <QSet>
#include <QStandardPaths>
#include <QTransform>
#include <algorithm>

PrismEngine::PrismEngine(QObject* parent) : QObject(parent) {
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

    for (const QString& dir : { QDir::homePath() + "/Pictures/Screenshots", QDir::homePath() + "/Pictures" }) {
        QDir d(dir);
        if (!d.exists()) continue;
        const QFileInfoList list = d.entryInfoList({ "*.png", "*.jpg", "*.jpeg", "*.webp" }, QDir::Files, QDir::Time);
        if (!list.isEmpty()) {
            openImage(list.first().absoluteFilePath());
            break;
        }
    }
}

void PrismEngine::syncTheme() {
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

void PrismEngine::setStatus(const QString& msg) {
    m_status = msg;
    emit statusChanged();
}

void PrismEngine::openImage(const QString& path) {
    QFileInfo fi(path);
    if (!fi.exists() || !fi.isFile()) return;
    m_path = fi.canonicalFilePath().isEmpty() ? fi.absoluteFilePath() : fi.canonicalFilePath();
    m_fileName = fi.fileName();

    QDir parentDir = fi.absoluteDir();
    const QFileInfoList sibs = parentDir.entryInfoList(
        { "*.png", "*.jpg", "*.jpeg", "*.webp", "*.bmp", "*.gif" }, QDir::Files, QDir::Name);
    m_siblings.clear();
    for (const QFileInfo& s : sibs) m_siblings.append(s.absoluteFilePath());
    m_index = m_siblings.indexOf(m_path);

    loadMetadata();
    ++m_version;
    emit imageChanged();
}

void PrismEngine::loadMetadata() {
    QFileInfo fi(m_path);
    qint64 b = fi.size();
    m_sizeText = b < 1024 * 1024 ? (QString::number(b / 1024.0, 'f', 1) + " KB")
                                 : (QString::number(b / (1024.0 * 1024.0), 'f', 2) + " MB");
    m_img.load(m_path);
    if (!m_img.isNull()) {
        m_dims = QString::number(m_img.width()) + " \u00D7 " + QString::number(m_img.height());
    } else {
        m_dims = "—";
    }
}

void PrismEngine::openFileDialog() {
    const QString fp = QFileDialog::getOpenFileName(
        nullptr, "Open Image in Prism", QDir::homePath() + "/Pictures",
        "Images (*.png *.jpg *.jpeg *.webp *.bmp *.gif *.svg)");
    if (!fp.isEmpty()) openImage(fp);
}

void PrismEngine::nextImage() {
    if (m_siblings.isEmpty()) return;
    openImage(m_siblings[(m_index + 1) % m_siblings.size()]);
}

void PrismEngine::prevImage() {
    if (m_siblings.isEmpty()) return;
    openImage(m_siblings[(m_index - 1 + m_siblings.size()) % m_siblings.size()]);
}

void PrismEngine::rotateImage(int degrees) {
    if (m_img.isNull() || m_path.isEmpty()) return;
    QTransform tf;
    tf.rotate(degrees);
    m_img = m_img.transformed(tf, Qt::SmoothTransformation);
    if (m_img.save(m_path)) {
        loadMetadata();
        ++m_version;
        emit imageChanged();
        setStatus("Rotated " + QString::number(degrees) + "°");
    }
}

void PrismEngine::flipHorizontal() {
    if (m_img.isNull() || m_path.isEmpty()) return;
    m_img = m_img.flipped(Qt::Horizontal);
    if (m_img.save(m_path)) {
        ++m_version;
        emit imageChanged();
        setStatus("Flipped horizontally");
    }
}

void PrismEngine::samplePixel(double normX, double normY) {
    if (m_img.isNull()) return;
    int px = std::clamp(static_cast<int>(normX * m_img.width()), 0, m_img.width() - 1);
    int py = std::clamp(static_cast<int>(normY * m_img.height()), 0, m_img.height() - 1);
    const QColor c = m_img.pixelColor(px, py);
    m_pickedHex = c.name(QColor::HexRgb).toUpper();
    if (auto* cb = QGuiApplication::clipboard()) cb->setText(m_pickedHex);
    emit colorPicked();
    setStatus("Sampled " + m_pickedHex + " (copied to clipboard)");
}

void PrismEngine::setAsWallpaper() {
    if (m_path.isEmpty()) return;
    QFile f(QDir::homePath() + "/.config/paradox/wallpaper");
    if (f.open(QIODevice::WriteOnly | QIODevice::Text)) f.write(m_path.toUtf8());
    if (!QStandardPaths::findExecutable("swww").isEmpty()) {
        QProcess::startDetached("swww", { "img", m_path, "--transition-type", "fade", "--transition-duration", "0.4" });
    } else if (!QStandardPaths::findExecutable("swaybg").isEmpty()) {
        QProcess::execute("pkill", { "-x", "swaybg" });
        QProcess::startDetached("swaybg", { "-i", m_path, "-m", "fill" });
    } else {
        QProcess::execute("hyprctl", { "hyprpaper", "preload", m_path });
        QProcess::execute("hyprctl", { "hyprpaper", "wallpaper", "," + m_path });
    }
    setStatus("Set as desktop wallpaper");
}
