#include "ParadoxApp.h"
#include "VaultEngine.h"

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
    app.setApplicationName("Vault");
    app.setOrganizationName("Paradox-OS");
    app.setDesktopFileName("vault");
    QQuickStyle::setStyle("Basic");

    VaultEngine vaultEngine;
    QQmlApplicationEngine engine;
    Paradox::configureEngine(engine);
    engine.rootContext()->setContextProperty("vaultEngine", &vaultEngine);

    const QString qmlPath = QDir::homePath() + "/Paradox-OS/apps/vault/qml/Main.qml";
    engine.load(QUrl::fromLocalFile(qmlPath));
    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}
