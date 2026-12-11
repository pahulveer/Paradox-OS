#include "FileEngine.h"

#include <QClipboard>
#include <QCollator>
#include <QDesktopServices>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QImageReader>
#include <QMimeData>
#include <QProcess>
#include <QSet>
#include <QStandardPaths>
#include <QStorageInfo>
#include <QUrl>
#include <algorithm>
#include <filesystem>

namespace fs = std::filesystem;

FileModel::FileModel(QObject* parent) : QAbstractListModel(parent) {}

int FileModel::rowCount(const QModelIndex& parent) const {
    return parent.isValid() ? 0 : static_cast<int>(m_entries.size());
}

QVariant FileModel::data(const QModelIndex& index, int role) const {
    if (!index.isValid() || index.row() < 0 || index.row() >= static_cast<int>(m_entries.size()))
        return {};
    const auto& e = m_entries[static_cast<size_t>(index.row())];
    switch (role) {
        case NameRole:      return e.name;
        case PathRole:      return e.path;
        case ExtRole:       return e.ext;
        case IconTypeRole:  return e.iconType;
        case SizeTextRole:  return e.sizeText;
        case SizeBytesRole: return e.sizeBytes;
        case ModifiedRole:  return e.modified;
        case IsDirRole:     return e.isDir;
        case IsHiddenRole:  return e.isHidden;
        case IsImageRole:   return e.isImage;
        case IsArchiveRole: return e.isArchive;
        default:            return {};
    }
}

QHash<int, QByteArray> FileModel::roleNames() const {
    return {
        { NameRole, "name" },
        { PathRole, "path" },
        { ExtRole, "ext" },
        { IconTypeRole, "iconType" },
        { SizeTextRole, "sizeText" },
        { SizeBytesRole, "sizeBytes" },
        { ModifiedRole, "modified" },
        { IsDirRole, "isDir" },
        { IsHiddenRole, "isHidden" },
        { IsImageRole, "isImage" },
        { IsArchiveRole, "isArchive" },
    };
}

void FileModel::setEntries(std::vector<FileEntry> entries) {
    beginResetModel();
    m_entries = std::move(entries);
    endResetModel();
}

int FileModel::indexOfPath(const QString& path) const {
    for (size_t i = 0; i < m_entries.size(); ++i) {
        if (m_entries[i].path == path) return static_cast<int>(i);
    }
    return -1;
}

QString FileModel::pathAt(int row) const {
    return (row >= 0 && row < static_cast<int>(m_entries.size())) ? m_entries[static_cast<size_t>(row)].path : QString();
}

QString FileModel::nameAt(int row) const {
    return (row >= 0 && row < static_cast<int>(m_entries.size())) ? m_entries[static_cast<size_t>(row)].name : QString();
}

bool FileModel::isDirAt(int row) const {
    return (row >= 0 && row < static_cast<int>(m_entries.size())) ? m_entries[static_cast<size_t>(row)].isDir : false;
}

QString FileEngine::trashFilesDir() {
    return QDir::homePath() + "/.local/share/Trash/files";
}

QString FileEngine::trashInfoDir() {
    return QDir::homePath() + "/.local/share/Trash/info";
}

FileEngine::FileEngine(QObject* parent) : QObject(parent) {
    QDir().mkpath(trashFilesDir());
    QDir().mkpath(trashInfoDir());

    connect(&m_dirWatcher, &QFileSystemWatcher::directoryChanged, this, [this]() {
        loadDirectory();
    });

    const QString stateDir = QDir::homePath() + "/.config/paradox";
    QDir().mkpath(stateDir);
    m_themeWatcher.addPath(stateDir);
    const QString modeFile = stateDir + "/theme-mode";
    if (QFile::exists(modeFile)) m_themeWatcher.addPath(modeFile);

    auto recheckTheme = [this, modeFile]() {
        if (QFile::exists(modeFile) && !m_themeWatcher.files().contains(modeFile))
            m_themeWatcher.addPath(modeFile);
        syncTheme();
    };
    connect(&m_themeWatcher, &QFileSystemWatcher::fileChanged, this, recheckTheme);
    connect(&m_themeWatcher, &QFileSystemWatcher::directoryChanged, this, recheckTheme);

    syncTheme();
    refreshTrash();
}

