#include "FileEngine.h"

#include <QCommandLineParser>
#include <QDir>
#include <QFile>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QUrl>

int main(int argc, char* argv[]) {
    QGuiApplication app(argc, argv);
    app.setApplicationName("Paradox Files");
    app.setOrganizationName("Paradox-OS");
    app.setDesktopFileName("paradox-files");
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

    const QString qmlPath = QDir::homePath() + "/Paradox-OS/apps/paradox-files/qml/Main.qml";
    engine.load(QUrl::fromLocalFile(qmlPath));
    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}
