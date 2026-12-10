#include <QDir>
#include <QGuiApplication>
#include <QImage>
#include <QLinearGradient>
#include <QPainter>
#include <QPainterPath>
#include <QRadialGradient>
#include <cmath>

struct Spec {
    QString id;
    bool light;
    QColor bg1, bg2, primary, secondary, accent;
};

static void renderWallpaper(const Spec& s, const QString& outPath) {
    const int W = 1920, H = 1080;
    QImage img(W, H, QImage::Format_ARGB32_Premultiplied);
    QPainter p(&img);
    p.setRenderHint(QPainter::Antialiasing, true);

    QLinearGradient bg(0, 0, W, H);
    bg.setColorAt(0.0, s.bg1);
    bg.setColorAt(1.0, s.bg2);
    p.fillRect(0, 0, W, H, bg);

    if (s.id == "moss") {
        QRadialGradient glow(W * 0.68, H * 0.45, 560);
        QColor c1 = s.accent; c1.setAlpha(s.light ? 48 : 38);
        QColor c0 = s.accent; c0.setAlpha(0);
        glow.setColorAt(0.0, c1);
        glow.setColorAt(1.0, c0);
        p.fillRect(0, 0, W, H, glow);

        for (int i = 0; i < 5; ++i) {
            QPainterPath path;
            double yOff = 240 + i * 115;
            path.moveTo(-100, yOff + 140);
            path.cubicTo(W * 0.32, yOff - 190, W * 0.65, yOff + 260, W + 100, yOff - 60);
            QColor stroke = (i % 2 == 0) ? s.primary : s.accent;
            stroke.setAlpha(s.light ? 55 : 42);
            p.setPen(QPen(stroke, 2.0 + i * 0.6));
            p.setBrush(Qt::NoBrush);
            p.drawPath(path);
        }
    } else if (s.id == "chronograph") {
        const QPointF center(W * 0.66, H * 0.50);
        QColor tickCol = s.primary; tickCol.setAlpha(s.light ? 65 : 55);
        QColor brassCol = s.accent; brassCol.setAlpha(s.light ? 130 : 115);

        for (int r : { 170, 260, 355, 440 }) {
            p.setPen(QPen(r == 355 ? brassCol : tickCol, r == 355 ? 1.8 : 1.0));
            p.setBrush(Qt::NoBrush);
            p.drawEllipse(center, r, r);
        }
        for (int deg = 0; deg < 360; deg += 3) {
            double rad = deg * M_PI / 180.0;
            bool major = (deg % 30 == 0);
            bool mid = (deg % 15 == 0);
            double r1 = major ? 332.0 : (mid ? 342.0 : 348.0);
            double r2 = 355.0;
            p.setPen(QPen(major ? brassCol : tickCol, major ? 2.0 : 1.0));
            p.drawLine(QPointF(center.x() + std::cos(rad) * r1, center.y() + std::sin(rad) * r1),
                       QPointF(center.x() + std::cos(rad) * r2, center.y() + std::sin(rad) * r2));
        }
        p.setPen(QPen(tickCol, 1.0, Qt::DashLine));
        p.drawLine(QPointF(center.x() - 520, center.y()), QPointF(center.x() + 520, center.y()));
        p.drawLine(QPointF(center.x(), center.y() - 520), QPointF(center.x(), center.y() + 520));
    } else if (s.id == "sumi") {
        QColor ink = s.primary; ink.setAlpha(s.light ? 34 : 28);
        p.setPen(Qt::NoPen);
        p.setBrush(ink);
        QPolygonF slash1;
        slash1 << QPointF(W * 0.52, 0) << QPointF(W * 0.76, 0) << QPointF(W * 0.58, H) << QPointF(W * 0.34, H);
        p.drawPolygon(slash1);

        QColor lineCol = s.primary; lineCol.setAlpha(s.light ? 90 : 75);
        p.setPen(QPen(lineCol, 2.5));
        p.drawLine(QPointF(W * 0.52, 0), QPointF(W * 0.34, H));
        p.drawLine(QPointF(W * 0.76, 0), QPointF(W * 0.58, H));
        p.drawLine(QPointF(0, H * 0.74), QPointF(W, H * 0.74));

        p.setPen(QPen(s.accent, 3.0));
        p.setBrush(Qt::NoBrush);
        p.drawRect(QRectF(W * 0.79, H * 0.62, 64, 64));
        QColor sealFill = s.accent; sealFill.setAlpha(190);
        p.fillRect(QRectF(W * 0.80, H * 0.635, 22, 44), sealFill);
    } else if (s.id == "vitreous") {
        for (int i = 0; i < 4; ++i) {
            QPointF c(W * (0.48 + i * 0.12), H * (0.35 + (i % 2) * 0.25));
            double rad = 220 + i * 55;
            QRadialGradient rg(c.x() - rad * 0.25, c.y() - rad * 0.25, rad * 1.2);
            QColor hi = s.accent; hi.setAlpha(s.light ? 55 : 48);
            QColor lo = s.secondary; lo.setAlpha(0);
            rg.setColorAt(0.0, hi);
            rg.setColorAt(1.0, lo);
            p.setBrush(rg);
            QColor rim = s.accent; rim.setAlpha(s.light ? 85 : 70);
            p.setPen(QPen(rim, 1.5));
            p.drawEllipse(c, rad, rad);
        }
    } else if (s.id == "monolith") {
        QColor grid = s.primary; grid.setAlpha(s.light ? 26 : 22);
        p.setPen(QPen(grid, 1.0));
        for (int x = 0; x < W; x += 120) p.drawLine(x, 0, x, H);
        for (int y = 0; y < H; y += 120) p.drawLine(0, y, W, y);

        QColor slab1 = s.secondary; slab1.setAlpha(s.light ? 130 : 160);
        QColor slab2 = s.primary; slab2.setAlpha(s.light ? 35 : 28);
        QColor edge = s.primary; edge.setAlpha(s.light ? 110 : 90);
        p.setPen(QPen(edge, 2.0));
        p.setBrush(slab1);
        p.drawRect(QRectF(W * 0.56, H * 0.16, 260, 680));
        p.setBrush(slab2);
        p.drawRect(QRectF(W * 0.66, H * 0.28, 300, 520));
        p.fillRect(QRectF(W * 0.56, H * 0.16, 260, 10), s.accent);
    }

    img.save(outPath, "PNG");
}

