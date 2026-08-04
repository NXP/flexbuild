# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# depends on libnl-3-dev
#
# Yocto-like build. No package dependencies from this tree; builds against the
# read-only base sysroot and installs only into its own pkgroot (Yocto ${D}).
# The base sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,tsntool,apps/networking))

tsntool:
	 @$(call download_repo,tsntool,apps/networking)
	 $(call patch_apply,tsntool,apps/networking)
	 $(call fbprint_b,"tsntool")
	 $(call pkg_make_sysroot,tsntool)
	 $(call pkg_prepare_build,tsntool)
	 if [ ! -f $(tsntool_SYSROOT)/lib/aarch64-linux-gnu/libnl-genl-3.so -a ! -f $(tsntool_SYSROOT)/usr/lib/libnl-genl-3.so ]; then
	     echo missing libnl-genl-3.so in $(tsntool_SYSROOT) && exit 1
	 fi
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(tsntool_SYSROOT)"
	 export CFLAGS="-I$(tsntool_SYSROOT)/usr/include -I$(tsntool_SYSROOT)/usr/include/libnl3 -I$(tsntool_SYSROOT)/usr/include/aarch64-linux-gnu"
	 export LDFLAGS="-lcjson -lnl-3 -lnl-genl-3 -L$(tsntool_SYSROOT)/usr/lib/aarch64-linux-gnu \
	                 -L$(tsntool_SYSROOT)/usr/lib -L$(tsntool_SYSROOT)/usr/lib/aarch64-linux-gnu"
	 cd $(tsntool_S)
	 mkdir -p include/linux
	 cp -f $(KERNEL_PATH)/include/uapi/linux/tsn.h include/linux
	 $(MAKE) clean $(LOG_MUTE)
	 $(MAKE) $(LOG_MUTE)
	 install -d $(tsntool_PKGROOT)/usr/local/bin && install -d $(tsntool_PKGROOT)/usr/lib
	 install -m 755 tsntool $(tsntool_PKGROOT)/usr/local/bin/tsntool
	 install -m 755 libtsn.so $(tsntool_PKGROOT)/usr/lib/libtsn.so
	 $(call fbprint_d,"tsntool")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/networking/tsntool/debian. Requires 'make tsntool' to have
# populated the recipe pkgroot first.
tsntool_deb: tsntool
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/networking/tsntool
