#include "ParadoxApp.h"
#include "PrismEngine.h"

#include <QApplication>
#include <QDir>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QUrl>

int main(int argc, char* argv[]) {
    Paradox::initGraphics();

    QApplication app(argc, argv);
    app.setApplicationName("Prism");
    app.setOrganizationName("Paradox-OS");
    app.setDesktopFileName("prism");

    PrismEngine prismEngine;
    if (app.arguments().size() > 1) {
        prismEngine.openImage(app.arguments().at(1));
    }

    QQmlApplicationEngine engine;
    Paradox::configureEngine(engine);
    engine.rootContext()->setContextProperty("prismEngine", &prismEngine);

    const QString qmlPath = QDir::homePath() + "/Paradox-OS/apps/prism/qml/Main.qml";
    engine.load(QUrl::fromLocalFile(qmlPath));
    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}
