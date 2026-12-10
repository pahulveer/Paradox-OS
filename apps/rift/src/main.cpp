#include "FileEngine.h"

#include <QCommandLineParser>
#include <QDir>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QUrl>

int main(int argc, char* argv[]) {
    QGuiApplication app(argc, argv);
    app.setApplicationName("Rift");
    app.setOrganizationName("Paradox-OS");
    app.setDesktopFileName("rift");
    QQuickStyle::setStyle("Basic");

    QCommandLineParser parser;
    parser.addHelpOption();
    QCommandLineOption selectOpt("select", "Open parent directory and highlight file", "path");
    parser.addOption(selectOpt);
    parser.addPositionalArgument("path", "Optional starting directory or file");
    parser.process(app);

    FileEngine fileEngine;
    if (parser.isSet(selectOpt)) {
        fileEngine.navigateAndSelect(parser.value(selectOpt));
    } else if (!parser.positionalArguments().isEmpty()) {
        fileEngine.navigateAndSelect(parser.positionalArguments().first());
    } else {
        fileEngine.navigate(QDir::homePath(), false);
    }

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("fileEngine", &fileEngine);
    engine.rootContext()->setContextProperty("fileModel", fileEngine.model());

    const QString qmlDir = QDir::homePath() + "/Paradox-OS/apps/rift/qml";
    engine.addImportPath(qmlDir);
    engine.load(QUrl::fromLocalFile(qmlDir + "/Main.qml"));
    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}
