#include "ParadoxApp.h"
#include "OdinEngine.h"

#include <QCommandLineParser>
#include <QDir>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QUrl>

int main(int argc, char* argv[]) {
    Paradox::initGraphics();

    QGuiApplication app(argc, argv);
    app.setApplicationName("Odin");
    app.setOrganizationName("Paradox-OS");
    app.setDesktopFileName("odin");

    QCommandLineParser parser;
    parser.addHelpOption();
    QCommandLineOption pageOpt("page", "Initial page (system|bluetooth|network|personalization|audio|display|input|power|privacy)", "name", "system");
    parser.addOption(pageOpt);
    parser.process(app);

    OdinEngine odinEngine;
    odinEngine.setActivePage(parser.value(pageOpt));
    odinEngine.refreshActivePage();

    QQmlApplicationEngine engine;
    Paradox::configureEngine(engine);
    engine.rootContext()->setContextProperty("odinEngine", &odinEngine);

    const QString qmlDir = QDir::homePath() + "/Paradox-OS/apps/odin/qml";
    engine.addImportPath(qmlDir);
    engine.load(QUrl::fromLocalFile(qmlDir + "/Main.qml"));
    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}
