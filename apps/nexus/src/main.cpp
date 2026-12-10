#include "ParadoxApp.h"
#include "NexusEngine.h"

#include <QCommandLineParser>
#include <QDir>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QUrl>

int main(int argc, char* argv[]) {
    Paradox::initGraphics();

    QGuiApplication app(argc, argv);
    app.setApplicationName("Nexus");
    app.setOrganizationName("Paradox-OS");
    app.setDesktopFileName("nexus");

    QCommandLineParser parser;
    parser.addHelpOption();
    QCommandLineOption pageOpt("page", "Initial page (system|bluetooth|network|personalization|audio|display|input|power|privacy)", "name", "system");
    parser.addOption(pageOpt);
    parser.process(app);

    NexusEngine nexusEngine;
    nexusEngine.setActivePage(parser.value(pageOpt));
    nexusEngine.refreshActivePage();

    QQmlApplicationEngine engine;
    Paradox::configureEngine(engine);
    engine.rootContext()->setContextProperty("nexusEngine", &nexusEngine);

    const QString qmlDir = QDir::homePath() + "/Paradox-OS/apps/nexus/qml";
    engine.addImportPath(qmlDir);
    engine.load(QUrl::fromLocalFile(qmlDir + "/Main.qml"));
    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}
