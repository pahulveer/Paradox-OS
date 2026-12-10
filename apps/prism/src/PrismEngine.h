#pragma once

#include <QFileSystemWatcher>
#include <QImage>
#include <QObject>
#include <QStringList>

class PrismEngine : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool isLight READ isLight NOTIFY themeChanged)
    Q_PROPERTY(QString currentPath READ currentPath NOTIFY imageChanged)
    Q_PROPERTY(QString fileName READ fileName NOTIFY imageChanged)
    Q_PROPERTY(QString dimensionsText READ dimensionsText NOTIFY imageChanged)
    Q_PROPERTY(QString fileSizeText READ fileSizeText NOTIFY imageChanged)
    Q_PROPERTY(int imageVersion READ imageVersion NOTIFY imageChanged)
    Q_PROPERTY(int currentIndex READ currentIndex NOTIFY imageChanged)
    Q_PROPERTY(QStringList siblings READ siblings NOTIFY imageChanged)
    Q_PROPERTY(QString pickedHex READ pickedHex NOTIFY colorPicked)
    Q_PROPERTY(QString statusText READ statusText NOTIFY statusChanged)

public:
    explicit PrismEngine(QObject* parent = nullptr);

    bool isLight() const { return m_isLight; }
    QString currentPath() const { return m_path; }
    QString fileName() const { return m_fileName; }
    QString dimensionsText() const { return m_dims; }
    QString fileSizeText() const { return m_sizeText; }
    int imageVersion() const { return m_version; }
    int currentIndex() const { return m_index; }
    QStringList siblings() const { return m_siblings; }
    QString pickedHex() const { return m_pickedHex; }
    QString statusText() const { return m_status; }

    Q_INVOKABLE void openImage(const QString& path);
    Q_INVOKABLE void openFileDialog();
    Q_INVOKABLE void nextImage();
    Q_INVOKABLE void prevImage();
    Q_INVOKABLE void rotateImage(int degrees);
    Q_INVOKABLE void flipHorizontal();
    Q_INVOKABLE void samplePixel(double normX, double normY);
    Q_INVOKABLE void setAsWallpaper();

signals:
    void themeChanged();
    void imageChanged();
    void colorPicked();
    void statusChanged();

private:
    void syncTheme();
    void setStatus(const QString& msg);
    void loadMetadata();

    QFileSystemWatcher m_themeWatcher;
    QImage m_img;
    QString m_path;
    QString m_fileName = "No Image";
    QString m_dims = "—";
    QString m_sizeText = "—";
    QString m_pickedHex = "#EFA27A";
    QString m_status;
    QStringList m_siblings;
    int m_index = -1;
    int m_version = 1;
    bool m_isLight = false;
};
