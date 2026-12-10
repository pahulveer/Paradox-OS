#include "ParadoxApp.h"
#include "GateEngine.h"

#include <QCommandLineParser>
#include <QDir>
#include <QFile>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QUrl>

int main(int argc, char* argv[]) {
    Paradox::initGraphics();

    QGuiApplication app(argc, argv);
    app.setApplicationName("Paradox Gate");
    app.setOrganizationName("Paradox-OS");
    app.setDesktopFileName("paradox-gate");

    QCommandLineParser parser;
    parser.addHelpOption();
    QCommandLineOption prevOpt("preview", "Run in safe windowed preview mode without greetd socket");
    parser.addOption(prevOpt);
    parser.process(app);

    GateEngine gateEngine(parser.isSet(prevOpt));

    QQmlApplicationEngine engine;
    Paradox::configureEngine(engine);
    engine.rootContext()->setContextProperty("gateEngine", &gateEngine);

    const QString sysQml = "/usr/local/share/paradox-gate/Main.qml";
    const QString qmlPath = QFile::exists(sysQml) ? sysQml : (QDir::homePath() + "/Paradox-OS/apps/paradox-gate/qml/Main.qml");
    engine.load(QUrl::fromLocalFile(qmlPath));
    if (engine.rootObjects().isEmpty())
        return -1;

    return app.exec();
}
