#pragma once

#include <QDir>
#include <QFile>
#include <QGuiApplication>
#include <QLocale>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QSurfaceFormat>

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

    const bool vmware = isVmwareGpu();
    if (vmware && qEnvironmentVariable("PARADOX_HW_GL") != "1") {
        // Avoid vmwgfx Wayland EGL wl_surface.attach failures while keeping full OpenGL/CurveRenderer
        qputenv("LIBGL_ALWAYS_SOFTWARE", "1");
    }

    const QByteArray msaaEnv = qEnvironmentVariable("PARADOX_MSAA").toUtf8();
    const bool enableMsaa = (msaaEnv == "1") || (msaaEnv != "0" && !vmware);
    if (enableMsaa) {
        qputenv("QSG_ANTIALIASING_METHOD", "msaa");
        QSurfaceFormat fmt = QSurfaceFormat::defaultFormat();
        fmt.setSwapBehavior(QSurfaceFormat::DoubleBuffer);
        fmt.setSamples(4);
        QSurfaceFormat::setDefaultFormat(fmt);
    }
}

inline void configureEngine(QQmlApplicationEngine& engine) {
    QQuickStyle::setStyle("Basic");
    QLocale::setDefault(QLocale(QLocale::English, QLocale::UnitedStates));
    engine.addImportPath(QDir::homePath() + "/Paradox-OS/lib/paradox-ui/qml");
}

} // namespace Paradox
