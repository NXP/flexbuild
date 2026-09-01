#
# Copyright 2017-2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
#
# SDK linux kernel and modules components


DTBSTR := $(if $(filter y,$(CONFIG_PLATFORM_IMX)),imx*.dtb,fsl*.dtb)

LINUX_MODULES := \
    cryptodev_linux \
    isp_vvcam_module \
    nxp_wlan_bt \
    mdio_proxy_module \
    uiodma_module

# ============================================================================
# Conditionally include enabled modules based on Kconfig
# ============================================================================
LINUX_MODULES-y :=

# Add modules based on CONFIG_* settings
LINUX_MODULES-$(CONFIG_CRYPTODEV_LINUX)   += cryptodev_linux
LINUX_MODULES-$(CONFIG_ISP_VVCAM_MODULE)  += isp_vvcam_module
LINUX_MODULES-$(CONFIG_NXP_WLAN_BT)       += nxp_wlan_bt
LINUX_MODULES-$(CONFIG_MDIO_PROXY_MODULE) += mdio_proxy_module
LINUX_MODULES-$(CONFIG_UIODMA_MODULE)     += uiodma_module

$(foreach m,$(LINUX_MODULES-y), \
    $(eval include $(FBDIR)/src/linux/$(m).mk))

include $(FBDIR)/src/linux/linux.mk

.PHONY: linux-modules
linux-modules: $(LINUX_MODULES-y)
	@$(call fbprint_d,"linux-modules")

# ============================================================================
# Debian packaging target for kernel modules
# ============================================================================
#
# LINUX_MODULES_DEBDIR is the dedicated output directory for all kernel-module
# .deb packages produced here. Keeping it separate from the apps DEBDIR means
# 'make packapps' (which wipes its own DEBDIR) never touches the kernel-module
# packages, and vice versa. The directory is passed to build_deb.sh via the
# DEBDIR environment variable (not a positional argument), so there is no risk
# of positional-argument misalignment if the platform tag is empty.
LINUX_MODULES_DEBDIR := $(FBOUTDIR)/linux/modules

# The set of module recipes to package: every enabled out-of-tree module
# (LINUX_MODULES-y) plus the in-tree "kmod" recipe. Each recipe carries its own
# debian/ control dir under src/linux/<recipe>/debian.
LINUX_MODULES_DEB_RECIPES := kmod $(LINUX_MODULES-y)

# Package all enabled kernel modules (out-of-tree modules and the in-tree kmod
# recipe) into Debian .deb packages, mirroring the src/apps packapps model. All
# .deb are written to $(LINUX_MODULES_DEBDIR). Each recipe pkgroot must already
# exist (built via 'make linux' for kmod, or 'make <module>' for the rest);
# recipes without a populated pkgroot are skipped.
.PHONY: linux-modules_deb
linux-modules_deb: linux-modules $(KERNEL_IMAGE)
	@$(call fbprint_b,"linux-modules_deb")
	@echo "==> cleaning old kernel-module debian packages in $(LINUX_MODULES_DEBDIR)"
	@rm -rf $(LINUX_MODULES_DEBDIR)/*
	@mkdir -p $(LINUX_MODULES_DEBDIR)
	@for recipe in $(LINUX_MODULES_DEB_RECIPES); do \
	    ctrl_dir="$(FBDIR)/src/linux/$$recipe"; \
	    if [ ! -f "$$ctrl_dir/debian/control" ]; then \
	        echo "==> skip $$recipe (no debian/ control dir)"; \
	        continue; \
	    fi; \
	    if [ ! -d "$(FBOUTDIR)/pkgroot/$$recipe" ]; then \
	        echo "==> skip $$recipe (no pkgroot; build it first)"; \
	        continue; \
	    fi; \
	    if [ "$$recipe" = "kmod" ]; then \
	        if [ ! -d "$(kmod_PKGROOT)/lib/modules" ]; then \
	            echo "==> skip kmod ($(kmod_PKGROOT)/lib/modules not found; run 'make linux' first)"; \
	            continue; \
	        fi; \
	        for d in $(kmod_PKGROOT)/lib/modules/*; do \
	            rm -f "$$d/build" "$$d/source"; \
	        done; \
	    fi; \
	    echo "==> packaging $$recipe"; \
	    DEBDIR="$(LINUX_MODULES_DEBDIR)" bash $(FBDIR)/tools/build_deb.sh "$$ctrl_dir" "$(socfamily)" || \
	        echo "    WARNING: build_deb failed for $$recipe"; \
	done
	@$(call fbprint_d,"linux-modules_deb in: $(LINUX_MODULES_DEBDIR)")
