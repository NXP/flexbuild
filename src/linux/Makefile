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
# The directory is machine-specific and exported so that every per-module
# '<recipe>_deb' target (each of which prefixes its build_deb.sh call with
# $(LINUX_MODULES_DEBDIR)) routes its .deb here regardless of how it is invoked.
LINUX_MODULES_DEBDIR := $(FBOUTDIR)/linux/modules/$(MACHINE)
export LINUX_MODULES_DEBDIR

# The set of module recipes to package: every enabled out-of-tree module
# (LINUX_MODULES-y) plus the in-tree "kmod" recipe. Each recipe carries its own
# debian/ control dir under src/linux/<recipe>/debian.
LINUX_MODULES_DEB_RECIPES := kmod $(LINUX_MODULES-y)

# Per-recipe '<recipe>_deb' targets are NOT defined here. Each module already
# ships its own '<recipe>_deb' target in its .mk (e.g. cryptodev_linux_deb in
# cryptodev_linux.mk, isp_vvcam_module_deb in isp_vvcam_module.mk, and kmod_deb
# in linux.mk). Redefining them here would only duplicate that logic and cause
# 'overriding recipe' conflicts. The aggregate target below simply reuses those
# existing targets via $(MAKE), exactly like src/apps packapps reuses '%_deb'.
# Each per-module '<recipe>_deb' target already prefixes its build_deb.sh call
# with DEBDIR="$(LINUX_MODULES_DEBDIR)", so both 'make <recipe>_deb' (standalone)
# and 'make linux-modules_deb' (aggregate) write to the same directory.

# Package all enabled kernel modules (out-of-tree modules and the in-tree kmod
# recipe) into Debian .deb packages, mirroring the src/apps packapps model. All
# .deb are written to $(LINUX_MODULES_DEBDIR). Each recipe pkgroot must already
# exist (built via 'make linux' for kmod, or 'make <module>' for the rest);
# recipes without a populated pkgroot are skipped. Each recipe is packaged by
# recursively invoking its own '<recipe>_deb' target so the standalone and
# aggregate paths cannot diverge.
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
	    echo "==> packaging $$recipe"; \
	    $(MAKE) --no-print-directory -o "$$recipe" "$${recipe}_deb" || \
	        echo "    WARNING: packaging failed for $$recipe"; \
	done
	@$(call fbprint_d,"linux-modules_deb in: $(LINUX_MODULES_DEBDIR)")
