# Copyright 2023-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# Tensors and Dynamic neural networks in Python with strong GPU acceleration

# RDEPENDS: python3-core python3-numpy python3-future python3-typing-extensions numactl
#
# Yocto-like build. No package dependencies (prebuilt wheel); installs only
# into its own pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

PYTORCH_VER = "2.0.0"
PYTORCH_CPV = "cp311"
PYTHON_SITEPACKAGES_DIR = "/usr/lib/python3.13/dist-packages"

$(eval $(call pkg_dirs,pytorch,apps/ml))

pytorch:
	@$(call download_repo,pytorch,apps/ml)
	 $(call patch_apply,pytorch,apps/ml)
	 $(call fbprint_b,"pytorch")
	 $(call pkg_check_sysroot,pytorch)
	 $(call pkg_prepare_build,pytorch)
	 cd $(pytorch_S)
	 install -d $(pytorch_PKGROOT)/$(PYTHON_SITEPACKAGES_DIR)
	 install -d $(pytorch_PKGROOT)/usr/bin/pytorch/examples
	 install -m 0555 examples/* $(pytorch_PKGROOT)/usr/bin/pytorch/examples
	 install -m 0555 src/build.sh $(pytorch_PKGROOT)/usr/bin/pytorch
	 pip3 install --ignore-installed --disable-pip-version-check -v --platform linux_aarch64 \
	      -t $(pytorch_PKGROOT)/$(PYTHON_SITEPACKAGES_DIR) --no-cache-dir --no-deps whl/torch-$(PYTORCH_VER)-$(PYTORCH_CPV)*.whl
	 mv $(pytorch_PKGROOT)/$(PYTHON_SITEPACKAGES_DIR)/bin/* $(pytorch_PKGROOT)/usr/bin
	 rm -rf $(pytorch_PKGROOT)/$(PYTHON_SITEPACKAGES_DIR)/bin
	 rm -rf $(pytorch_PKGROOT)/$(PYTHON_SITEPACKAGES_DIR)/torch/bin/test_cpp_rpc
	 $(call fbprint_d,"pytorch")
