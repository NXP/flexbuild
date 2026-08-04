# Copyright 2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# NXP i.MX Security Middleware Library
#
# Yocto-like out-of-tree build. DEPENDS: optee_client, optee_os. Builds against
# a PRIVATE recipe-sysroot = base sysroot + dependency pkgroots and installs
# only into its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

$(eval $(call pkg_dirs,imx_smw,apps/security))

imx_smw: optee_client optee_os
	@$(call download_repo,imx_smw,apps/security)
	 $(call patch_apply,imx_smw,apps/security)
	 $(call fbprint_b,"imx_smw")
	 $(call pkg_make_sysroot,imx_smw,optee_client optee_os)
	 $(call pkg_prepare_build,imx_smw)
	 cd $(imx_smw_S)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(imx_smw_SYSROOT)"
	 cmake  -S $(imx_smw_S) \
		-B $(imx_smw_B) \
		-DCMAKE_BUILD_TYPE=release \
		-DCMAKE_INSTALL_LIBDIR=lib \
		-DCMAKE_INSTALL_SYSCONFDIR=/etc \
		-DTA_DEV_KIT_ROOT=$(optee_os_S)/out/arm-plat-imx/export-ta_arm64 \
		-DTA_DEV_KIT_INCLUDE_DIR=$(optee_os_S)/out/arm-plat-imx/export-ta_arm64/include \
		-DTA_DEV_KIT_MK_DIR=$(optee_os_S)/out/arm-plat-imx/export-ta_arm64/mk \
		-DTA_HOST_INCLUDE_DIR=$(optee_os_S)/out/arm-plat-imx/export-ta_arm64/host_include \
		-DTEEC_ROOT=$(imx_smw_SYSROOT) \
		-DJSONC_ROOT=$(imx_smw_SYSROOT)/usr \
		-DJSONC_INCLUDE_DIR=$(imx_smw_SYSROOT)/usr/include/json-c \
		-DSQLite3_INCLUDE_DIR=$(imx_smw_SYSROOT)/usr/include \
		-DSQLite3_LIBRARY=$(imx_smw_SYSROOT)/usr/lib/aarch64-linux-gnu/libsqlite3.so \
		-DTEEC_INCLUDE_DIR=$(imx_smw_SYSROOT)/usr/include \
		-DTEEC_LIBRARY=$(imx_smw_SYSROOT)/usr/lib/libteec.so \
		-DTEE_TA_DESTDIR=/usr/lib $(LOG_MUTE)
	 # Keep -j1: the OPTEE TA sub-build is driven by CMake add_custom_target
	 # rules (core/subsystems/tee/{lib_ta,ta}) that shell out to a recursive
	 # 'make -C ...'. These custom targets both hang off nxp_smw via
	 # add_dependencies() and consume configure_file-generated headers
	 # (info.h / operations.h / subsystems.h) plus a shared LIB_DIR/INCLUDE_DIR,
	 # but declare no ordering against the header generation or against each
	 # other. Under 'cmake --build -j' the recursive TA make can start before
	 # those headers exist (and the inner make does not share the outer GNU
	 # make jobserver), which races and breaks the build. Serialising with -j1
	 # is the safe fix until the upstream CMake dependency graph is corrected.
	 cmake --build $(imx_smw_B) -j1 --target all $(LOG_MUTE)
	 DESTDIR=$(imx_smw_PKGROOT) cmake --install $(imx_smw_B) --prefix /usr $(LOG_MUTE)
	 $(call fbprint_d,"imx_smw")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/security/imx_smw/debian. Requires 'make imx_smw' to have
# populated the recipe pkgroot first.
imx_smw_deb: imx_smw
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/security/imx_smw
