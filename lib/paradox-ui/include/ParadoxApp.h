#pragma once

#include <QDir>
#include <QFile>
#include <QGuiApplication>
#include <QLocale>
#include <QQmlApplicationEngine>
#include <QQuickStyle>

namespace Paradox {

inline bool isVmwareGpu() {
    QFile f("/sys/class/drm/card0/device/vendor");
    if (f.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return QString::fromUtf8(f.readAll()).trimmed().toLower() == "0x15ad";
    }
    return false;
}

inline void initGraphics() {
    qputenv("QT_QPA_PLATFORM", "wayland");
    qputenv("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1");
    if (!qEnvironmentVariableIsSet("QT_SCALE_FACTOR_ROUNDING_POLICY")) {
        qputenv("QT_SCALE_FACTOR_ROUNDING_POLICY", "PassThrough");
    }
    // Never force MSAA on VMware SVGA3D; let Qt keep vertex AA active for plain Rectangles
    // while ParadoxUI primitives use analytical GPU Shape.CurveRenderer.
    qunsetenv("QSG_ANTIALIASING_METHOD");

    if (isVmwareGpu() && qEnvironmentVariable("PARADOX_HW_GL") != "1") {
        qputenv("LIBGL_ALWAYS_SOFTWARE", "1");
    }
}

inline void configureEngine(QQmlApplicationEngine& engine) {
    QQuickStyle::setStyle("Basic");
    QLocale::setDefault(QLocale(QLocale::English, QLocale::UnitedStates));
    engine.addImportPath(QDir::homePath() + "/Paradox-OS/lib/paradox-ui/qml");
}

} // namespace Paradox
