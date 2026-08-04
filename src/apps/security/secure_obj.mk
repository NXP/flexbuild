# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# libssl-dev for opensslconf.h
#
# Yocto-like build. DEPENDS: optee_os, optee_client, openssl. Builds against a
# PRIVATE recipe-sysroot = base sysroot + dependency pkgroots and installs only
# into its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

$(eval $(call pkg_dirs,secure_obj,apps/security))

secure_obj: optee_os optee_client openssl
	@$(call download_repo,secure_obj,apps/security)
	 $(call patch_apply,secure_obj,apps/security)
	 $(call fbprint_b,"secure_obj")
	 if [ "$(CONFIG_OPTEE)" != "y" ]; then
	     $(call fbprint_d,"secure_obj"); exit 0
	 fi
	 $(call pkg_make_sysroot,secure_obj,optee_os optee_client openssl)
	 $(call pkg_prepare_build,secure_obj)
	 kerneloutdir=$(KERNEL_OUTPUT_PATH)/$(KERNEL_BRANCH)
	 mkdir -p $(secure_obj_PKGROOT)/usr/lib
	 if [ $(SOCFAMILY) = "IMX" ]; then
		 socfamily=imx
	 else
		 socfamily=ls
	 fi
	 cd $(secure_obj_S)
	 export CC="$(CROSS_COMPILE)gcc -Wno-deprecated-declarations --sysroot=$(secure_obj_SYSROOT)"
	 export LD="$(CROSS_COMPILE)ld --sysroot=$(secure_obj_SYSROOT)"
	 export AR="$(CROSS_COMPILE)ar"
	 export DESTDIR=$(secure_obj_PKGROOT)/usr/local
	 export TA_DEV_KIT_DIR=$(optee_os_S)/out/arm-plat-"$$socfamily"/export-ta_arm64
	 export OPTEE_CLIENT_EXPORT=$(secure_obj_SYSROOT)/usr
	 export KERNEL_SRC=$(KERNEL_PATH)
	 export KERNEL_BUILD=$$kerneloutdir
	 export INSTALL_MOD_PATH=$(secure_obj_PKGROOT)/usr
	 export SECURE_STORAGE_PATH=$(secure_obj_S)/secure_storage_ta/ta
	 export OPENSSL_PATH=$(openssl_S)
	 mkdir -p $(secure_obj_PKGROOT)/usr/local/secure_obj/$(KERNEL_BRANCH)
	 mkdir -p $(secure_obj_PKGROOT)/usr/lib/aarch64-linux-gnu/openssl-1.0.0/engines
	 mkdir -p $(secure_obj_PKGROOT)/usr/lib/optee_armtz
	 mkdir -p $(secure_obj_PKGROOT)/usr/local/lib $(secure_obj_PKGROOT)/usr/local/bin $(secure_obj_PKGROOT)/usr/local/include
	 MAKEFLAGS=-j1 ./compile.sh $(LOG_MUTE)
	 cp -f images/libeng_secure_obj.so $(secure_obj_PKGROOT)/usr/lib/aarch64-linux-gnu/openssl-1.0.0/engines
	 cp -f images/*.ta $(secure_obj_PKGROOT)/usr/lib/optee_armtz
	 cp -f images/*.so $(secure_obj_PKGROOT)/usr/local/lib
	 cp -f images/{*_app,mp_verify} $(secure_obj_PKGROOT)/usr/local/bin
	 cp -af securekey_lib/include/* $(secure_obj_PKGROOT)/usr/local/include
	 $(call fbprint_d,"secure_obj")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/security/secure_obj/debian. Requires 'make secure_obj' to have
# populated the recipe pkgroot first.
secure_obj_deb: secure_obj
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/security/secure_obj
