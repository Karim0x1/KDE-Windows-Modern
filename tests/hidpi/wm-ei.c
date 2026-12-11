// Pointer and keyboard for a nested KWin, through its EIS (libei) interface.
// Reads commands from stdin: move X Y | down B | up B | click [B] | key CODE |
// keydown CODE | keyup CODE | scroll N | wait MS
// (B: evdev button code, default 272 = BTN_LEFT; CODE: evdev key code; X, Y logical px).
#include <gio/gio.h>
#include <gio/gunixfdlist.h>
#include <libei.h>
#include <poll.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include <stdlib.h>
#include <time.h>

static struct ei *ei;
static struct ei_device *pointer, *keyboard;

static void dispatch(int timeout_ms)
{
    struct pollfd p = {ei_get_fd(ei), POLLIN, 0};
    while (poll(&p, 1, timeout_ms) > 0) {
        ei_dispatch(ei);
        struct ei_event *e;
        while ((e = ei_get_event(ei))) {
            switch (ei_event_get_type(e)) {
            case EI_EVENT_SEAT_ADDED:
                ei_seat_bind_capabilities(ei_event_get_seat(e), EI_DEVICE_CAP_POINTER_ABSOLUTE, EI_DEVICE_CAP_BUTTON,
                                          EI_DEVICE_CAP_KEYBOARD, EI_DEVICE_CAP_SCROLL, NULL);
                break;
            case EI_EVENT_DEVICE_ADDED: {
                struct ei_device *d = ei_event_get_device(e);
                if (ei_device_has_capability(d, EI_DEVICE_CAP_POINTER_ABSOLUTE) && !pointer) pointer = ei_device_ref(d);
                if (ei_device_has_capability(d, EI_DEVICE_CAP_KEYBOARD) && !keyboard) keyboard = ei_device_ref(d);
                break;
            }
            case EI_EVENT_DEVICE_RESUMED:
                ei_device_start_emulating(ei_event_get_device(e), 1);
                break;
            default:
                break;
            }
            ei_event_unref(e);
        }
        timeout_ms = 0;
    }
}

int main(void)
{
    GError *err = NULL;
    GDBusConnection *bus = g_bus_get_sync(G_BUS_TYPE_SESSION, NULL, &err);
    if (!bus) { fprintf(stderr, "bus: %s\n", err->message); return 1; }
    GUnixFDList *fds = NULL;
    GVariant *r = g_dbus_connection_call_with_unix_fd_list_sync(bus, "org.kde.KWin", "/org/kde/KWin/EIS/RemoteDesktop",
        "org.kde.KWin.EIS.RemoteDesktop", "connectToEIS", g_variant_new("(i)", 63), NULL, G_DBUS_CALL_FLAGS_NONE, -1,
        NULL, &fds, NULL, &err);
    if (!r) { fprintf(stderr, "connectToEIS: %s\n", err->message); return 1; }
    gint32 handle, cookie;
    g_variant_get(r, "(hi)", &handle, &cookie);
    int fd = g_unix_fd_list_get(fds, handle, NULL);
    ei = ei_new_sender(NULL);
    ei_configure_name(ei, "wm-ei");
    if (ei_setup_backend_fd(ei, fd) != 0) { fprintf(stderr, "ei setup failed\n"); return 1; }
    for (int i = 0; i < 50 && !(pointer && keyboard); i++) dispatch(100);
    if (!pointer) { fprintf(stderr, "no pointer device\n"); return 1; }
    char line[256];
    while (fgets(line, sizeof line, stdin)) {
        double x, y; int code = 272;
        if (sscanf(line, "move %lf %lf", &x, &y) == 2) {
            ei_device_pointer_motion_absolute(pointer, x, y); ei_device_frame(pointer, ei_now(ei));
        } else if (sscanf(line, "down %d", &code) >= 0 && !strncmp(line, "down", 4)) {
            ei_device_button_button(pointer, code, true); ei_device_frame(pointer, ei_now(ei));
        } else if (!strncmp(line, "up", 2)) {
            sscanf(line, "up %d", &code);
            ei_device_button_button(pointer, code, false); ei_device_frame(pointer, ei_now(ei));
        } else if (!strncmp(line, "click", 5)) {
            sscanf(line, "click %d", &code);
            ei_device_button_button(pointer, code, true); ei_device_frame(pointer, ei_now(ei)); dispatch(60);
            ei_device_button_button(pointer, code, false); ei_device_frame(pointer, ei_now(ei));
        } else if (sscanf(line, "keydown %d", &code) == 1 && keyboard) {
            ei_device_keyboard_key(keyboard, code, true); ei_device_frame(keyboard, ei_now(ei));
        } else if (sscanf(line, "keyup %d", &code) == 1 && keyboard) {
            ei_device_keyboard_key(keyboard, code, false); ei_device_frame(keyboard, ei_now(ei));
        } else if (sscanf(line, "key %d", &code) == 1 && keyboard) {
            ei_device_keyboard_key(keyboard, code, true); ei_device_frame(keyboard, ei_now(ei)); dispatch(40);
            ei_device_keyboard_key(keyboard, code, false); ei_device_frame(keyboard, ei_now(ei));
        } else if (sscanf(line, "scroll %lf", &y) == 1) {
            ei_device_scroll_discrete(pointer, 0, (int)(y * 120)); ei_device_frame(pointer, ei_now(ei));
        } else if (sscanf(line, "wait %d", &code) == 1) {
            dispatch(code);
            continue;
        }
        dispatch(30);
        printf("ok\n"); fflush(stdout);
    }
    return 0;
}
