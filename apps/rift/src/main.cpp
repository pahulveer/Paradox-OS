#include "ParadoxApp.h"
#include "FileEngine.h"

#include <QCommandLineParser>
#include <QDir>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QUrl>

int main(int argc, char* argv[]) {
    Paradox::initGraphics();

    QGuiApplication app(argc, argv);
    app.setApplicationName("Rift");
    app.setOrganizationName("Paradox-OS");
    app.setDesktopFileName("rift");

    QCommandLineParser parser;
    parser.addHelpOption();
    QCommandLineOption selectOpt("select", "Open parent directory and highlight file", "path");
    parser.addOption(selectOpt);
    parser.addPositionalArgument("path", "Optional starting directory or file");
    parser.process(app);

    FileEngine leftEngine;
    if (parser.isSet(selectOpt)) {
        leftEngine.navigateAndSelect(parser.value(selectOpt));
    } else if (!parser.positionalArguments().isEmpty()) {
        leftEngine.navigateAndSelect(parser.positionalArguments().first());
    } else {
        leftEngine.navigate(QDir::homePath(), false);
    }

    FileEngine rightEngine;
    const QString projDir = QDir::homePath() + "/Paradox-OS";
    rightEngine.navigate(QDir(projDir).exists() ? projDir : QDir::homePath(), false);

    QQmlApplicationEngine engine;
    Paradox::configureEngine(engine);
    engine.rootContext()->setContextProperty("fileEngine", &leftEngine);
    engine.rootContext()->setContextProperty("fileModel", leftEngine.model());
    engine.rootContext()->setContextProperty("rightEngine", &rightEngine);
    engine.rootContext()->setContextProperty("rightModel", rightEngine.model());

    const QString qmlDir = QDir::homePath() + "/Paradox-OS/apps/rift/qml";
    engine.addImportPath(qmlDir);
    engine.load(QUrl::fromLocalFile(qmlDir + "/Main.qml"));
    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}
