# Copyright 2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# Open Deep Learning Compiler Stack
# Apache TVM (incubating) is a compiler stack for deep learning systems. \
# It is designed to close the gap between the productivity-focused deep learning frameworks, \
# and the performance- and efficiency-focused hardware backends. TVM works with deep learning \
# frameworks to provide end to end compilation to different backends.
#
# TVM LICENSE = "Apache-2.0 & BSD-3-Clause"

# RDEPENDS: tim-vx python3-decorator python3-numpy python3-attr python3-psutil python3

# COMPATIBLE_MACHINE: imx8mp
#
# Yocto-like out-of-tree build. Uses tim_vx artifacts through a PRIVATE
# recipe-sysroot = base sysroot + tim_vx pkgroot and installs only into its
# own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

PYTHON_SITEPACKAGES_DIR = "/usr/lib/python3/dist-packages"

$(eval $(call pkg_dirs,tvm,apps/ml))
tvm_SYSROOT := $(PKG_WORK_DIR)/tvm/recipe-sysroot

tvm:
#tvm: tim_vx
	 @$(call download_repo,tvm,apps/ml,submod)
	 $(call patch_apply,tvm,apps/ml)
	 $(call pkg_make_sysroot,tvm,tim_vx)
	 $(call pkg_prepare_build,tvm)
	 $(call fbprint_b,"tvm")
	 cd $(tvm_S)
	 export CC="$(CROSS_COMPILE)gcc --sysroot=$(tvm_SYSROOT)"
	 export CXX="$(CROSS_COMPILE)g++ --sysroot=$(tvm_SYSROOT)"
	 cmake  -S $(tvm_S) \
		-B $(tvm_B) \
		-DCMAKE_CXX_FLAGS="-I$(tvm_SYSROOT)/usr/include" \
		-DCMAKE_STRIP=strip \
		-DUSE_VSI_NPU=ON \
		-DUSE_VSI_NPU_RUNTIME=ON $(LOG_MUTE)
	 cmake --build $(tvm_B) --target all $(LOG_MUTE)
	 DESTDIR=$(tvm_PKGROOT) cmake --install $(tvm_B) --prefix /usr $(LOG_MUTE)
	 cd $(tvm_S)/python
	 NO_FETCH_BUILD=1 STAGING_INCDIR=$(tvm_SYSROOT)/usr/include STAGING_LIBDIR=$(tvm_SYSROOT)/usr/lib \
	 python3 setup.py bdist_wheel --verbose --dist-dir $(tvm_B)/dist $(LOG_MUTE)
	 pip3 install --ignore-installed --disable-pip-version-check -vvv -t $(tvm_PKGROOT)/$(PYTHON_SITEPACKAGES_DIR) \
	      --no-cache-dir --no-deps $(tvm_B)/dist/tvm-*linux*.whl $(LOG_MUTE)
	 if [ -f $(tvm_PKGROOT)/$(PYTHON_SITEPACKAGES_DIR)/bin/tvmc ]; then
	     mv $(tvm_PKGROOT)/$(PYTHON_SITEPACKAGES_DIR)/bin/tvmc $(tvm_PKGROOT)/usr/bin
	 fi
	 chmod 755 $(tvm_PKGROOT)/usr/lib/libtvm*.so
	 install -d $(tvm_PKGROOT)/usr/bin/tvm/examples $(tvm_PKGROOT)/usr/lib/pkgconfig $(tvm_PKGROOT)/usr/include/dlpack
	 install -m 0644 $(FBDIR)/src/system/pkgconfig/tvm_runtime.pc $(tvm_PKGROOT)/usr/lib/pkgconfig/tvm_runtime.pc
	 cp -f ../tests/python/contrib/test_vsi_npu/label_image.py $(tvm_PKGROOT)/usr/bin/tvm/examples
	 cp -f ../3rdparty/dlpack/include/dlpack/dlpack.h $(tvm_PKGROOT)/usr/include/dlpack/
	 $(call fbprint_d,"tvm")
