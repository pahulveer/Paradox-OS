#pragma once

#include <QAbstractListModel>
#include <QDateTime>
#include <QFileSystemWatcher>
#include <QObject>
#include <QStringList>
#include <QVariantList>
#include <QVariantMap>
#include <vector>

struct FileEntry {
    QString name;
    QString path;
    QString ext;
    QString iconType;
    QString sizeText;
    QString modified;
    qint64 sizeBytes = 0;
    bool isDir = false;
    bool isHidden = false;
    bool isImage = false;
    bool isArchive = false;
};

class FileModel : public QAbstractListModel {
    Q_OBJECT
public:
    enum Roles {
        NameRole = Qt::UserRole + 1,
        PathRole,
        ExtRole,
        IconTypeRole,
        SizeTextRole,
        SizeBytesRole,
        ModifiedRole,
        IsDirRole,
        IsHiddenRole,
        IsImageRole,
        IsArchiveRole
    };

    explicit FileModel(QObject* parent = nullptr);

    int rowCount(const QModelIndex& parent = QModelIndex()) const override;
    QVariant data(const QModelIndex& index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    void setEntries(std::vector<FileEntry> entries);
    int indexOfPath(const QString& path) const;
    QString pathAt(int row) const;
    QString nameAt(int row) const;
    bool isDirAt(int row) const;

private:
    std::vector<FileEntry> m_entries;
};

class FileEngine : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString currentPath READ currentPath NOTIFY currentPathChanged)
    Q_PROPERTY(QString filterText READ filterText WRITE setFilterText NOTIFY filterTextChanged)
    Q_PROPERTY(bool showHidden READ showHidden NOTIFY showHiddenChanged)
    Q_PROPERTY(bool authBusy READ authBusy NOTIFY authBusyChanged)
    Q_PROPERTY(bool archiveBusy READ archiveBusy NOTIFY archiveBusyChanged)
    Q_PROPERTY(bool isLight READ isLight NOTIFY themeChanged)
    Q_PROPERTY(bool canGoBack READ canGoBack NOTIFY historyChanged)
    Q_PROPERTY(bool canGoForward READ canGoForward NOTIFY historyChanged)
    Q_PROPERTY(bool hasClipboard READ hasClipboard NOTIFY clipboardChanged)
    Q_PROPERTY(bool clipboardIsCut READ clipboardIsCut NOTIFY clipboardChanged)
    Q_PROPERTY(int itemCount READ itemCount NOTIFY entriesChanged)
    Q_PROPERTY(QString selectedPath READ selectedPath WRITE setSelectedPath NOTIFY selectedPathChanged)
    Q_PROPERTY(QString statusText READ statusText NOTIFY statusTextChanged)
    Q_PROPERTY(QVariantList breadcrumbs READ breadcrumbs NOTIFY currentPathChanged)
    Q_PROPERTY(QVariantList places READ places CONSTANT)
    Q_PROPERTY(QVariantList drives READ drives NOTIFY drivesChanged)
    Q_PROPERTY(bool inTrash READ inTrash NOTIFY trashChanged)
    Q_PROPERTY(int trashCount READ trashCount NOTIFY trashChanged)
    Q_PROPERTY(QVariantList trashItems READ trashItems NOTIFY trashChanged)