void FileEngine::syncTheme() {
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

QString FileEngine::formatSize(qint64 bytes) {
    if (bytes < 1024) return QString::number(bytes) + " B";
    double val = static_cast<double>(bytes);
    const char* units[] = { "B", "KB", "MB", "GB", "TB" };
    int u = 0;
    while (val >= 1024.0 && u < 4) {
        val /= 1024.0;
        ++u;
    }
    return QString::number(val, 'f', val < 10.0 ? 1 : 0) + " " + units[u];
}

bool FileEngine::isImageExt(const QString& ext) {
    static const QSet<QString> imgs = { "png", "jpg", "jpeg", "webp", "bmp", "gif", "svg" };
    return imgs.contains(ext.toLower());
}

bool FileEngine::isArchiveFileName(const QString& name) {
    const QString n = name.toLower();
    static const QStringList exts = {
        ".zip", ".tar", ".tar.gz", ".tgz", ".tar.xz", ".txz",
        ".tar.zst", ".tzst", ".tar.bz2", ".tbz2", ".7z", ".rar"
    };
    for (const QString& e : exts) {
        if (n.endsWith(e)) return true;
    }
    return false;
}

QString FileEngine::classifyIcon(bool isDir, const QString& ext) {
    if (isDir) return "folder";
    const QString e = ext.toLower();
    if (isImageExt(e)) return "image";
    static const QSet<QString> vids = { "mp4", "mkv", "webm", "mov", "avi" };
    static const QSet<QString> auds = { "mp3", "flac", "wav", "ogg", "m4a", "opus" };
    static const QSet<QString> code = { "cpp", "cc", "c", "h", "hpp", "qml", "js", "ts", "tsx", "jsx", "py", "lua", "rs", "go", "html", "css", "java" };
    static const QSet<QString> shs  = { "sh", "bash", "zsh", "fish" };
    static const QSet<QString> cfgs = { "json", "toml", "yaml", "yml", "ini", "conf", "cfg", "xml", "desktop" };
    static const QSet<QString> arcs = { "zip", "tar", "gz", "tgz", "xz", "txz", "zst", "bz2", "7z", "rar", "rpm", "iso" };
    static const QSet<QString> docs = { "md", "txt", "log", "csv", "rst" };
    if (vids.contains(e)) return "video";
    if (auds.contains(e)) return "audio";
    if (code.contains(e)) return "code";
    if (shs.contains(e))  return "script";
    if (cfgs.contains(e)) return "config";
    if (arcs.contains(e)) return "archive";
    if (e == "pdf")       return "pdf";
    if (docs.contains(e)) return "text";
    return "file";
}

void FileEngine::setStatus(const QString& msg) {
    m_statusText = msg;
    emit statusTextChanged();
}

void FileEngine::setFilterText(const QString& text) {
    if (m_filterText == text) return;
    m_filterText = text;
    emit filterTextChanged();
    applyFilter();
}

void FileEngine::setSelectedPath(const QString& path) {
    if (m_selectedPath == path) return;
    m_selectedPath = path;
    emit selectedPathChanged();
}

void FileEngine::requestUnlockHidden(const QString& password) {
    if (m_authBusy) return;
    if (password.isEmpty()) {
        emit unlockResult(false, "Enter your account password");
        return;
    }
    m_authBusy = true;
    emit authBusyChanged();

    auto* proc = new QProcess(this);
    connect(proc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
            this, [this, proc](int exitCode, QProcess::ExitStatus status) {
        m_authBusy = false;
        emit authBusyChanged();
        const bool ok = (status == QProcess::NormalExit && exitCode == 0);
        QProcess::startDetached("/usr/bin/sudo", { "-k" });
        proc->deleteLater();
        if (ok) {
            m_showHidden = true;
            emit showHiddenChanged();
            loadDirectory();
            setStatus("Hidden files unlocked");
            emit unlockResult(true, "");
        } else {
            emit unlockResult(false, "Incorrect password");
        }
    });

    proc->start("/usr/bin/sudo", { "-k", "-S", "-p", "", "-v" });
    if (!proc->waitForStarted(2000)) {
        m_authBusy = false;
        emit authBusyChanged();
        proc->deleteLater();
        emit unlockResult(false, "Authentication unavailable");
        return;
    }
    proc->write((password + "\n").toUtf8());
    proc->closeWriteChannel();
}

void FileEngine::lockHidden() {
    if (!m_showHidden) return;
    m_showHidden = false;
    emit showHiddenChanged();
    loadDirectory();
    setStatus("Hidden files locked");
}

bool FileEngine::navigate(const QString& path, bool recordHistory) {
    if (m_inTrash) {
        m_inTrash = false;
        emit trashChanged();
    }
    QString clean = path.trimmed();
    if (clean == "~") clean = QDir::homePath();
    else if (clean.startsWith("~/")) clean = QDir::homePath() + clean.mid(1);

    QFileInfo fi(clean);
    if (!fi.exists() || !fi.isDir()) {
        setStatus("Path not found: " + clean);
        return false;
    }
    const QString resolved = fi.canonicalFilePath().isEmpty() ? fi.absoluteFilePath() : fi.canonicalFilePath();
    if (resolved == m_currentPath) {
        loadDirectory();
        return true;
    }
    if (recordHistory && !m_currentPath.isEmpty()) {
        m_backStack.push_back(m_currentPath);
        m_forwardStack.clear();
        emit historyChanged();
    }
    m_currentPath = resolved;
    m_filterText.clear();
    m_selectedPath.clear();
    emit filterTextChanged();
    emit selectedPathChanged();
    emit currentPathChanged();
    emit drivesChanged();

    if (!m_dirWatcher.directories().isEmpty())
        m_dirWatcher.removePaths(m_dirWatcher.directories());
    m_dirWatcher.addPath(m_currentPath);

    loadDirectory();
    return true;
}

void FileEngine::navigateAndSelect(const QString& filePath) {
    QFileInfo fi(filePath);
    if (!fi.exists()) {
        navigate(QDir::homePath(), false);
        return;
    }
    if (fi.isDir()) {
        navigate(fi.absoluteFilePath(), false);
        return;
    }
    navigate(fi.absolutePath(), false);
    setSelectedPath(fi.canonicalFilePath().isEmpty() ? fi.absoluteFilePath() : fi.canonicalFilePath());
}

void FileEngine::goUp() {
    if (m_inTrash) { closeTrash(); return; }
    QDir d(m_currentPath);
    if (d.cdUp()) navigate(d.absolutePath());
}

void FileEngine::goBack() {
    if (m_inTrash) { closeTrash(); return; }
    if (m_backStack.isEmpty()) return;
    m_forwardStack.push_back(m_currentPath);
    QString prev = m_backStack.takeLast();
    emit historyChanged();
    navigate(prev, false);
}

void FileEngine::goForward() {
    if (m_forwardStack.isEmpty()) return;
    m_backStack.push_back(m_currentPath);
    QString next = m_forwardStack.takeLast();
    emit historyChanged();
    navigate(next, false);
}

void FileEngine::refresh() {
    loadDirectory();
    refreshTrash();
    emit drivesChanged();
}

void FileEngine::openTrash() {
    m_inTrash = true;
    refreshTrash();
    emit trashChanged();
}

void FileEngine::closeTrash() {
    if (!m_inTrash) return;
    m_inTrash = false;
    emit trashChanged();
    loadDirectory();
}

void FileEngine::refreshTrash() {
    QDir filesDir(trashFilesDir());
    const QFileInfoList list = filesDir.entryInfoList(QDir::AllEntries | QDir::NoDotAndDotDot | QDir::Hidden | QDir::System, QDir::Time);
    QVariantList out;
    for (const QFileInfo& fi : list) {
        const QString trashName = fi.fileName();
        QString origPath = QDir::homePath() + "/" + trashName;
        QString delDate = fi.lastModified().toString("dd MMM  HH:mm");

        QFile infoFile(trashInfoDir() + "/" + trashName + ".trashinfo");
        if (infoFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
            while (!infoFile.atEnd()) {
                const QString line = QString::fromUtf8(infoFile.readLine()).trimmed();
                if (line.startsWith("Path=")) {
                    QString decoded = QUrl::fromPercentEncoding(line.mid(5).toUtf8());
                    if (!decoded.startsWith('/'))
                        decoded = QDir::homePath() + "/.local/share/Trash/" + decoded;
                    origPath = decoded;
                } else if (line.startsWith("DeletionDate=")) {
                    QDateTime dt = QDateTime::fromString(line.mid(13), Qt::ISODate);
                    if (dt.isValid()) delDate = dt.toString("dd MMM  HH:mm");
                }
            }
        }

        out.append(QVariantMap{
            { "trashName", trashName },
            { "name", QFileInfo(origPath).fileName() },
            { "origPath", origPath },
            { "deletedAt", delDate },
            { "isDir", fi.isDir() },
            { "iconType", classifyIcon(fi.isDir(), fi.suffix()) },
            { "sizeText", fi.isDir() ? "FOLDER" : formatSize(fi.size()) }
        });
    }
    m_trashItems = out;
    emit trashChanged();
}

bool FileEngine::restoreTrashItem(const QString& trashName) {
    const QString src = trashFilesDir() + "/" + trashName;
    const QString infoPath = trashInfoDir() + "/" + trashName + ".trashinfo";
    if (!QFileInfo::exists(src)) return false;

    QString dest = QDir::homePath() + "/" + trashName;
    QFile infoFile(infoPath);
    if (infoFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        while (!infoFile.atEnd()) {
            const QString line = QString::fromUtf8(infoFile.readLine()).trimmed();
            if (line.startsWith("Path=")) {
                dest = QUrl::fromPercentEncoding(line.mid(5).toUtf8());
                break;
            }
        }
        infoFile.close();
    }

    QFileInfo destFi(dest);
    QDir().mkpath(destFi.absolutePath());

    fs::path target(dest.toStdString());
    int n = 1;
    while (fs::exists(target)) {
        target = target.parent_path() / (target.stem().string() + " (restored " + std::to_string(n++) + ")" + target.extension().string());
    }

    std::error_code ec;
    fs::rename(fs::path(src.toStdString()), target, ec);
    if (ec) {
        ec.clear();
        fs::copy(fs::path(src.toStdString()), target, fs::copy_options::recursive, ec);
        if (!ec) fs::remove_all(fs::path(src.toStdString()), ec);
    }
    if (!ec) {
        QFile::remove(infoPath);
        refreshTrash();
        loadDirectory();
        setStatus("Restored: " + QString::fromStdString(target.filename().string()));
        return true;
    }
    setStatus("Failed to restore item");
    return false;
}

bool FileEngine::deleteTrashItem(const QString& trashName) {
    const QString src = trashFilesDir() + "/" + trashName;
    const QString infoPath = trashInfoDir() + "/" + trashName + ".trashinfo";
    std::error_code ec;
    fs::remove_all(fs::path(src.toStdString()), ec);
    QFile::remove(infoPath);
    refreshTrash();
    setStatus(ec ? "Delete failed" : ("Deleted permanently: " + trashName));
    return !ec;
}

void FileEngine::emptyTrash() {
    std::error_code ec;
    for (const auto& dir : { trashFilesDir(), trashInfoDir() }) {
        fs::path p(dir.toStdString());
        if (!fs::exists(p)) continue;
        for (const auto& entry : fs::directory_iterator(p, ec)) {
            fs::remove_all(entry.path(), ec);
        }
    }
    refreshTrash();
    setStatus("Trash emptied");
}

bool FileEngine::isArchivePath(const QString& path) const {
    return isArchiveFileName(QFileInfo(path).fileName());
}

void FileEngine::extractArchive(const QString& archivePath, bool toSubfolder) {
    if (m_archiveBusy || archivePath.isEmpty()) return;
    QFileInfo fi(archivePath);
    if (!fi.exists() || fi.isDir()) return;

    QString destDir = fi.absolutePath();
    if (toSubfolder) {
        QString base = fi.fileName();
        for (const QString& suf : { ".tar.gz", ".tar.xz", ".tar.zst", ".tar.bz2", ".tgz", ".txz", ".zip", ".7z", ".rar", ".tar" }) {
            if (base.toLower().endsWith(suf)) {
                base.chop(suf.size());
                break;
            }
        }
        destDir = fi.absolutePath() + "/" + (base.isEmpty() ? "extracted" : base);
        QDir().mkpath(destDir);
    }

    const QString lower = fi.fileName().toLower();
    QString prog;
    QStringList args;
    if (lower.endsWith(".zip")) {
        prog = "unzip";
        args = { "-o", archivePath, "-d", destDir };
    } else if (lower.endsWith(".7z") || lower.endsWith(".rar")) {
        prog = QStandardPaths::findExecutable("7z").isEmpty() ? "7za" : "7z";
        args = { "x", "-y", "-o" + destDir, archivePath };
    } else {
        prog = "tar";
        args = { "-xf", archivePath, "-C", destDir };
    }

    m_archiveBusy = true;
    emit archiveBusyChanged();
    setStatus("Extracting " + fi.fileName() + "...");

    auto* proc = new QProcess(this);
    connect(proc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
            this, [this, proc, fname = fi.fileName(), destDir, toSubfolder](int code, QProcess::ExitStatus st) {
        m_archiveBusy = false;
        emit archiveBusyChanged();
        const bool ok = (st == QProcess::NormalExit && code == 0);
        proc->deleteLater();
        loadDirectory();
        if (ok && toSubfolder) setSelectedPath(destDir);
        setStatus(ok ? ("Extracted: " + fname) : ("Extraction failed: " + fname));
    });
    proc->start(prog, args);
}

void FileEngine::compressPath(const QString& targetPath, const QString& format) {
    if (m_archiveBusy || targetPath.isEmpty()) return;
    QFileInfo fi(targetPath);
    if (!fi.exists()) return;

    const QString parentDir = fi.absolutePath();
    const QString itemName = fi.fileName();
    const QString ext = (format == "tar.gz") ? ".tar.gz" : ".zip";

    QString outPath = parentDir + "/" + itemName + ext;
    int n = 1;
    while (QFileInfo::exists(outPath)) {
        outPath = parentDir + "/" + itemName + " (" + QString::number(n++) + ")" + ext;
    }

    QString prog;
    QStringList args;
    if (format == "tar.gz") {
        prog = "tar";
        args = { "-czf", outPath, "-C", parentDir, itemName };
    } else {
        prog = "zip";
        args = { "-r", outPath, itemName };
    }

    m_archiveBusy = true;
    emit archiveBusyChanged();
    setStatus("Compressing " + itemName + "...");

    auto* proc = new QProcess(this);
    proc->setWorkingDirectory(parentDir);
    connect(proc, QOverload<int, QProcess::ExitStatus>::of(&QProcess::finished),
            this, [this, proc, outPath](int code, QProcess::ExitStatus st) {
        m_archiveBusy = false;
        emit archiveBusyChanged();
        const bool ok = (st == QProcess::NormalExit && code == 0);
        proc->deleteLater();
        loadDirectory();
        if (ok) setSelectedPath(outPath);
        setStatus(ok ? ("Created: " + QFileInfo(outPath).fileName()) : "Compression failed");
    });
    proc->start(prog, args);
}

void FileEngine::loadDirectory() {
    QDir dir(m_currentPath);
    QDir::Filters filters = QDir::AllEntries | QDir::NoDotAndDotDot | QDir::System;
    if (m_showHidden) filters |= QDir::Hidden;

    const QFileInfoList list = dir.entryInfoList(filters, QDir::NoSort);
    std::vector<FileEntry> out;
    out.reserve(static_cast<size_t>(list.size()));

    for (const QFileInfo& fi : list) {
        FileEntry e;
        e.name = fi.fileName();
        e.path = fi.absoluteFilePath();
        e.isDir = fi.isDir();
        e.isHidden = fi.isHidden() || e.name.startsWith('.');
        e.sizeBytes = e.isDir ? 0 : fi.size();
        e.sizeText = e.isDir ? "—" : formatSize(e.sizeBytes);
        e.modified = fi.lastModified().toString("dd MMM  HH:mm");
        const QString suf = fi.suffix();
        e.ext = e.isDir ? "FOLDER" : (suf.isEmpty() ? "FILE" : suf.toUpper());
        e.iconType = classifyIcon(e.isDir, suf);
        e.isImage = !e.isDir && isImageExt(suf);
        e.isArchive = !e.isDir && isArchiveFileName(e.name);
        out.push_back(std::move(e));
    }

    QCollator collator;
    collator.setNumericMode(true);
    collator.setCaseSensitivity(Qt::CaseInsensitive);
    std::sort(out.begin(), out.end(), [&collator](const FileEntry& a, const FileEntry& b) {
        if (a.isDir != b.isDir) return a.isDir > b.isDir;
        return collator.compare(a.name, b.name) < 0;
    });

    m_allEntries = std::move(out);
    applyFilter();
}

void FileEngine::applyFilter() {
    if (m_filterText.trimmed().isEmpty()) {
        m_model.setEntries(m_allEntries);
    } else {
        const QString needle = m_filterText.trimmed().toLower();
        std::vector<FileEntry> filtered;
        for (const auto& e : m_allEntries) {
            if (e.name.toLower().contains(needle) || e.ext.toLower().contains(needle))
                filtered.push_back(e);
        }
        m_model.setEntries(std::move(filtered));
    }
    emit entriesChanged();
}

QVariantList FileEngine::breadcrumbs() const {
    QVariantList out;
    const QString home = QDir::homePath();
    QString rel = m_currentPath;
    QString acc;

    if (m_currentPath == home || m_currentPath.startsWith(home + "/")) {
        out.append(QVariantMap{ { "label", "Home" }, { "path", home } });
        acc = home;
        rel = m_currentPath.mid(home.size());
    } else {
        out.append(QVariantMap{ { "label", "/" }, { "path", "/" } });
        acc = "";
    }

    const QStringList parts = rel.split('/', Qt::SkipEmptyParts);
    for (const QString& part : parts) {
        acc += "/" + part;
        out.append(QVariantMap{ { "label", part }, { "path", acc } });
    }
    return out;
}

QVariantList FileEngine::places() const {
    QVariantList out;
    const QString home = QDir::homePath();
    struct PlaceDef { QString label; QString path; QString icon; };
    const std::vector<PlaceDef> defaults = {
        { "Home", home, "home" },
        { "Paradox-OS", home + "/Paradox-OS", "code" },
        { "Projects", home + "/Projects", "folder" },
        { "Desktop", QStandardPaths::writableLocation(QStandardPaths::DesktopLocation), "folder" },
        { "Downloads", QStandardPaths::writableLocation(QStandardPaths::DownloadLocation), "archive" },
        { "Documents", QStandardPaths::writableLocation(QStandardPaths::DocumentsLocation), "text" },
        { "Pictures", QStandardPaths::writableLocation(QStandardPaths::PicturesLocation), "image" },
    };
    for (const auto& p : defaults) {
        if (!p.path.isEmpty() && QDir(p.path).exists())
            out.append(QVariantMap{ { "label", p.label }, { "path", p.path }, { "icon", p.icon } });
    }
    return out;
}

QVariantList FileEngine::drives() const {
    QVariantList out;
    static const QSet<QString> ignoredFs = {
        "tmpfs", "devtmpfs", "proc", "sysfs", "cgroup2", "overlay", "squashfs",
        "efivarfs", "autofs", "fuse.portal", "iso9660", "udf"
    };
    QSet<QString> seenDevices;
    for (const QStorageInfo& vol : QStorageInfo::mountedVolumes()) {
        if (!vol.isValid() || !vol.isReady() || vol.bytesTotal() <= 0) continue;
        const QString fsType = QString::fromUtf8(vol.fileSystemType());
        const QString dev = QString::fromUtf8(vol.device());
        const QString root = vol.rootPath();
        if (ignoredFs.contains(fsType)) continue;
        if (dev.startsWith("/dev/sr") || dev.startsWith("/dev/loop")) continue;
        if (root.startsWith("/boot") || root.startsWith("/sys") || root.startsWith("/proc") || root.startsWith("/run/user"))
            continue;
        if (seenDevices.contains(dev)) continue;
        seenDevices.insert(dev);

        const double totalGb = static_cast<double>(vol.bytesTotal()) / (1024.0 * 1024.0 * 1024.0);
        const double usedGb = static_cast<double>(vol.bytesTotal() - vol.bytesAvailable()) / (1024.0 * 1024.0 * 1024.0);
        const double ratio = vol.bytesTotal() > 0 ? usedGb / totalGb : 0.0;
        QString label = vol.displayName();
        if (root == "/") label = "System";
        else if (label.isEmpty() || label == root) label = QFileInfo(root).fileName();
        out.append(QVariantMap{
            { "label", label },
            { "path", root },
            { "ratio", std::clamp(ratio, 0.0, 1.0) },
            { "detail", QString::number(usedGb, 'f', 0) + " / " + QString::number(totalGb, 'f', 0) + " GB" }
        });
    }
    return out;
}

void FileEngine::openPath(const QString& path) {
    QFileInfo fi(path);
    if (fi.isDir()) {
        navigate(path);
        return;
    }
    QDesktopServices::openUrl(QUrl::fromLocalFile(path));
}

void FileEngine::openInTerminal(const QString& dirPath) {
    QString target = dirPath.isEmpty() ? m_currentPath : dirPath;
    QFileInfo fi(target);
    if (!fi.isDir()) target = fi.absolutePath();
    QProcess::startDetached("foot", { "--working-directory", target });
}

void FileEngine::openInCode(const QString& path) {
    QProcess::startDetached("code", { path.isEmpty() ? m_currentPath : path });
}

void FileEngine::copyTextToClipboard(const QString& text) {
    if (auto* cb = QGuiApplication::clipboard()) cb->setText(text);
    setStatus("Path copied");
}

void FileEngine::copyFile(const QString& path, bool cut) {
    if (path.isEmpty()) return;
    m_clipPaths = { path };
    m_clipCut = cut;
    if (auto* cb = QGuiApplication::clipboard()) {
        auto* mime = new QMimeData();
        mime->setUrls({ QUrl::fromLocalFile(path) });
        mime->setText(path);
        cb->setMimeData(mime);
    }
    emit clipboardChanged();
    setStatus(QString(cut ? "Cut: " : "Copied: ") + QFileInfo(path).fileName());
}

bool FileEngine::transferToDir(const QString& srcPath, const QString& destDir, bool moveItem) {
    if (srcPath.isEmpty() || destDir.isEmpty()) return false;
    fs::path src(srcPath.toStdString());
    fs::path dstFolder(destDir.toStdString());
    if (!fs::exists(src) || !fs::is_directory(dstFolder)) {
        setStatus("Destination directory unavailable");
        return false;
    }
    if (fs::is_directory(src)) {
        const std::string s = fs::weakly_canonical(src).string();
        const std::string d = fs::weakly_canonical(dstFolder).string();
        if (d == s || d.rfind(s + "/", 0) == 0) {
            setStatus("Cannot transfer folder into itself");
            return false;
        }
    }
    fs::path dest = dstFolder / src.filename();
    int n = 1;
    while (fs::exists(dest)) {
        dest = dstFolder / (src.stem().string() + " (" + std::to_string(n++) + ")" + src.extension().string());
    }
    std::error_code ec;
    if (moveItem) {
        fs::rename(src, dest, ec);
        if (ec) {
            ec.clear();
            fs::copy(src, dest, fs::copy_options::recursive, ec);
            if (!ec) fs::remove_all(src, ec);
        }
    } else {
        fs::copy(src, dest, fs::copy_options::recursive, ec);
    }
    if (!ec) {
        loadDirectory();
        setStatus(QString(moveItem ? "Moved: " : "Copied: ") + QFileInfo(srcPath).fileName());
        return true;
    }
    setStatus(moveItem ? "Move failed" : "Copy failed");
    return false;
}

void FileEngine::pasteHere() {
    if (m_clipPaths.isEmpty()) return;
    int count = 0;
    for (const QString& srcQ : m_clipPaths) {
        fs::path src(srcQ.toStdString());
        if (!fs::exists(src)) continue;
        fs::path destDir(m_currentPath.toStdString());
        if (fs::is_directory(src)) {
            const std::string s = fs::weakly_canonical(src).string();
            const std::string d = fs::weakly_canonical(destDir).string();
            if (d == s || d.rfind(s + "/", 0) == 0) {
                setStatus("Cannot paste folder inside itself");
                continue;
            }
        }
        fs::path dest = destDir / src.filename();
        int n = 1;
        while (fs::exists(dest)) {
            dest = destDir / (src.stem().string() + " (" + std::to_string(n++) + ")" + src.extension().string());
        }
        std::error_code ec;
        if (m_clipCut) {
            fs::rename(src, dest, ec);
            if (ec) {
                ec.clear();
                fs::copy(src, dest, fs::copy_options::recursive, ec);
                if (!ec) fs::remove_all(src, ec);
            }
        } else {
            fs::copy(src, dest, fs::copy_options::recursive, ec);
        }
        if (!ec) ++count;
    }
    if (m_clipCut && count > 0) {
        m_clipPaths.clear();
        m_clipCut = false;
        emit clipboardChanged();
    }
    loadDirectory();
    setStatus(count > 0 ? "Paste complete" : "Paste failed");
}

bool FileEngine::createFolder(const QString& name) {
    const QString clean = name.trimmed();
    if (clean.isEmpty() || clean.contains('/')) return false;
    const bool ok = QDir(m_currentPath).mkdir(clean);
    if (ok) {
        loadDirectory();
        setSelectedPath(m_currentPath + "/" + clean);
        setStatus("Created folder: " + clean);
    }
    return ok;
}

bool FileEngine::createFile(const QString& name) {
    const QString clean = name.trimmed();
    if (clean.isEmpty() || clean.contains('/')) return false;
    const QString full = m_currentPath + "/" + clean;
    if (QFile::exists(full)) return false;
    QFile f(full);
    if (!f.open(QIODevice::WriteOnly)) return false;
    f.close();
    loadDirectory();
    setSelectedPath(full);
    setStatus("Created file: " + clean);
    return true;
}

bool FileEngine::renamePath(const QString& oldPath, const QString& newName) {
    const QString clean = newName.trimmed();
    if (clean.isEmpty() || clean.contains('/')) return false;
    QFileInfo fi(oldPath);
    const QString target = fi.absolutePath() + "/" + clean;
    if (QFile::exists(target)) {
        setStatus("Name already exists");
        return false;
    }
    std::error_code ec;
    fs::rename(fs::path(oldPath.toStdString()), fs::path(target.toStdString()), ec);
    if (!ec) {
        loadDirectory();
        setSelectedPath(target);
        setStatus("Renamed to " + clean);
        return true;
    }
    setStatus("Rename failed");
    return false;
}

bool FileEngine::trashPath(const QString& path) {
    if (path.isEmpty()) return false;
    const QString name = QFileInfo(path).fileName();
    if (QFile::moveToTrash(path)) {
        if (m_selectedPath == path) setSelectedPath("");
        loadDirectory();
        refreshTrash();
        setStatus("Moved to Trash: " + name);
        return true;
    }
    setStatus("Could not move to Trash");
    return false;
}

QVariantMap FileEngine::inspectFile(const QString& path) const {
    QVariantMap m;
    if (path.isEmpty()) return m;
    QFileInfo fi(path);
    if (!fi.exists()) return m;

    m["name"] = fi.fileName();
    m["path"] = fi.absoluteFilePath();
    m["isDir"] = fi.isDir();
    const QString suf = fi.suffix();
    m["ext"] = fi.isDir() ? "FOLDER" : (suf.isEmpty() ? "FILE" : suf.toUpper());
    m["iconType"] = classifyIcon(fi.isDir(), suf);
    m["isArchive"] = !fi.isDir() && isArchiveFileName(fi.fileName());
    m["modified"] = fi.lastModified().toString("dd MMM yyyy  HH:mm");

    auto p = fi.permissions();
    QString perms;
    perms += (p & QFile::ReadOwner) ? "r" : "-";
    perms += (p & QFile::WriteOwner) ? "w" : "-";
    perms += (p & QFile::ExeOwner) ? "x" : "-";
    perms += (p & QFile::ReadGroup) ? "r" : "-";
    perms += (p & QFile::WriteGroup) ? "w" : "-";
    perms += (p & QFile::ExeGroup) ? "x" : "-";
    perms += (p & QFile::ReadOther) ? "r" : "-";
    perms += (p & QFile::WriteOther) ? "w" : "-";
    perms += (p & QFile::ExeOther) ? "x" : "-";
    m["perms"] = perms;

    if (fi.isDir()) {
        const int count = QDir(path).entryList(QDir::AllEntries | QDir::NoDotAndDotDot).size();
        m["sizeText"] = QString::number(count) + " items";
        m["isImage"] = false;
        m["isText"] = false;
        return m;
    }

    m["sizeText"] = formatSize(fi.size());
    const bool img = isImageExt(suf);
    m["isImage"] = img;
    if (img) {
        QImageReader reader(path);
        const QSize sz = reader.size();
        if (sz.isValid())
            m["imageDims"] = QString::number(sz.width()) + " × " + QString::number(sz.height());
        m["isText"] = false;
        return m;
    }

    QFile f(path);
    if (fi.size() > 0 && fi.size() < 2 * 1024 * 1024 && f.open(QIODevice::ReadOnly)) {
        const QByteArray sample = f.read(4096);
        if (!sample.contains('\0')) {
            m["isText"] = true;
            m["textPreview"] = QString::fromUtf8(sample);
            return m;
        }
    }
    m["isText"] = false;
    return m;
}

int FileEngine::indexOfPath(const QString& path) const { return m_model.indexOfPath(path); }
QString FileEngine::pathAt(int index) const { return m_model.pathAt(index); }
QString FileEngine::nameAt(int index) const { return m_model.nameAt(index); }
bool FileEngine::isDirAt(int index) const { return m_model.isDirAt(index); }

QString FileEngine::folderLabel(const QString& path) const {
    if (path == QDir::homePath()) return "Home";
    if (path == "/") return "/";
    return QFileInfo(path).fileName();
}
