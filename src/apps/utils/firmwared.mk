# Copyright 2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# The Linux Firmware Loader Daemon monitors the kernel for firmware requests and uploads the firmware blobs it has via the sysfs interface
# https://github.com/teg/firmwared

# DEPENDS: glib-2.0 systemd

# needed to load camera ap1302.fw for imx93evk
#
# Yocto-like out-of-tree build. No package dependencies from this tree; builds
# against the read-only base sysroot and installs only into its own pkgroot
# (Yocto ${D}). The base sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,firmwared,apps/utils))

firmwared:
	@$(call download_repo,firmwared,apps/utils)
	 $(call patch_apply,firmwared,apps/utils)
	 $(call fbprint_b,"firmwared")
	 $(call pkg_make_sysroot,firmwared)
	 $(call pkg_prepare_build,firmwared)
	 cd $(firmwared_S)
	 export CROSS=$(CROSS_COMPILE)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(firmwared_SYSROOT)  \
		 -march=armv8-a+crc+crypto -mbranch-protection=standard -O2 \
		 -fstack-protector-strong -D_FORTIFY_SOURCE=2 -Wformat \
		 -Wformat-security -Werror=format-security -Wno-error=maybe-uninitialized"
	 export CFLAGS="-I$(firmwared_SYSROOT)/usr/include/libdrm -I$(firmwared_SYSROOT)/usr/include"
	 export LDFLAGS="-L$(firmwared_SYSROOT)/usr/lib/aarch64-linux-gnu"
	 ./autogen.sh --prefix=/usr --host=aarch64-linux-gnu $(LOG_MUTE)
	 ./configure CC="$(CROSS_COMPILE)gcc --sysroot=$(firmwared_SYSROOT)" \
	 	--host=aarch64-linux-gnu \
		--prefix=/usr \
		--disable-silent-rules \
		--with-libtool-sysroot=$(firmwared_SYSROOT) $(LOG_MUTE)
	 $(MAKE) $(LOG_MUTE)
	 DESTDIR=$(firmwared_PKGROOT) $(MAKE) install $(LOG_MUTE)
	 mkdir -p $(firmwared_PKGROOT)/usr/lib/systemd/system $(firmwared_PKGROOT)/etc/systemd/system/multi-user.target.wants
	 install -m 0644 $(FBDIR)/src/system/firmwared.service $(firmwared_PKGROOT)/usr/lib/systemd/system/
	 ln -sf /usr/lib/systemd/system/firmwared.service $(firmwared_PKGROOT)/etc/systemd/system/multi-user.target.wants/firmwared.service
	 $(call fbprint_d,"firmwared")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/utils/firmwared/debian. Requires 'make firmwared' to have
# populated the recipe pkgroot first.
firmwared_deb: firmwared
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/utils/firmwared
