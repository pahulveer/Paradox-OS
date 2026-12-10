#pragma once

#include <QFileSystemWatcher>
#include <QObject>
#include <QVariantList>

class ScribeEngine : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool isLight READ isLight NOTIFY themeChanged)
    Q_PROPERTY(QVariantList tabs READ tabs NOTIFY tabsChanged)
    Q_PROPERTY(int activeIndex READ activeIndex WRITE setActiveIndex NOTIFY activeChanged)
    Q_PROPERTY(QString currentTitle READ currentTitle NOTIFY activeChanged)
    Q_PROPERTY(QString currentPath READ currentPath NOTIFY activeChanged)
    Q_PROPERTY(QString currentContent READ currentContent NOTIFY activeChanged)
    Q_PROPERTY(bool currentDirty READ currentDirty NOTIFY activeChanged)
    Q_PROPERTY(QString statusText READ statusText NOTIFY statusChanged)

public:
    explicit ScribeEngine(QObject* parent = nullptr);

    bool isLight() const { return m_isLight; }
    QVariantList tabs() const { return m_tabs; }
    int activeIndex() const { return m_activeIdx; }
    QString currentTitle() const;
    QString currentPath() const;
    QString currentContent() const;
    bool currentDirty() const;
    QString statusText() const { return m_status; }

    void setActiveIndex(int idx);

    Q_INVOKABLE void newTab();
    Q_INVOKABLE void openFile(const QString& path);
    Q_INVOKABLE void openFileDialog();
    Q_INVOKABLE void updateContent(const QString& text);
    Q_INVOKABLE bool saveCurrent();
    Q_INVOKABLE bool saveCurrentAs();
    Q_INVOKABLE void closeTab(int idx);

signals:
    void themeChanged();
    void tabsChanged();
    void activeChanged();
    void statusChanged();

private:
    void syncTheme();
    void saveSession();
    void loadSession();
    void setStatus(const QString& msg);

    QFileSystemWatcher m_themeWatcher;
    QVariantList m_tabs;
    int m_activeIdx = 0;
    QString m_status;
    bool m_isLight = false;
};
