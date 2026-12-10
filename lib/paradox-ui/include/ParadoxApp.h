#pragma once

#include "ParadoxTheme.h"

#include <QDir>
#include <QGuiApplication>
#include <QLocale>
#include <QQmlApplicationEngine>
#include <QQmlEngine>
#include <QQuickStyle>

namespace Paradox {

inline void initGraphics() {
    qputenv("QT_QPA_PLATFORM", "wayland");
    qputenv("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1");
    qputenv("QT_SCALE_FACTOR_ROUNDING_POLICY", "PassThrough");
    qunsetenv("QSG_ANTIALIASING_METHOD");
}

inline void configureEngine(QQmlApplicationEngine& engine) {
    QQuickStyle::setStyle("Basic");
    QLocale::setDefault(QLocale(QLocale::English, QLocale::UnitedStates));
    engine.addImportPath(QDir::homePath() + "/Paradox-OS/lib/paradox-ui/qml");
    qmlRegisterSingletonInstance("ParadoxUI", 1, 0, "PxTheme", &PxTheme::instance());
}

} // namespace Paradox
