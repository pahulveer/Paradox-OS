#include "ParadoxApp.h"
#include "PulseEngine.h"

#include <QDir>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QUrl>

int main(int argc, char* argv[]) {
    Paradox::initGraphics();
    qputenv("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1");

    QGuiApplication app(argc, argv);
    app.setApplicationName("Pulse");
    app.setOrganizationName("Paradox-OS");
    app.setDesktopFileName("pulse");
    QQuickStyle::setStyle("Basic");

    PulseEngine pulseEngine;
    QQmlApplicationEngine engine;
    Paradox::configureEngine(engine);
    engine.rootContext()->setContextProperty("pulseEngine", &pulseEngine);
    engine.rootContext()->setContextProperty("processModel", pulseEngine.model());

    const QString qmlPath = QDir::homePath() + "/Paradox-OS/apps/pulse/qml/Main.qml";
    engine.load(QUrl::fromLocalFile(qmlPath));
    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}
