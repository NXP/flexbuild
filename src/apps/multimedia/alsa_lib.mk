# Copyright 2021-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# alsa-lib is a library to interface with ALSA (Advanced Linux Sound Architecture)
# in the Linux kernel and virtual devices using a plugin system.


$(eval $(call pkg_dirs,alsa_lib,apps/multimedia))

alsa_lib:
	@$(call download_repo,alsa_lib,apps/multimedia)
	 $(call patch_apply,alsa_lib,apps/multimedia)
	 $(call pkg_make_sysroot,alsa_lib)
	 $(call pkg_prepare_build,alsa_lib)
	 $(call fbprint_b,"alsa_lib")
	 cd $(alsa_lib_S)
	 sed -i 's|=Versions|=$(srcdir)/Versions|g' src/topology/Makefile.am
	 export LD_LIBRARY_PATH=$(alsa_lib_PKGROOT)/usr/lib:$(alsa_lib_SYSROOT)/usr/lib:$(alsa_lib_SYSROOT)/usr/lib/aarch64-linux-gnu
	 export PKG_CONFIG_PATH=$(alsa_lib_PKGROOT)/usr/lib/pkgconfig:$(alsa_lib_SYSROOT)/usr/lib/pkgconfig
	 libtoolize --force --copy --automake && aclocal
	 autoheader && automake --foreign --copy --add-missing $(LOG_MUTE) && autoconf $(LOG_MUTE)
	 export CFLAGS="-fPIC -g -O2"
	 ./configure --host=aarch64 CC=aarch64-linux-gnu-gcc $(LOG_MUTE)
	 $(MAKE) install DESTDIR=$(alsa_lib_PKGROOT) $(LOG_MUTE)
	 $(call fbprint_d,"alsa_lib")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/alsa_lib/debian. Requires 'make alsa_lib' to have
# populated the recipe pkgroot first.
alsa_lib_deb: alsa_lib
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/alsa_lib
