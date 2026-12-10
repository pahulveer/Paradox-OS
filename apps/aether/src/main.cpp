#include "ParadoxApp.h"
#include "AetherEngine.h"

#include <QDir>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QUrl>

int main(int argc, char* argv[]) {
    Paradox::initGraphics();

    QGuiApplication app(argc, argv);
    app.setApplicationName("Aether");
    app.setOrganizationName("Paradox-OS");
    app.setDesktopFileName("aether");

    AetherEngine aetherEngine;
    QQmlApplicationEngine engine;
    Paradox::configureEngine(engine);
    engine.rootContext()->setContextProperty("aetherEngine", &aetherEngine);

    const QString qmlPath = QDir::homePath() + "/Paradox-OS/apps/aether/qml/Main.qml";
    engine.load(QUrl::fromLocalFile(qmlPath));
    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}
