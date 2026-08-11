# Copyright 2022-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# The eiq examples based on tf-lite.
#
# This is a SINGLE package (eiq-examples-<platform>), but its payload differs
# per platform, mirroring the upstream Yocto recipe (eiq-examples_git.bb plus
# the meta-imx bbappend and packagegroup-imx-ml.bb):
#
#   imx93 (Ethos-U) -> the tf-lite / Ethos-U example scripts (dms,
#                      face_recognition, image_classification,
#                      object_detection, gesture_detection,
#                      download_models.py), installed under
#                      /usr/bin/eiq-examples/.
#
#   imx95 (Neutron) -> only the Neutron NPU helper tooling (neutron_* and
#                      npu_* from npu_utils/), installed at the top of
#                      /usr/bin/.
#
# The .deb is named with the platform suffix by build_deb.sh (@PLATFORM@ in
# debian/control), so a single package name distinguishes the two variants.
#
# RDEPENDS: python3 python3-numpy python3-pillow python3-requests
#           python3-opencv tensorflow-lite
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
ifeq ($(CONFIG_SOC_IMX95),y)
	 # imx95 (Neutron NPU): install only the npu_utils helper scripts at the
	 # top of /usr/bin, matching the Yocto eiq-examples-npu-utils layout.
	 install -d $(eiq_examples_PKGROOT)/usr/bin
	 if [ -d npu_utils ]; then \
	     for bin in npu_utils/*; do \
	         [ -f "$$bin" ] || continue; \
	         install -m 0755 "$$bin" $(eiq_examples_PKGROOT)/usr/bin/; \
	     done; \
	 fi
else
	 # imx93 (Ethos-U): install the tf-lite / Ethos-U example scripts under
	 # /usr/bin/eiq-examples/ (exclude the npu_utils tooling).
	 install -d $(eiq_examples_PKGROOT)/usr/bin/eiq-examples
	 for item in *; do \
	     [ "$$item" = "npu_utils" ] && continue; \
	     cp -rfa "$$item" $(eiq_examples_PKGROOT)/usr/bin/eiq-examples/; \
	 done
endif
	 $(call fbprint_d,"eiq_examples")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/ml/eiq_examples/debian. Requires 'make eiq_examples' to have
# populated the recipe pkgroot first.
eiq_examples_deb: eiq_examples
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/ml/eiq_examples
