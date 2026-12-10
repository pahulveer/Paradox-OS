#include "ScribeEngine.h"

#include <QDir>
#include <QFile>
#include <QFileDialog>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QVariantMap>

ScribeEngine::ScribeEngine(QObject* parent) : QObject(parent) {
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
    loadSession();
    if (m_tabs.isEmpty()) newTab();
}

void ScribeEngine::syncTheme() {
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

void ScribeEngine::setStatus(const QString& msg) {
    m_status = msg;
    emit statusChanged();
}

QString ScribeEngine::currentTitle() const {
    if (m_activeIdx < 0 || m_activeIdx >= m_tabs.size()) return "Untitled";
    return m_tabs[m_activeIdx].toMap().value("title").toString();
}

QString ScribeEngine::currentPath() const {
    if (m_activeIdx < 0 || m_activeIdx >= m_tabs.size()) return "";
    return m_tabs[m_activeIdx].toMap().value("path").toString();
}

QString ScribeEngine::currentContent() const {
    if (m_activeIdx < 0 || m_activeIdx >= m_tabs.size()) return "";
    return m_tabs[m_activeIdx].toMap().value("content").toString();
}

bool ScribeEngine::currentDirty() const {
    if (m_activeIdx < 0 || m_activeIdx >= m_tabs.size()) return false;
    return m_tabs[m_activeIdx].toMap().value("dirty").toBool();
}

void ScribeEngine::setActiveIndex(int idx) {
    if (idx < 0 || idx >= m_tabs.size() || idx == m_activeIdx) return;
    m_activeIdx = idx;
    emit activeChanged();
    saveSession();
}

void ScribeEngine::newTab() {
    m_tabs.append(QVariantMap{
        { "title", "Scratchpad" },
        { "path", "" },
        { "content", "" },
        { "dirty", false }
    });
    m_activeIdx = m_tabs.size() - 1;
    emit tabsChanged();
    emit activeChanged();
    saveSession();
}

void ScribeEngine::openFile(const QString& path) {
    QFileInfo fi(path);
    if (!fi.exists() || !fi.isFile()) return;
    const QString abs = fi.canonicalFilePath().isEmpty() ? fi.absoluteFilePath() : fi.canonicalFilePath();

    for (int i = 0; i < m_tabs.size(); ++i) {
        if (m_tabs[i].toMap().value("path").toString() == abs) {
            setActiveIndex(i);
            return;
        }
    }

    QFile f(abs);
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) {
        setStatus("Cannot read " + fi.fileName());
        return;
    }
    const QString text = QString::fromUtf8(f.readAll());

    if (m_tabs.size() == 1 && m_tabs[0].toMap().value("path").toString().isEmpty() &&
        m_tabs[0].toMap().value("content").toString().isEmpty()) {
        m_tabs.clear();
    }

    m_tabs.append(QVariantMap{
        { "title", fi.fileName() },
        { "path", abs },
        { "content", text },
        { "dirty", false }
    });
    m_activeIdx = m_tabs.size() - 1;
    emit tabsChanged();
    emit activeChanged();
    saveSession();
    setStatus("Opened " + fi.fileName());
}

void ScribeEngine::openFileDialog() {
    const QString fp = QFileDialog::getOpenFileName(nullptr, "Open File in Scribe", QDir::homePath());
    if (!fp.isEmpty()) openFile(fp);
}

void ScribeEngine::updateContent(const QString& text) {
    if (m_activeIdx < 0 || m_activeIdx >= m_tabs.size()) return;
    QVariantMap m = m_tabs[m_activeIdx].toMap();
    if (m.value("content").toString() == text) return;
    m["content"] = text;
    m["dirty"] = true;
    m_tabs[m_activeIdx] = m;
    emit tabsChanged();
    saveSession();
}

bool ScribeEngine::saveCurrent() {
    if (m_activeIdx < 0 || m_activeIdx >= m_tabs.size()) return false;
    QVariantMap m = m_tabs[m_activeIdx].toMap();
    const QString path = m.value("path").toString();
    if (path.isEmpty()) return saveCurrentAs();

    QFile f(path);
    if (!f.open(QIODevice::WriteOnly | QIODevice::Text)) {
        setStatus("Save failed: permission denied");
        return false;
    }
    f.write(m.value("content").toString().toUtf8());
    f.close();
    m["dirty"] = false;
    m_tabs[m_activeIdx] = m;
    emit tabsChanged();
    emit activeChanged();
    saveSession();
    setStatus("Saved " + QFileInfo(path).fileName());
    return true;
}

bool ScribeEngine::saveCurrentAs() {
    if (m_activeIdx < 0 || m_activeIdx >= m_tabs.size()) return false;
    const QString fp = QFileDialog::getSaveFileName(nullptr, "Save File As", QDir::homePath() + "/note.md");
    if (fp.isEmpty()) return false;
    QVariantMap m = m_tabs[m_activeIdx].toMap();
    m["path"] = fp;
    m["title"] = QFileInfo(fp).fileName();
    m_tabs[m_activeIdx] = m;
    return saveCurrent();
}

void ScribeEngine::closeTab(int idx) {
    if (idx < 0 || idx >= m_tabs.size()) return;
    m_tabs.removeAt(idx);
    if (m_tabs.isEmpty()) {
        newTab();
        return;
    }
    if (m_activeIdx >= m_tabs.size()) m_activeIdx = m_tabs.size() - 1;
    emit tabsChanged();
    emit activeChanged();
    saveSession();
}

void ScribeEngine::saveSession() {
    QJsonArray arr;
    for (const QVariant& item : m_tabs) {
        const QVariantMap m = item.toMap();
        QJsonObject o;
        o["title"] = m.value("title").toString();
        o["path"] = m.value("path").toString();
        o["dirty"] = m.value("dirty").toBool();
        if (m.value("path").toString().isEmpty() || m.value("dirty").toBool())
            o["content"] = m.value("content").toString();
        arr.append(o);
    }
    QJsonObject root;
    root["active"] = m_activeIdx;
    root["tabs"] = arr;
    QFile f(QDir::homePath() + "/.config/paradox/scribe-session.json");
    if (f.open(QIODevice::WriteOnly | QIODevice::Text))
        f.write(QJsonDocument(root).toJson(QJsonDocument::Compact));
}

void ScribeEngine::loadSession() {
    QFile f(QDir::homePath() + "/.config/paradox/scribe-session.json");
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) return;
    const QJsonObject root = QJsonDocument::fromJson(f.readAll()).object();
    const QJsonArray arr = root.value("tabs").toArray();
    for (const QJsonValue& v : arr) {
        const QJsonObject o = v.toObject();
        const QString path = o.value("path").toString();
        QString content = o.value("content").toString();
        bool dirty = o.value("dirty").toBool();
        if (!path.isEmpty() && !dirty && QFile::exists(path)) {
            QFile tf(path);
            if (tf.open(QIODevice::ReadOnly | QIODevice::Text))
                content = QString::fromUtf8(tf.readAll());
        }
        m_tabs.append(QVariantMap{
            { "title", o.value("title").toString("Scratchpad") },
            { "path", path },
            { "content", content },
            { "dirty", dirty }
        });
    }
    m_activeIdx = std::clamp(root.value("active").toInt(0), 0, std::max(0, static_cast<int>(m_tabs.size()) - 1));
}
