# Copyright 2017-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# Yocto-like build. DEPENDS: dpdk. Builds against a PRIVATE recipe-sysroot =
# base sysroot + dependency pkgroots and installs only into its own pkgroot
# (Yocto ${D}). The base sysroot is never modified. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,ovs_dpdk,apps/networking))

#ovs_dpdk:
ovs_dpdk: dpdk
	@$(call download_repo,ovs_dpdk,apps/networking)
	 $(call patch_apply,ovs_dpdk,apps/networking)
	 $(call fbprint_b,"ovs_dpdk")
	 $(call pkg_make_sysroot,ovs_dpdk,dpdk)
	 $(call pkg_prepare_build,ovs_dpdk)
	 cd $(ovs_dpdk_S)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(ovs_dpdk_SYSROOT)"
	 export PKG_CONFIG_SYSROOT_DIR=$(ovs_dpdk_SYSROOT)
	 export PKG_CONFIG_LIBDIR=$(ovs_dpdk_SYSROOT)/usr/lib/aarch64-linux-gnu/pkgconfig:$(ovs_dpdk_SYSROOT)/usr/lib/pkgconfig
	 export LDFLAGS="-L$(ovs_dpdk_SYSROOT)/usr/lib -L$(ovs_dpdk_SYSROOT)/lib/aarch64-linux-gnu"
	 # Compute LIBS at recipe runtime (not make-parse time): the libdpdk.pc in
	 # the recipe-sysroot only exists after pkg_make_sysroot has run above. A
	 # make-level shell function would evaluate pkg-config before the sysroot
	 # is populated, printing "Package libdpdk was not found" and leaving LIBS
	 # empty. Shell command substitution defers it until this line executes.
	 export LIBS="$$(pkg-config --libs libdpdk)"
	 export ovs_cv_groff=no
	 # boot.sh runs autoreconf, which must execute in the source tree (S) where
	 # configure.ac lives. It only generates configure/Makefile.in and does not
	 # write build artifacts, so S stays clean for an out-of-tree build.
	 ./boot.sh $(LOG_MUTE)
	 # Out-of-tree (VPATH) build: run configure and make from the dedicated
	 # build dir B, invoking the generated configure via its absolute path in S.
	 # This keeps the source tree pristine and matches the S/B separation set up
	 # by pkg_dirs in include/pkgbuild.mk.
	 cd $(ovs_dpdk_B)
	 # --sysconfdir=/etc: autotools defaults sysconfdir to $prefix/etc, which
	 # with --prefix=/usr puts bash_completion.d under /usr/etc. Set it to /etc
	 # so configuration files land in /etc as expected.
	 # delete --sysconfdir=/etc, because test script use /usr/etc/ to work.
	 $(ovs_dpdk_S)/configure --prefix=/usr \
	   --host=aarch64-linux-gnu \
	   --with-dpdk=static \
	   --disable-ssl \
	   --disable-libcapng $(LOG_MUTE)
	 $(MAKE) --no-print-directory CFLAGS='-g -Ofast' install DESTDIR=$(ovs_dpdk_PKGROOT) $(LOG_MUTE)
	 $(CROSS_COMPILE)strip $(ovs_dpdk_PKGROOT)/usr/sbin/{ovs-vswitchd,ovsdb-server}
	 $(call fbprint_d,"ovs_dpdk")


# Package the built runtime into a Debian .deb using the control dir under
# src/apps/networking/ovs_dpdk/debian. Requires 'make ovs_dpdk' to have
# populated the recipe pkgroot first.
ovs_dpdk_deb: ovs_dpdk
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/networking/ovs_dpdk
