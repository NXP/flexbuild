# Copyright 2021-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# i.MX VPU HANTRO V4L2 Daemon for IMX8MM, IMX8MP, IMX8MQ

# /usr/bin/vsidaemon
# for 8mm (845): -lhantro -lg1 -lhantro_h1
# for 8mq (850): -lhantro -lg1
# for 8mp (865): -lhantro -lg1 -lhantro_vc8000e

SOCLIST = IMX8MM IMX8MP

$(eval $(call pkg_dirs,imx_vpu_hantro_daemon,apps/multimedia))
imx_vpu_hantro_daemon_SYSROOT := $(PKG_WORK_DIR)/imx_vpu_hantro_daemon/recipe-sysroot

imx_vpu_hantro_daemon: imx_vpu_hantro imx_vpu_hantro_vc
	@$(call dl_by_wget,vpu_hantro_daemon_tar,imx_vpu_hantro_daemon.tar.gz)
	$(call pkg_make_sysroot,imx_vpu_hantro_daemon,imx_vpu_hantro imx_vpu_hantro_vc)
	$(call pkg_prepare_build,imx_vpu_hantro_daemon)
	cd $(MMDIR)
	if [ ! -d "$(imx_vpu_hantro_daemon_S)" ]; then
		mkdir -p "$(imx_vpu_hantro_daemon_S)"
		tar xf $(FBDIR)/dl/imx_vpu_hantro_daemon.tar.gz --strip-components=1 --wildcards -C $(imx_vpu_hantro_daemon_S)
	fi
	$(call fbprint_b,"imx_vpu_hantro_daemon")
	cd $(imx_vpu_hantro_daemon_S)
	sed -e 's|HANTRO_VC8000E_LIB_DIR =.*|HANTRO_VC8000E_LIB_DIR = $(imx_vpu_hantro_daemon_SYSROOT)/usr/lib|' \
	     -e 's|HANTRO_G1G2_LIB_DIR =.*|HANTRO_G1G2_LIB_DIR = $(imx_vpu_hantro_daemon_SYSROOT)/usr/lib|' \
	     -e 's|HANTRO_H1_LIB_DIR =.*|HANTRO_H1_LIB_DIR = $(imx_vpu_hantro_daemon_SYSROOT)/usr/lib|' \
	     -e 's|CTRLSW_HDRPATH =.*|CTRLSW_HDRPATH = $(imx_vpu_hantro_daemon_SYSROOT)/usr/include|' -i Makefile
	for socplat in $(SOCLIST); do
	     $(MAKE) clean $(LOG_MUTE)
	     $(MAKE) SDKTARGETSYSROOT=$(imx_vpu_hantro_daemon_SYSROOT) DEST_DIR=$(imx_vpu_hantro_daemon_PKGROOT) PLATFORM=$$socplat $(LOG_MUTE)
	     $(MAKE) SDKTARGETSYSROOT=$(imx_vpu_hantro_daemon_SYSROOT) DEST_DIR=$(imx_vpu_hantro_daemon_PKGROOT) PLATFORM=$$socplat install $(LOG_MUTE)
	     mv $(imx_vpu_hantro_daemon_PKGROOT)/usr/bin/vsidaemon $(imx_vpu_hantro_daemon_PKGROOT)/usr/bin/vsidaemon-$$socplat
	done
	$(call fbprint_d,"imx_vpu_hantro_daemon")
