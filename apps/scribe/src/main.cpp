#include "ParadoxApp.h"
#include "ScribeEngine.h"

#include <QApplication>
#include <QDir>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QUrl>

int main(int argc, char* argv[]) {
    Paradox::initGraphics();

    QApplication app(argc, argv);
    app.setApplicationName("Scribe");
    app.setOrganizationName("Paradox-OS");
    app.setDesktopFileName("scribe");

    ScribeEngine scribeEngine;
    const QStringList args = app.arguments();
    for (int i = 1; i < args.size(); ++i) {
        scribeEngine.openFile(args[i]);
    }

    QQmlApplicationEngine engine;
    Paradox::configureEngine(engine);
    engine.rootContext()->setContextProperty("scribeEngine", &scribeEngine);

    const QString qmlPath = QDir::homePath() + "/Paradox-OS/apps/scribe/qml/Main.qml";
    engine.load(QUrl::fromLocalFile(qmlPath));
    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}
