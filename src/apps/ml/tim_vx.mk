# Copyright 2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# Tensor Interface Module for OpenVX
# TIM-VX is a software integration module provided by VeriSilicon to facilitate deployment of Neural-Networks on OpenVX enabled ML accelerators.
# It serves as the backend binding for runtime frameworks such as Android NN, Tensorflow-Lite, MLIR, TVM and more


# DEPEND: gpu_viv
#
# Yocto-like out-of-tree build. DEPENDS: gpu_viv. Builds against a PRIVATE
# recipe-sysroot = base sysroot + dependency pkgroots and installs only into
# its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

$(eval $(call pkg_dirs,tim_vx,apps/ml))

tim_vx: gpu_viv
	@$(call download_repo,tim_vx,apps/ml)
	 $(call patch_apply,tim_vx,apps/ml)
	 $(call fbprint_b,"tim_vx")
	 $(call pkg_make_sysroot,tim_vx,gpu_viv)
	 $(call pkg_prepare_build,tim_vx)
	 cd $(tim_vx_S)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(tim_vx_SYSROOT)"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(tim_vx_SYSROOT)"
	 mkdir -p $(tim_vx_PKGROOT)/usr/include/VX
	 cp -f prebuilt-sdk/*linux/include/VX/vx_khr_cnn.h $(tim_vx_PKGROOT)/usr/include/VX
	 cmake  -S $(tim_vx_S) \
		-B $(tim_vx_B) \
		-DCMAKE_C_FLAGS="-I$(tim_vx_SYSROOT)/usr/include" \
		-DCONFIG=YOCTO \
		-DTIM_VX_ENABLE_TEST=off \
		-DTIM_VX_USE_EXTERNAL_OVXLIB=off $(LOG_MUTE)
	 cmake --build $(tim_vx_B) --target all $(LOG_MUTE)
	 $(CROSS_COMPILE)strip $(tim_vx_B)/src/tim/libtim-vx.so
	 mkdir -p $(tim_vx_PKGROOT)/usr/lib
	 cp -f $(tim_vx_B)/src/tim/libtim-vx.so $(tim_vx_PKGROOT)/usr/lib
	 install -d $(tim_vx_PKGROOT)/usr/include/tim
	 cp -af $(tim_vx_S)/include/tim/{transform,vx} $(tim_vx_PKGROOT)/usr/include/tim
	 $(call fbprint_d,"tim_vx")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/ml/tim_vx/debian. Requires 'make tim_vx' to have
# populated the recipe pkgroot first.
tim_vx_deb: tim_vx
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/ml/tim_vx
