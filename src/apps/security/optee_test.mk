# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# Yocto-like build. DEPENDS: optee_client, optee_os. Builds against a PRIVATE
# recipe-sysroot = base sysroot + dependency pkgroots and installs only into
# its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

$(eval $(call pkg_dirs,optee_test,apps/security))

optee_test: optee_client optee_os
	@$(call download_repo,optee_test,apps/security)
	 $(call patch_apply,optee_test,apps/security)
	 $(call fbprint_b,"optee_test")
	 $(call pkg_make_sysroot,optee_test,optee_client optee_os)
	 $(call pkg_prepare_build,optee_test)
	 if [ $(SOCFAMILY) = "IMX" ]; then
		socfamily=imx
	 else
		socfamily=ls
	 fi
	 cd $(optee_test_S)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(optee_test_SYSROOT)"
	 $(MAKE) CFG_ARM64=y OPTEE_CLIENT_EXPORT=$(optee_test_SYSROOT)/usr \
	         TA_DEV_KIT_DIR=$(optee_os_S)/out/arm-plat-"$$socfamily"/export-ta_arm64 $(LOG_MUTE)
	 mkdir -p $(optee_test_PKGROOT)/usr/lib/optee_armtz $(optee_test_PKGROOT)/usr/bin
	 cp -f $(optee_test_S)/out/ta/*/*.ta $(optee_test_PKGROOT)/usr/lib/optee_armtz
	 cp -f $(optee_test_S)/out/xtest/xtest $(optee_test_PKGROOT)/usr/bin
	 mkdir -p $(optee_test_PKGROOT)/usr/lib/tee-supplicant/plugins
	 cp -f $(optee_test_S)/out/supp_plugin/*.plugin $(optee_test_PKGROOT)/usr/lib/tee-supplicant/plugins/
	 $(call fbprint_d,"optee_test")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/security/optee_test/debian. Requires 'make optee_test' to have
# populated the recipe pkgroot first.
optee_test_deb: optee_test
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/security/optee_test
