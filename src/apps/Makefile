
#
# Copyright 2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
#
# SDK Application Components
#


# ============================================================================
# Main apps target - aggregate all enabled modules
# ============================================================================



GRAPHICSDIR = $(PKGDIR)/apps/graphics
MMDIR = $(PKGDIR)/apps/multimedia
NETDIR = $(PKGDIR)/apps/networking
SECDIR = $(PKGDIR)/apps/security
UTILSDIR = $(PKGDIR)/apps/utils
MLDIR = $(PKGDIR)/apps/ml
GPDIR = $(PKGDIR)/apps/gopoint
ROBOTDIR = $(PKGDIR)/apps/robotics


include src/apps/graphics/Makefile
include src/apps/multimedia/Makefile
include src/apps/networking/Makefile
include src/apps/ml/Makefile
include src/apps/gopoint/Makefile
include src/apps/security/Makefile
include src/apps/utils/Makefile
include src/apps/robotics/Makefile

ALL_APPS := $(APPS_GFX) $(APPS_MM) $(APPS_GP) $(APPS_UTILS) $(APPS_ML) $(APPS_SEC) $(APPS_NET) $(APPS_ROTOTICS)
ALL_MODULES := $(GP_MODULES) $(GFX_MODULES) $(ML_MODULES) $(MM_MODULES) $(NET_MODULES) $(ROBOTICS_MODULES) $(SEC_MODULES) $(UTILS_MODULES)

# Kernel headers, kernel Image and the rootfs are "must-exist" preconditions
# for building any app; they are NOT inputs that should force an app to
# rebuild. Declaring them as order-only prerequisites (after the '|') means
# make will build them only if they are missing, and will NOT re-run
# linux-headers / linux / rfs every time an app (e.g. libdrm) is built.
$(ALL_APPS): | $(KHEADER_FILE) $(KERNEL_IMAGE) $(RFS_FILE)

.PHONY: apps
apps: multimedia graphics networking security ml gopoint utils robotics
	@$(call fbprint_d,"apps components")

# ============================================================================
# Debian packaging targets
# ============================================================================
#
# Each recipe with a hand-authored or generated control dir under
# src/apps/<group>/<recipe>/debian can be packaged into a runtime .deb via
# tools/build_deb.sh. Two entry points are provided:
#
#   make <recipe>_deb   - package a single recipe (e.g. make weston_deb).
#   make packapps       - package every recipe that has a debian/ control dir
#                         and a populated pkgroot (missing pkgroots are skipped).
#
# The recipe pkgroot ($(FBOUTDIR)/pkgroot/<recipe>) must already exist, i.e.
# build the recipe (make <recipe>) before packaging it.

# All recipe directories that carry a debian/ control dir.
APPS_DEB_CTRL_DIRS := $(patsubst %/debian/control,%,\
    $(wildcard $(FBDIR)/src/apps/*/*/debian/control))

# The set of recipes enabled via Kconfig (CONFIG_*). ALL_APPS is the union of
# the per-group APPS_*-y lists, i.e. only the modules the current .config
# actually turns on. packapps packages just these enabled recipes rather than
# every recipe that happens to ship a debian/ control dir.
APPS_DEB_ENABLED := $(sort $(ALL_APPS))

# Generic per-recipe packaging rule: make <recipe>_deb.
# Only recipes enabled via Kconfig (CONFIG_*) may be packaged; a recipe that is
# not part of APPS_DEB_ENABLED (e.g. imx_pxp_g2d on a platform where it is not
# selected) is rejected instead of being built.
%_deb:
	@enabled=""; \
	for r in $(APPS_DEB_ENABLED); do \
	    if [ "$$r" = "$*" ]; then enabled=1; break; fi; \
	done; \
	if [ -z "$$enabled" ]; then \
	    echo "ERROR: recipe '$*' is not enabled in the current config" >&2; \
	    echo "       enable CONFIG_* for '$*' before packaging it" >&2; \
	    exit 1; \
	fi; \
	ctrl_dir=""; \
	for d in $(APPS_DEB_CTRL_DIRS); do \
	    if [ "$$(basename $$d)" = "$*" ]; then ctrl_dir="$$d"; break; fi; \
	done; \
	if [ -z "$$ctrl_dir" ]; then \
	    echo "ERROR: no debian/ control dir found for recipe '$*'" >&2; \
	    echo "       expected src/apps/<group>/$*/debian/control" >&2; \
	    exit 1; \
	fi; \
	bash $(FBDIR)/tools/build_deb.sh "$$ctrl_dir"

.PHONY: packapp packapps
packapp packapps apps_deb:
	@$(call fbprint_b,"packapps")
	@echo "==> cleaning old debian packages in $(DEBDIR)"
	@rm -rf $(DEBDIR)/*
	@for recipe in $(APPS_DEB_ENABLED); do \
	    ctrl_dir=""; \
	    for d in $(APPS_DEB_CTRL_DIRS); do \
	        if [ "$$(basename $$d)" = "$$recipe" ]; then ctrl_dir="$$d"; break; fi; \
	    done; \
	    if [ -z "$$ctrl_dir" ]; then \
# 	        echo "==> skip $$recipe (no debian/ control dir)"; \
	        continue; \
	    fi; \
	    if [ ! -d "$(FBOUTDIR)/pkgroot/$$recipe" ]; then \
	        echo "==> skip $$recipe (no pkgroot; build it first)"; \
	        continue; \
	    fi; \
	    echo "==> packaging $$recipe"; \
	    $(MAKE) --no-print-directory -o "$$recipe" "$${recipe}_deb" || \
	        echo "    WARNING: packaging failed for $$recipe"; \
	done
	@$(call fbprint_d,"packapps")
