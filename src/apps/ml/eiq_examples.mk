# Copyright 2022-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# The eiq examples based on tf-lite on imx93evk

# RDEPENDS: python3 python3-numpy python3-pillow python3-requests python3-opencv tensorflow-lite
#
# Yocto-like build. No package dependencies; installs only into its own
# pkgroot (Yocto ${D}). The base sysroot is never modified.
# See include/pkgbuild.mk.

$(eval $(call pkg_dirs,eiq_examples,apps/ml))

eiq_examples:
	@$(call download_repo,eiq_examples,apps/ml)
	 $(call patch_apply,eiq_examples,apps/ml)
	 $(call fbprint_b,"eiq_examples")
	 $(call pkg_make_sysroot,eiq_examples)
	 $(call pkg_prepare_build,eiq_examples)
	 cd $(eiq_examples_S)
	 install -d $(eiq_examples_PKGROOT)/usr/bin/eiq-examples
	 cp -rfa * $(eiq_examples_PKGROOT)/usr/bin/eiq-examples
	 $(call fbprint_d,"eiq_examples")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/ml/eiq_examples/debian. Requires 'make eiq_examples' to have
# populated the recipe pkgroot first.
eiq_examples_deb: eiq_examples
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/ml/eiq_examples
