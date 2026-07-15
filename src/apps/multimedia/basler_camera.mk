# Copyright 2021-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# Basler camera binary drivers for iMX8MP


$(eval $(call pkg_dirs,basler_camera,apps/multimedia))

basler_camera:
	@$(call fbprint_b,"basler_camera")
	 $(call pkg_check_sysroot,basler_camera)
	 $(call pkg_prepare_build,basler_camera)
	 cd $(MMDIR)
	 if [ ! -d $(basler_camera_S) ]; then
		 rm -rf basler_camera*
	     $(WGET) $(repo_basler_camera_bin_url) -O basler_camera.bin $(LOG_MUTE)
		 [ $$? -ne 0 ] && { echo "Downloading $(repo_basler_camera_bin_url) failed."; exit 1; }
	     chmod +x basler_camera.bin && ./basler_camera.bin --auto-accept --force $(LOG_MUTE)
	     mv basler-camera-* basler_camera && rm -f basler_camera.bin
	 fi
	 cd $(basler_camera_S)
	 install -d $(basler_camera_PKGROOT)/opt/imx8-isp/bin $(basler_camera_PKGROOT)/usr/lib/
	 cp -rfv ./opt/imx8-isp/bin/* $(basler_camera_PKGROOT)/opt/imx8-isp/bin
	 cp -rfv ./usr/lib/* $(basler_camera_PKGROOT)/usr/lib/
	 $(call fbprint_d,"basler_camera")
