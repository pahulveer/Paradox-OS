#pragma once

#include <QFileSystemWatcher>
#include <QObject>
#include <QQuickImageProvider>
#include <memory>
#include <poppler-qt6.h>

class FolioEngine;

class PdfPageProvider : public QQuickImageProvider {
public:
    explicit PdfPageProvider(FolioEngine* engine);
    QImage requestImage(const QString& id, QSize* size, const QSize& requestedSize) override;

private:
    FolioEngine* m_engine;
};

class FolioEngine : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool isLight READ isLight NOTIFY themeChanged)
    Q_PROPERTY(bool hasDoc READ hasDoc NOTIFY docChanged)
    Q_PROPERTY(QString docTitle READ docTitle NOTIFY docChanged)
    Q_PROPERTY(QString docPath READ docPath NOTIFY docChanged)
    Q_PROPERTY(int pageCount READ pageCount NOTIFY docChanged)
    Q_PROPERTY(int currentPage READ currentPage WRITE setCurrentPage NOTIFY pageChanged)
    Q_PROPERTY(double zoom READ zoom WRITE setZoom NOTIFY viewChanged)
    Q_PROPERTY(bool darkInvert READ darkInvert WRITE setDarkInvert NOTIFY viewChanged)
    Q_PROPERTY(int renderSeq READ renderSeq NOTIFY viewChanged)
    Q_PROPERTY(QString statusText READ statusText NOTIFY statusChanged)

public:
    explicit FolioEngine(QObject* parent = nullptr);

    bool isLight() const { return m_isLight; }
    bool hasDoc() const { return m_doc != nullptr && m_pageCount > 0; }
    QString docTitle() const { return m_title; }
    QString docPath() const { return m_path; }
    int pageCount() const { return m_pageCount; }
    int currentPage() const { return m_curPage; }
    double zoom() const { return m_zoom; }
    bool darkInvert() const { return m_darkInvert; }
    int renderSeq() const { return m_renderSeq; }
    QString statusText() const { return m_status; }

    void setCurrentPage(int page);
    void setZoom(double z);
    void setDarkInvert(bool inv);

    QImage renderPageImage(int pageIndex, double scaleFactor, bool invert) const;

    Q_INVOKABLE void openDocument(const QString& path);
    Q_INVOKABLE void openFileDialog();
    Q_INVOKABLE void nextPage();
    Q_INVOKABLE void prevPage();
    Q_INVOKABLE void findText(const QString& query);

signals:
    void themeChanged();
    void docChanged();
    void pageChanged();
    void viewChanged();
    void statusChanged();

private:
    void syncTheme();
    void setStatus(const QString& msg);

    QFileSystemWatcher m_themeWatcher;
    std::unique_ptr<Poppler::Document> m_doc;
    QString m_path;
    QString m_title = "No Document Open";
    QString m_status;
    int m_pageCount = 0;
    int m_curPage = 0;
    double m_zoom = 1.0;
    bool m_darkInvert = false;
    int m_renderSeq = 1;
    bool m_isLight = false;
};
