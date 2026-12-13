// Test-only Qt probe. SIGUSR1 records fonts from visible Quick windows.
#include <QCoreApplication>
#include <QFontInfo>
#include <QGuiApplication>
#include <QJsonDocument>
#include <QJsonObject>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTimer>
#include <csignal>
#include <cstdio>
#include <dlfcn.h>

static volatile std::sig_atomic_t requested;
static void inspect(QQuickItem *item) {
    if (!item || !item->isVisible() || !item->opacity()) return;
    const auto text = item->property("text").toString();
    const auto placeholder = item->property("placeholderText").toString();
    const auto font = item->property("font");
    const bool rendersText = item->inherits("QQuickText") || item->inherits("QQuickTextInput") ||
        item->inherits("QQuickTextEdit");
    if (rendersText && (!text.isEmpty() || !placeholder.isEmpty()) && font.canConvert<QFont>()) {
        const auto face = font.value<QFont>();
        const QFontInfo info(face);
        const auto point = item->mapToScene(QPointF());
        QJsonObject line{{"text", text}, {"placeholder", placeholder}, {"requested", face.family()},
            {"family", info.family()}, {"style", info.styleName()},
            {"role", item->property("fontRole").toString()},
            {"x", point.x()}, {"y", point.y()}, {"width", item->width()}, {"height", item->height()}};
        fprintf(stderr, "FONT %s\n", QJsonDocument(line).toJson(QJsonDocument::Compact).constData());
    }
    for (auto *child : item->childItems()) inspect(child);
}

int QCoreApplication::exec() {
    std::signal(SIGUSR1, [](int) { requested = 1; });
    auto *timer = new QTimer(QCoreApplication::instance());
    QObject::connect(timer, &QTimer::timeout, [] {
        if (!requested) return;
        requested = 0;
        for (auto *window : QGuiApplication::allWindows()) {
            auto *quick = qobject_cast<QQuickWindow *>(window);
            if (!quick || !quick->isVisible()) continue;
            fprintf(stderr, "WINDOW %s %dx%d %.2f\n", qPrintable(window->title()), window->width(), window->height(), window->devicePixelRatio());
            inspect(quick->contentItem());
        }
        fprintf(stderr, "FONT END\n");
    });
    timer->start(100);
    return reinterpret_cast<int (*)()>(dlsym(RTLD_NEXT, "_ZN16QCoreApplication4execEv"))();
}
