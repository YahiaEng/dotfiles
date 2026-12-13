/* Compare decoded pixels and hotspots through the two desktop libraries. */
#include <X11/Xcursor/Xcursor.h>
#include <hyprcursor/hyprcursor.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int main(int argc, char **argv) {
    if (argc < 4) return 2;
    const char *theme = argv[1];
    struct hyprcursor_manager_t *manager = hyprcursor_manager_create(theme);
    struct hyprcursor_cursor_style_info style = { .size = atoi(argv[2]) };
    if (!hyprcursor_manager_valid(manager) || !hyprcursor_load_theme_style(manager, style)) return 1;
    for (int i=3; i<argc; i++) {
        const char *name = argv[i];
        int count = 0;
        XcursorImages *x = XcursorLibraryLoadImages(name, theme, style.size);
        hyprcursor_cursor_image_data **h = hyprcursor_get_cursor_image_data(manager, name, style, &count);
        if (!x || !count || x->nimage != count) {
            fprintf(stderr, "%s: different frame count\n", name);
            return 1;
        }
        for (int f=0; f<count; f++) {
            const XcursorImage *image = x->images[f];
            cairo_surface_t *surface = h[f]->surface;
            int stride = cairo_image_surface_get_stride(surface);
            if ((unsigned)h[f]->size != image->width || (unsigned)h[f]->hotspotX != image->xhot ||
                (unsigned)h[f]->hotspotY != image->yhot || image->delay != (unsigned)h[f]->delay) {
                fprintf(stderr, "%s@%u: metadata differs at frame %d\n", name, style.size, f);
                return 1;
            }
            for (unsigned y=0; y<image->height; y++) {
                if (memcmp(image->pixels + y * image->width, cairo_image_surface_get_data(surface) + y * stride, image->width * 4)) {
                    fprintf(stderr, "%s@%u: different pixels in frame %d row %u\n", name, style.size, f, y);
                    return 1;
                }
            }
        }
        XcursorImagesDestroy(x);
        hyprcursor_cursor_image_data_free(h, count);
    }
    hyprcursor_style_done(manager, style);
    hyprcursor_manager_free(manager);
    return 0;
}
