#include "FolioEngine.h"

#include <QDir>
#include <QFile>
#include <QFileDialog>
#include <QFileInfo>
#include <algorithm>

PdfPageProvider::PdfPageProvider(FolioEngine* engine)
    : QQuickImageProvider(QQuickImageProvider::Image), m_engine(engine) {}

QImage PdfPageProvider::requestImage(const QString& id, QSize* size, const QSize&) {
    const QStringList parts = id.split('_');
    int pageIdx = parts.value(0).toInt();
    double scale = std::max(0.5, parts.value(1, "100").toDouble() / 100.0);
    bool inv = (parts.value(2, "0") == "1");
    QImage img = m_engine->renderPageImage(pageIdx, scale, inv);
    if (size) *size = img.size();
    return img;
}

FolioEngine::FolioEngine(QObject* parent) : QObject(parent) {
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

void FolioEngine::syncTheme() {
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

void FolioEngine::setStatus(const QString& msg) {
    m_status = msg;
    emit statusChanged();
}

void FolioEngine::openDocument(const QString& path) {
    QFileInfo fi(path);
    if (!fi.exists() || !fi.isFile()) return;
    auto doc = Poppler::Document::load(fi.absoluteFilePath());
    if (!doc || doc->isLocked()) {
        setStatus("Could not open PDF (encrypted or invalid)");
        return;
    }
    doc->setRenderHint(Poppler::Document::Antialiasing, true);
    doc->setRenderHint(Poppler::Document::TextAntialiasing, true);

    m_doc = std::move(doc);
    m_path = fi.absoluteFilePath();
    m_title = fi.fileName();
    m_pageCount = m_doc->numPages();
    m_curPage = 0;
    ++m_renderSeq;
    emit docChanged();
    emit pageChanged();
    emit viewChanged();
    setStatus("Loaded " + QString::number(m_pageCount) + " pages");
}

void FolioEngine::openFileDialog() {
    const QString fp = QFileDialog::getOpenFileName(nullptr, "Open PDF in Folio", QDir::homePath(), "PDF Documents (*.pdf)");
    if (!fp.isEmpty()) openDocument(fp);
}

void FolioEngine::setCurrentPage(int page) {
    if (!hasDoc()) return;
    int clamped = std::clamp(page, 0, m_pageCount - 1);
    if (clamped == m_curPage) return;
    m_curPage = clamped;
    ++m_renderSeq;
    emit pageChanged();
    emit viewChanged();
}

void FolioEngine::setZoom(double z) {
    double clamped = std::clamp(z, 0.5, 2.5);
    if (qFuzzyCompare(clamped, m_zoom)) return;
    m_zoom = clamped;
    ++m_renderSeq;
    emit viewChanged();
}

void FolioEngine::setDarkInvert(bool inv) {
    if (m_darkInvert == inv) return;
    m_darkInvert = inv;
    ++m_renderSeq;
    emit viewChanged();
    setStatus(inv ? "Dark-Mode Page Invert enabled" : "Original PDF colors");
}

void FolioEngine::nextPage() { setCurrentPage(m_curPage + 1); }
void FolioEngine::prevPage() { setCurrentPage(m_curPage - 1); }

void FolioEngine::findText(const QString& query) {
    const QString q = query.trimmed();
    if (!hasDoc() || q.isEmpty()) return;
    for (int offset = 0; offset < m_pageCount; ++offset) {
        int idx = (m_curPage + offset) % m_pageCount;
        std::unique_ptr<Poppler::Page> page(m_doc->page(idx));
        if (page && !page->search(q, Poppler::Page::IgnoreCase).isEmpty()) {
            setCurrentPage(idx);
            setStatus("Found \"" + q + "\" on page " + QString::number(idx + 1));
            return;
        }
    }
    setStatus("No matches for \"" + q + "\"");
}

QImage FolioEngine::renderPageImage(int pageIndex, double scaleFactor, bool invert) const {
    if (!m_doc || pageIndex < 0 || pageIndex >= m_pageCount) return {};
    std::unique_ptr<Poppler::Page> page(m_doc->page(pageIndex));
    if (!page) return {};
    const double dpi = 128.0 * scaleFactor;
    QImage img = page->renderToImage(dpi, dpi);
    if (invert && !img.isNull()) img.invertPixels(QImage::InvertRgb);
    return img;
}
