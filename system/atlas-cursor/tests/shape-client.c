/* A real Wayland shape request for each line on stdin (protocol enum number).
 * Zero hides the pointer. The terminal reports enter and button coordinates. */
#include <gtk/gtk.h>
#include <gdk/wayland/gdkwayland.h>
#include <wayland-client.h>
#include <stdio.h>
#include "cursor-shape.h"

static struct wp_cursor_shape_manager_v1 *manager;
static struct wp_cursor_shape_device_v1 *shapes;
static uint32_t serial, shape = 1, max_shape;
static double px, py;

static void request(void) {
    if (serial && shapes && shape)
        wp_cursor_shape_device_v1_set_shape(shapes, serial, shape);
}
static void enter(void *data, struct wl_pointer *p, uint32_t s, struct wl_surface *surface, wl_fixed_t x, wl_fixed_t y) {
    serial = s;
    px = wl_fixed_to_double(x);
    py = wl_fixed_to_double(y);
    printf("enter %.2f %.2f\n", px, py);
    request();
}
static void leave(void *data, struct wl_pointer *p, uint32_t s, struct wl_surface *surface) { serial = 0; }
static void motion(void *data, struct wl_pointer *p, uint32_t ms, wl_fixed_t x, wl_fixed_t y) {
    px = wl_fixed_to_double(x);
    py = wl_fixed_to_double(y);
}
static void button(void *data, struct wl_pointer *p, uint32_t s, uint32_t ms, uint32_t code, uint32_t pressed) {
    if (pressed) printf("click %.2f %.2f\n", px, py);
}
static void axis(void *data, struct wl_pointer *p, uint32_t ms, uint32_t a, wl_fixed_t value) {}
static const struct wl_pointer_listener listener = {.enter=enter, .leave=leave, .motion=motion, .button=button, .axis=axis};
static void global(void *data, struct wl_registry *reg, uint32_t id, const char *name, uint32_t version) {
    if (g_str_equal(name, "wp_cursor_shape_manager_v1")) {
        manager = wl_registry_bind(reg, id, &wp_cursor_shape_manager_v1_interface, MIN(version, 2u));
        max_shape = version >= 2 ? WP_CURSOR_SHAPE_DEVICE_V1_SHAPE_ALL_RESIZE : WP_CURSOR_SHAPE_DEVICE_V1_SHAPE_ZOOM_OUT;
    }
    if (g_str_equal(name, "wl_seat")) {
        struct wl_seat *seat = wl_registry_bind(reg, id, &wl_seat_interface, 1);
        struct wl_pointer **pointer = data;
        *pointer = wl_seat_get_pointer(seat);
        wl_pointer_add_listener(*pointer, &listener, NULL);
    }
}
static void removed(void *data, struct wl_registry *reg, uint32_t id) {}
static const struct wl_registry_listener registry_listener = {global, removed};
static gboolean read_command(GIOChannel *channel, GIOCondition condition, gpointer data) {
    char *line = NULL;
    if (g_io_channel_read_line(channel, &line, NULL, NULL, NULL) != G_IO_STATUS_NORMAL) return G_SOURCE_REMOVE;
    char *end;
    long next = strtol(line, &end, 10);
    if (end != line && next >= 0 && next <= max_shape) {
        shape = next;
        if (serial && !shape) wl_pointer_set_cursor(data, serial, NULL, 0, 0);
        else request();
        printf("shape %ld serial %u\n", next, serial);
    }
    g_free(line);
    return G_SOURCE_CONTINUE;
}
static void draw(GtkDrawingArea *area, cairo_t *cr, int w, int h, gpointer data) {
    cairo_set_source_rgb(cr, .94, .93, .90);
    cairo_paint(cr);
    cairo_set_source_rgb(cr, .10, .12, .15);
    cairo_rectangle(cr, w/3, 0, w-w/3, h);
    cairo_fill(cr);
    cairo_set_source_rgb(cr, .50, .55, .57);
    for (int x=w*2/3; x<w; x+=12)
        for (int y=0; y<h; y+=12) cairo_rectangle(cr, x, y, 6, 6);
    cairo_fill(cr);
}
int main(void) {
    setbuf(stdout, NULL);
    gtk_init();
    struct wl_display *display = gdk_wayland_display_get_wl_display(gdk_display_get_default());
    struct wl_registry *registry = wl_display_get_registry(display);
    struct wl_pointer *pointer = NULL;
    wl_registry_add_listener(registry, &registry_listener, &pointer);
    wl_display_roundtrip(display);
    if (!manager || !pointer) return 2;
    shapes = wp_cursor_shape_manager_v1_get_pointer(manager, pointer);
    GtkWindow *window = GTK_WINDOW(gtk_window_new());
    GtkWidget *area = gtk_drawing_area_new();
    gtk_drawing_area_set_draw_func(GTK_DRAWING_AREA(area), draw, NULL, NULL);
    gtk_window_set_child(window, area);
    gtk_window_set_title(window, "Atlas cursor probe");
    gtk_window_fullscreen(window);
    gtk_window_present(window);
    GIOChannel *input = g_io_channel_unix_new(0);
    g_io_add_watch(input, G_IO_IN | G_IO_HUP, read_command, pointer);
    GMainLoop *loop = g_main_loop_new(NULL, FALSE);
    g_signal_connect_swapped(window, "destroy", G_CALLBACK(g_main_loop_quit), loop);
    g_main_loop_run(loop);
    return 0;
}
