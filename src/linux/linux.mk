#
# Copyright 2017-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# The in-tree kernel modules are installed straight into the "kmod" recipe
# pkgroot (Yocto ${D}) so that kmod_deb can package them without any extra copy.
# Point KMODULE_DIR at that pkgroot; 'make linux' runs modules_install here.
$(eval $(call pkg_dirs,kmod,linux))
KMODULE_DIR := $(kmod_PKGROOT)


dl-kernel dl-linux:
	@$(call download_repo,linux,linux)
	$(call patch_apply,linux,linux)
	$(call fbprint_b,"linux with $(KERNEL_BRANCH)")
	mkdir -p $(KOUTDIR)/tmp
	for cfg in $(CONFIG_LINUX_EXTRA_CONFIG); do \
		if [ -f "$(FBDIR)/configs/linux/$$cfg" ]; then \
			cp -f "$(FBDIR)/configs/linux/$$cfg" $(KERNEL_PATH)/arch/arm64/configs/; \
		fi; \
	done
	$(call fbprint_n,"Total Config List = $(KERNEL_CFG) $(CONFIG_LINUX_EXTRA_CONFIG)")
	if [ ! -f $(KOUTDIR)/.config ]; then \
	    $(MAKE) $(KERNEL_CFG) $(CONFIG_LINUX_EXTRA_CONFIG) -C $(KERNEL_PATH) O=$(KOUTDIR) 1>/dev/null 2>&1
	fi
	$(call FB_OUT,kernel source: $(PKGDIR)/linux/linux)


kernel-menuconfig linux-menuconfig:
	@$(MAKE) dl-kernel
	$(MAKE) menuconfig -C $(KERNEL_PATH) O=$(KOUTDIR)
	$(call FB_OUT,The kernel configuration is complete. Please run 'make linux' to compile the kernel)

linux $(KERNEL_IMAGE):
	@$(MAKE) dl-kernel
	mkdir -p $(KTGT_DIR)
	[ ! -e $(FBOUTDIR)/linux/kernel ] && ln -sf linux $(FBOUTDIR)/linux/kernel || true
	$(MAKE) all -C $(KERNEL_PATH) O=$(KOUTDIR) $(LOG_MUTE)
	$(MAKE) zinstall INSTALL_PATH=$(KTGT_DIR) -C $(KERNEL_PATH) O=$(KOUTDIR) $(LOG_MUTE)
	cp -f $(KOUTDIR)/arch/arm64/boot/Image* $(KTGT_DIR)
	\
	$(MAKE) modules -C $(KERNEL_PATH) O=$(KOUTDIR) $(LOG_MUTE)
	mkdir -p $(KMODULE_DIR)
	$(MAKE) modules_install INSTALL_MOD_PATH=$(KMODULE_DIR) -C $(KERNEL_PATH) O=$(KOUTDIR) $(LOG_MUTE)
	krelease=$$(cat "$(KOUTDIR)/include/config/kernel.release" 2>/dev/null)
	rm -rf $(KMODULE_DIR)/lib/modules/"$$krelease"/build
	cp -f $(KOUTDIR)/arch/arm64/boot/dts/freescale/$(DTBSTR) $(KTGT_DIR)
	$(call fbprint_d,"linux $(KERNEL_BRANCH) in $(KTGT_DIR)")

# linux-headers - Yocto-like install into its own per-recipe pkgroot.
# The kheader recipe reuses the kernel source tree (S = $(PKGDIR)/linux/linux)
# but only installs the exported UAPI headers into its own pkgroot (Yocto ${D}).
# It does not cross-compile, so no recipe-sysroot is needed; it just uses its own
# dedicated build/pkgroot directories. See include/pkgbuild.mk.
$(eval $(call pkg_dirs,kheader,linux))
kheader_S := $(PKGDIR)/linux/linux

linux-headers $(KHEADER_FILE): $(KERNEL_IMAGE)
	@$(call download_repo,linux,linux)
	 $(call pkg_prepare_build,kheader)
	 mkdir -p $(kheader_PKGROOT)/usr
	 $(MAKE) headers_install INSTALL_HDR_PATH=$(kheader_PKGROOT)/usr -C $(KERNEL_PATH) O=$(KOUTDIR) $(LOG_MUTE)
	 $(call fbprint_d,"linux-headers")


# ------------------------------
# Build Debian kernel packages
# ------------------------------
linux-deb: $(KERNEL_IMAGE)
	@$(call fbprint_b,linux debian packages)
	mkdebian_file=$(PKGDIR)/linux/linux/scripts/package/mkdebian
	if [ -f $$mkdebian_file ]; then \
		sed -i '/^ libssl-dev:native,/ s/, libssl-dev.*/,/' $$mkdebian_file; \
	fi
	# Remove stale .deb from previous builds so only the packages produced by
	# this run are copied. bindeb-pkg auto-increments the Debian revision on
	# every build, and the old files are never cleaned by the kernel tree, so
	# without this the *.deb glob below would pick up every past revision.
	rm -f $(KERNEL_OUTPUT_PATH)/*.deb
	$(MAKE) bindeb-pkg -C $(KERNEL_PATH) O=$(KOUTDIR) $(LOG_MUTE)
	mkdir -p $(FBOUTDIR)/images
# 	cp -f $(KERNEL_OUTPUT_PATH)/*.deb $(FBOUTDIR)/images/
	for deb in $(KERNEL_OUTPUT_PATH)/*.deb; do \
		base=$$(basename "$$deb"); \
		pkgname=$${base%%_*}; \
		rest=$${base#*_}; \
		cp -f "$$deb" "$(FBOUTDIR)/images/$${pkgname}-$(socfamily)_$${rest}"; \
	done
	$(call fbprint_d,"linux-deb in: $(FBOUTDIR)/images")


# ------------------------------
# Package the in-tree kernel modules into a Debian .deb using the shared
# flexbuild packaging engine (tools/build_deb.sh). Because KMODULE_DIR is the
# kmod recipe pkgroot ($(kmod_PKGROOT)), 'make linux' already ran
# modules_install straight into the packaging directory, so there is no extra
# copy here. Control files live under src/linux/kmod/debian.
#
# Note: do NOT call pkg_prepare_build here - that would wipe the pkgroot the
# linux target just populated.
# ------------------------------
kmod_deb: $(KERNEL_IMAGE)
	@$(call fbprint_b,linux kernel-modules debian package)
	if [ ! -d "$(kmod_PKGROOT)/lib/modules" ]; then \
		$(call fbprint_e,"$(kmod_PKGROOT)/lib/modules not found; run 'make linux' first"); \
		exit 1; \
	fi
	# Drop the build/source symlinks that point back into the build tree; they
	# are useless (and dangling) on the target and would bloat the package.
	for d in $(kmod_PKGROOT)/lib/modules/*; do \
		rm -f "$$d/build" "$$d/source"; \
	done
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/linux/kmod $(socfamily)




