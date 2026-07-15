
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

.PHONY: prepare-app-dirs
prepare-app-dirs:
	@mkdir -p $(DESTDIR)/{etc,opt} 2>/dev/null || true
	@mkdir -p $(DESTDIR)/usr/{lib,bin,include} 2>/dev/null || true
	@mkdir -p $(DESTDIR)/usr/local/{lib,bin,include} 2>/dev/null || true

ALL_APPS := $(APPS_GFX) $(APPS_MM) $(APPS_GP) $(APPS_UTILS) $(APPS_ML) $(APPS_SEC) $(APPS_NET) $(APPS_ROTOTICS)
ALL_MODULES := $(GP_MODULES) $(GFX_MODULES) $(ML_MODULES) $(MM_MODULES) $(NET_MODULES) $(ROBOTICS_MODULES) $(SEC_MODULES) $(UTILS_MODULES)

# Kernel headers, kernel Image and the rootfs are "must-exist" preconditions
# for building any app; they are NOT inputs that should force an app to
# rebuild. Declaring them as order-only prerequisites (after the '|') means
# make will build them only if they are missing, and will NOT re-run
# linux-headers / linux / rfs every time an app (e.g. libdrm) is built.
$(ALL_APPS): | $(KHEADER_FILE) $(KERNEL_IMAGE) $(RFS_FILE) prepare-app-dirs

.PHONY: apps
apps: multimedia graphics networking security ml gopoint utils robotics
	@$(call fbprint_d,"apps components")
