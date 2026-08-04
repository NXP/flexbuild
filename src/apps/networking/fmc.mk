# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# FMC (Frame Manager Configuration) tool is a software package for DPAA on QorIQ/Layerscape platform

# depend on libtclap-dev for tclap/CmdLine.h
#
# Yocto-like build. DEPENDS: fmlib. Builds against a PRIVATE recipe-sysroot =
# base sysroot + dependency pkgroots and installs only into its own pkgroot
# (Yocto ${D}). The base sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,fmc,apps/networking))

fmc: fmlib
	@$(call download_repo,fmc,apps/networking)
	 $(call patch_apply,fmc,apps/networking)
	 $(call download_repo,eth_config,apps/networking)
	 $(call patch_apply,eth_config,apps/networking)
	 $(call fbprint_b,"fmc")
	 $(call pkg_make_sysroot,fmc,fmlib)
	 $(call pkg_prepare_build,fmc)
	 if [ ! -d $(fmc_PKGROOT)/etc/fmc/config ]; then
	     mkdir -p $(fmc_PKGROOT)/etc/fmc/config
	     cp -af $(NETDIR)/eth_config/private $(NETDIR)/eth_config/shared_mac $(fmc_PKGROOT)/etc/fmc/config
	 fi
	 xmlhdr=$(fmc_SYSROOT)/usr/include/libxml2
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(fmc_SYSROOT)"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(fmc_SYSROOT)"
	 export LDFLAGS="-L$(fmc_SYSROOT)/usr/lib -L$(fmc_SYSROOT)/usr/lib/aarch64-linux-gnu"
	 export CFLAGS="-Wno-write-strings -fpermissive -I$(fmc_SYSROOT)/usr/include/aarch64-linux-gnu -I$(fmlib_S)/include/fmd \
		-I$(fmlib_S)/include/fmd/Peripherals -I$(fmlib_S)/include/fmd/integrations"
	 cd $(fmc_S)
	 $(MAKE) -C source \
	 	 FMD_USPACE_HEADER_PATH=$(KERNEL_PATH)/include/uapi/linux/fmd \
		 FMLIB_HEADER_PATH=$(fmlib_S)/include \
		 LIBXML2_HEADER_PATH=$$xmlhdr \
		 FMD_USPACE_LIB_PATH=$(fmc_SYSROOT)/usr/lib \
		 TCLAP_HEADER_PATH=$(fmc_SYSROOT)/usr/include \
		 CXX="$(CROSS_COMPILE)g++ --sysroot=$(fmc_SYSROOT)" \
		 CC="$(CROSS_COMPILE)gcc --sysroot=$(fmc_SYSROOT)" $(LOG_MUTE)
	 install -d $(fmc_PKGROOT)/usr/local/bin
	 install -m 755 source/fmc $(fmc_PKGROOT)/usr/local/bin/fmc
	 install -d $(fmc_PKGROOT)/etc/fmc/config
	 install -m 644 etc/fmc/config/hxs_pdl_v3.xml $(fmc_PKGROOT)/etc/fmc/config
	 install -m 644 etc/fmc/config/netpcd.xsd $(fmc_PKGROOT)/etc/fmc/config
	 install -d $(fmc_PKGROOT)/usr/local/include/fmc
	 install source/fmc.h $(fmc_PKGROOT)/usr/local/include/fmc
	 install -d $(fmc_PKGROOT)/usr/local/lib/aarch64-linux-gnu
	 install source/libfmc.a $(fmc_PKGROOT)/usr/local/lib/aarch64-linux-gnu
	 install -d $(fmc_PKGROOT)/usr/local/fmc/
	 install -m 755 $(FBDIR)/src/system/init-ls104xa $(fmc_PKGROOT)/usr/local/fmc
	 install -d $(fmc_PKGROOT)/usr/lib/systemd/system/
	 install -d $(fmc_PKGROOT)/etc/systemd/system/multi-user.target.wants/
	 install -m 644 $(FBDIR)/src/system/fmc.service $(fmc_PKGROOT)/usr/lib/systemd/system/
	 ln -sf /usr/lib/systemd/system/fmc.service $(fmc_PKGROOT)/etc/systemd/system/multi-user.target.wants/fmc.service
	 $(call fbprint_d,"fmc")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/networking/fmc/debian. Requires 'make fmc' to have
# populated the recipe pkgroot first.
fmc_deb: fmc
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/networking/fmc
