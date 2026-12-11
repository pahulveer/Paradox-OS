#pragma once

#include "ParadoxTheme.h"

#include <QDir>
#include <QFile>
#include <QGuiApplication>
#include <QLocale>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQmlEngine>
#include <QQuickStyle>

namespace Paradox {

inline void initGraphics() {
    qputenv("QT_QPA_PLATFORM", "wayland");
    qputenv("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1");
    qputenv("QT_SCALE_FACTOR_ROUNDING_POLICY", "PassThrough");
    qunsetenv("QSG_ANTIALIASING_METHOD");
}

inline QString resolveQml(const QString& relPath) {
    const QString homePath = QDir::homePath() + "/Paradox-OS/" + relPath;
    if (QFile::exists(homePath)) return homePath;
    const QString optPath = "/opt/paradox-os/" + relPath;
    if (QFile::exists(optPath)) return optPath;
    return homePath;
}

inline void configureEngine(QQmlApplicationEngine& engine) {
    QQuickStyle::setStyle("Basic");
    QLocale::setDefault(QLocale(QLocale::English, QLocale::UnitedStates));
    engine.addImportPath(QDir::homePath() + "/Paradox-OS/lib/paradox-ui/qml");
    engine.addImportPath("/opt/paradox-os/lib/paradox-ui/qml");
    engine.addImportPath("/usr/local/share/paradox-ui/qml");
    engine.rootContext()->setContextProperty("PxTheme", &PxTheme::instance());
    qmlRegisterSingletonInstance("ParadoxCore", 1, 0, "PxTheme", &PxTheme::instance());
}

} // namespace Paradox
