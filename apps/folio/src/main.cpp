#include "ParadoxApp.h"
#include "FolioEngine.h"

#include <QApplication>
#include <QDir>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QUrl>

int main(int argc, char* argv[]) {
    Paradox::initGraphics();

    QApplication app(argc, argv);
    app.setApplicationName("Folio");
    app.setOrganizationName("Paradox-OS");
    app.setDesktopFileName("folio");

    FolioEngine folioEngine;
    if (app.arguments().size() > 1) {
        folioEngine.openDocument(app.arguments().at(1));
    }

    QQmlApplicationEngine engine;
    Paradox::configureEngine(engine);
    engine.addImageProvider("folio", new PdfPageProvider(&folioEngine));
    engine.rootContext()->setContextProperty("folioEngine", &folioEngine);

    const QString qmlPath = QDir::homePath() + "/Paradox-OS/apps/folio/qml/Main.qml";
    engine.load(QUrl::fromLocalFile(qmlPath));
    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}