public:
    explicit FileEngine(QObject* parent = nullptr);

    FileModel* model() { return &m_model; }
    QString currentPath() const { return m_currentPath; }
    QString filterText() const { return m_filterText; }
    bool showHidden() const { return m_showHidden; }
    bool authBusy() const { return m_authBusy; }
    bool archiveBusy() const { return m_archiveBusy; }
    bool isLight() const { return m_isLight; }
    bool canGoBack() const { return !m_backStack.isEmpty(); }
    bool canGoForward() const { return !m_forwardStack.isEmpty(); }
    bool hasClipboard() const { return !m_clipPaths.isEmpty(); }
    bool clipboardIsCut() const { return m_clipCut; }
    int itemCount() const { return m_model.rowCount(); }
    QString selectedPath() const { return m_selectedPath; }
    QString statusText() const { return m_statusText; }
    QVariantList breadcrumbs() const;
    QVariantList places() const;
    QVariantList drives() const;
    bool inTrash() const { return m_inTrash; }
    int trashCount() const { return m_trashItems.size(); }
    QVariantList trashItems() const { return m_trashItems; }

    void setFilterText(const QString& text);
    void setSelectedPath(const QString& path);

    Q_INVOKABLE void requestUnlockHidden(const QString& password);
    Q_INVOKABLE void lockHidden();

    Q_INVOKABLE bool navigate(const QString& path, bool recordHistory = true);
    Q_INVOKABLE void navigateAndSelect(const QString& filePath);
    Q_INVOKABLE void goUp();
    Q_INVOKABLE void goBack();
    Q_INVOKABLE void goForward();
    Q_INVOKABLE void refresh();

    Q_INVOKABLE void openTrash();
    Q_INVOKABLE void closeTrash();
    Q_INVOKABLE void refreshTrash();
    Q_INVOKABLE bool restoreTrashItem(const QString& trashName);
    Q_INVOKABLE bool deleteTrashItem(const QString& trashName);
    Q_INVOKABLE void emptyTrash();

    Q_INVOKABLE bool isArchivePath(const QString& path) const;
    Q_INVOKABLE void extractArchive(const QString& archivePath, bool toSubfolder);
    Q_INVOKABLE void compressPath(const QString& targetPath, const QString& format);

    Q_INVOKABLE void openPath(const QString& path);
    Q_INVOKABLE void openInTerminal(const QString& dirPath = QString());
    Q_INVOKABLE void openInCode(const QString& path);
    Q_INVOKABLE void copyTextToClipboard(const QString& text);

    Q_INVOKABLE void copyFile(const QString& path, bool cut);
    Q_INVOKABLE void pasteHere();
    Q_INVOKABLE bool transferToDir(const QString& srcPath, const QString& destDir, bool moveItem);
    Q_INVOKABLE bool createFolder(const QString& name);
    Q_INVOKABLE bool createFile(const QString& name);
    Q_INVOKABLE bool renamePath(const QString& oldPath, const QString& newName);
    Q_INVOKABLE bool trashPath(const QString& path);
    Q_INVOKABLE QVariantMap inspectFile(const QString& path) const;

    Q_INVOKABLE int indexOfPath(const QString& path) const;
    Q_INVOKABLE QString pathAt(int index) const;
    Q_INVOKABLE QString nameAt(int index) const;
    Q_INVOKABLE bool isDirAt(int index) const;
    Q_INVOKABLE QString folderLabel(const QString& path) const;

signals:
    void currentPathChanged();
    void filterTextChanged();
    void showHiddenChanged();
    void authBusyChanged();
    void archiveBusyChanged();
    void unlockResult(bool success, const QString& message);
    void themeChanged();
    void historyChanged();
    void clipboardChanged();
    void entriesChanged();
    void selectedPathChanged();
    void statusTextChanged();
    void drivesChanged();
    void trashChanged();

private:
    void loadDirectory();
    void applyFilter();
    void syncTheme();
    void setStatus(const QString& msg);
    static QString formatSize(qint64 bytes);
    static bool isImageExt(const QString& ext);
    static bool isArchiveFileName(const QString& name);
    static QString classifyIcon(bool isDir, const QString& ext);
    static QString trashFilesDir();
    static QString trashInfoDir();

    FileModel m_model;
    std::vector<FileEntry> m_allEntries;
    QFileSystemWatcher m_dirWatcher;
    QFileSystemWatcher m_themeWatcher;

    QString m_currentPath;
    QString m_filterText;
    QString m_selectedPath;
    QString m_statusText;
    QStringList m_backStack;
    QStringList m_forwardStack;
    QStringList m_clipPaths;
    QVariantList m_trashItems;
    bool m_clipCut = false;
    bool m_showHidden = false;
    bool m_authBusy = false;
    bool m_archiveBusy = false;
    bool m_inTrash = false;
    bool m_isLight = false;
};
