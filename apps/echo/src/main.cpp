#include "ParadoxApp.h"
#include "EchoEngine.h"

#include <QApplication>
#include <QDir>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QUrl>

int main(int argc, char* argv[]) {
    Paradox::initGraphics();

    QApplication app(argc, argv);
    app.setApplicationName("Echo");
    app.setOrganizationName("Paradox-OS");
    app.setDesktopFileName("echo");

    EchoEngine echoEngine;
    if (app.arguments().size() > 1) {
        echoEngine.openMedia(app.arguments().at(1));
    }

    QQmlApplicationEngine engine;
    Paradox::configureEngine(engine);
    engine.rootContext()->setContextProperty("echoEngine", &echoEngine);

    const QString qmlPath = QDir::homePath() + "/Paradox-OS/apps/echo/qml/Main.qml";
    engine.load(QUrl::fromLocalFile(qmlPath));
    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}
