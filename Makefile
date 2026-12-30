# SPDX-FileCopyrightText: None
# SPDX-License-Identifier: CC0-1.0

# Builds the browser workaround in c_src for a device. Mix runs this through
# elixir_make, and Nerves sets CC, CFLAGS and LDFLAGS for the target.
#
# Mix links _build/*/lib/kiosk_demo/priv to priv, which all targets share, so each
# target needs its own directory.

ifeq ($(MIX_TARGET),)
$(error MIX_TARGET isn't set. Run this with mix compile)
endif

OUT = priv/native/$(MIX_TARGET)
LIBRARY = $(OUT)/wpe_dmabuf_fix.so

all: $(LIBRARY)

$(LIBRARY): c_src/wpe_dmabuf_fix.c Makefile
	mkdir -p $(OUT)
	$(CC) $(CFLAGS) -std=gnu11 -Wall -Wextra -Werror -fPIC -fvisibility=hidden -shared $(LDFLAGS) -o $@ $< -ldl

clean:
	rm -rf $(OUT)

.PHONY: all clean
