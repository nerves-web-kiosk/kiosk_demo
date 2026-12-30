// SPDX-FileCopyrightText: None
// SPDX-License-Identifier: CC0-1.0

// Works around a bug in WPEBackend-fdo 1.16.1, the library that connects WebKit's
// web processes to Cog. It's loaded into Cog with LD_PRELOAD.
//
// The library offers version 4 of the linux-dmabuf protocol, but its
// get_surface_feedback function is empty. Mesa calls it for every surface and later
// destroys the object it asked for. The object was never created, so that's a protocol
// error and the web process is disconnected. The next page that WebKit shows in that
// process crashes it with "Failed to bind wl_compositor".
//
// This replaces the empty function with one that sends the default feedback, as the
// proposed fix does: https://github.com/Igalia/WPEBackend-fdo/pull/208
//
// Remove this file, the Makefile, the :elixir_make compiler and browser_fix/0 in
// KioskDemo.KioskSupervisor when the Nerves systems include a fixed WPEBackend-fdo.

#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct wl_client;
struct wl_resource;

typedef void (*destroy_func_t)(struct wl_resource *);
typedef void (*set_implementation_func_t)(struct wl_resource *, const void *, void *,
                                          destroy_func_t);
typedef const char *(*get_class_func_t)(struct wl_resource *);

// Same layout as the struct that wayland-scanner generates for version 4
struct dmabuf_interface {
    void (*destroy)(struct wl_client *, struct wl_resource *);
    void (*create_params)(struct wl_client *, struct wl_resource *, uint32_t);
    void (*get_default_feedback)(struct wl_client *, struct wl_resource *, uint32_t);
    void (*get_surface_feedback)(struct wl_client *, struct wl_resource *, uint32_t,
                                 struct wl_resource *);
};

static const struct dmabuf_interface *original;
static struct dmabuf_interface fixed;

static void get_surface_feedback(struct wl_client *client, struct wl_resource *dmabuf,
                                 uint32_t id, struct wl_resource *surface)
{
    (void) surface;
    original->get_default_feedback(client, dmabuf, id);
}

// Look functions up at run time, because this is also loaded into programs that don't
// use Wayland, such as the muontrap wrapper.
static void *wayland_function(const char *name)
{
    void *library = dlopen("libwayland-server.so.0", RTLD_LAZY);
    void *function = library ? dlsym(library, name) : NULL;

    if (!function) {
        fprintf(stderr, "wpe_dmabuf_fix: can't find %s\n", name);
        abort();
    }
    return function;
}

// Called instead of the function with the same name in libwayland-server
__attribute__((visibility("default"))) void
wl_resource_set_implementation(struct wl_resource *resource, const void *implementation,
                               void *data, destroy_func_t destroy)
{
    static set_implementation_func_t set_implementation;
    static get_class_func_t get_class;

    if (!set_implementation) {
        get_class = (get_class_func_t) wayland_function("wl_resource_get_class");
        set_implementation =
            (set_implementation_func_t) wayland_function("wl_resource_set_implementation");
    }

    if (implementation && (!original || original == implementation) &&
        strcmp(get_class(resource), "zwp_linux_dmabuf_v1") == 0) {
        original = implementation;
        fixed = *original;
        fixed.get_surface_feedback = get_surface_feedback;
        implementation = &fixed;
    }

    set_implementation(resource, implementation, data, destroy);
}
