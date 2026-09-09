# Copyright 2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# optimum_ara - Optimum Ara, a Hugging Face Transformers/Optimum extension that
# adds support for the Ara240 DNPU, enabling hardware-accelerated inference at
# the edge. It registers Ara specific model/config classes with the Transformers
# auto-classes and offloads execution to Ara hardware through compiled .dvm model
# binaries.
#
# Mirrors the upstream project (github.com/NXP/Optimum-Ara). This is a pure
# Python (architecture-independent) package built with the hatchling PEP 517
# backend, so NO cross compilation is required.
#
# Yocto model (meta-imx-ml ships the wheel under ${datadir}/python-wheels, the
# same directory the eiq-aaf-connector recipe uses): the built wheel is NOT
# unpacked into the target site-packages. Instead it is shipped as-is to
# /usr/share/python-wheels and pip-installed on the device by the connector's
# install.sh into the runtime venv (/usr/share/eiq/aaf-connector/venv). That
# install.sh explicitly installs
#   /usr/share/python-wheels/optimum_ara-1.0.0-py3-none-any.whl
# so the wheel MUST live there, otherwise the connector venv cannot import
# optimum_ara (the isolated venv does not see system dist-packages). --no-deps
# keeps the heavy runtime dependencies (torch, transformers, ...) out of this
# package; they are provided separately, matching Yocto's RDEPENDS model. See
# include/pkgbuild.mk.

$(eval $(call pkg_dirs,optimum_ara,apps/ml))

optimum_ara:
	@$(call download_repo,optimum_ara,apps/ml)
	 $(call patch_apply,optimum_ara,apps/ml)
	 $(call fbprint_b,"optimum_ara")
	 $(call pkg_make_sysroot,optimum_ara)
	 $(call pkg_prepare_build,optimum_ara)
	 cd $(optimum_ara_S)
	 # Build the pure-python wheel (upstream uses the hatchling PEP 517
	 # backend). The wheel is shipped as-is and pip-installed on the target by
	 # the eiq-aaf-connector install.sh into the runtime venv; it is NOT
	 # unpacked into the image site-packages here. Build isolation lets pip
	 # fetch the hatchling backend declared in pyproject.toml; --no-deps keeps
	 # the heavy runtime dependencies out (they are provided separately, like
	 # RDEPENDS).
	 rm -rf $(optimum_ara_S)/dist
	 python3 -m pip wheel $(optimum_ara_S) --no-deps \
	     --wheel-dir $(optimum_ara_S)/dist $(LOG_MUTE)
	 # Ship the built wheel under /usr/share/python-wheels (same layout as the
	 # eiq-aaf-connector recipe), where install.sh expects to find it.
	 install -d $(optimum_ara_PKGROOT)/usr/share/python-wheels
	 install -m 0644 $(optimum_ara_S)/dist/*.whl $(optimum_ara_PKGROOT)/usr/share/python-wheels
	 $(call fbprint_d,"optimum_ara")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/ml/optimum_ara/debian. Requires 'make optimum_ara' to have populated
# the recipe pkgroot first.
optimum_ara_deb: optimum_ara
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/ml/optimum_ara