int main(int argc, char* argv[]) {
    QGuiApplication app(argc, argv);
    const QString outDir = QDir::homePath() + "/Paradox-OS/assets/wallpapers";
    QDir().mkpath(outDir);

    const std::vector<Spec> specs = {
        { "moss",        false, QColor("#0B100E"), QColor("#131B17"), QColor("#8FB89F"), QColor("#1A2420"), QColor("#EFA27A") },
        { "moss",        true,  QColor("#F4F2EC"), QColor("#E6E2D6"), QColor("#35634E"), QColor("#DCD7C9"), QColor("#C96A44") },
        { "chronograph", false, QColor("#0E0E10"), QColor("#17171B"), QColor("#A8A49C"), QColor("#222228"), QColor("#D99B4E") },
        { "chronograph", true,  QColor("#F2EFE9"), QColor("#E4DFD5"), QColor("#4A4740"), QColor("#D5CFC3"), QColor("#B36E1E") },
        { "sumi",        false, QColor("#09090B"), QColor("#121215"), QColor("#F4F1EA"), QColor("#1D1D22"), QColor("#E03E2D") },
        { "sumi",        true,  QColor("#F6F3EC"), QColor("#EAE5DA"), QColor("#111114"), QColor("#DDD7CA"), QColor("#C92A1D") },
        { "vitreous",    false, QColor("#0A1016"), QColor("#111B24"), QColor("#8EC5DB"), QColor("#182734"), QColor("#6CE0D4") },
        { "vitreous",    true,  QColor("#EEF4F8"), QColor("#DCE8F0"), QColor("#2C5D73"), QColor("#CFE0EC"), QColor("#1A8C82") },
        { "monolith",    false, QColor("#101012"), QColor("#18181B"), QColor("#E4E4E7"), QColor("#242429"), QColor("#E85D3F") },
        { "monolith",    true,  QColor("#ECECE9"), QColor("#DEDED9"), QColor("#18181B"), QColor("#CECEC8"), QColor("#C93B1E") },
    };

    for (const auto& s : specs) {
        const QString fname = QString("%1-%2.png").arg(s.id, s.light ? "light" : "dark");
        renderWallpaper(s, outDir + "/" + fname);
    }
    return 0;
}
