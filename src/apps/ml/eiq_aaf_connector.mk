# Copyright 2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause
#
# eiq_aaf_connector - OpenAI-compatible REST server for the AI Agentic Framework,
# running inference on LLMs on i.MX devices with the Kinara Ara-2 (Ara240) NPU.
#
# Mirrors the Yocto recipe (meta-imx-ml: recipes-ai/ara2/eiq-aaf-connector_2.1.bb),
# which inherits python_setuptools_build_meta (builds a wheel) and then in
# do_install ships:
#   - the launcher script          -> /usr/bin/aaf-connector
#   - the built wheel              -> /usr/share/python-wheels/*.whl
#   - the on-device installer      -> /usr/share/eiq/aaf-connector/install.sh
#   - the server config            -> /usr/share/eiq/aaf-connector/server_config.json
#
# IMPORTANT: the connector is NOT installed into the target site-packages at
# build time. Yocto ships only the wheel plus install.sh; the on-device
# install.sh creates a python venv under /usr/share/eiq/aaf-connector/venv and
# pip-installs the wheel(s) into it at first run (the /usr/bin/aaf-connector
# launcher triggers this). Mirroring that layout exactly is required, otherwise
# the launcher aborts with "install.sh: No such file or directory" (the venv
# and the 'connector' entry point never get created). See include/pkgbuild.mk.

$(eval $(call pkg_dirs,eiq_aaf_connector,apps/ml))

eiq_aaf_connector:
	@$(call download_repo,eiq_aaf_connector,apps/ml)
	 $(call patch_apply,eiq_aaf_connector,apps/ml)
	 $(call fbprint_b,"eiq_aaf_connector")
	 $(call pkg_make_sysroot,eiq_aaf_connector)
	 $(call pkg_prepare_build,eiq_aaf_connector)
	 cd $(eiq_aaf_connector_S)
	 # Build the pure-python wheel (Yocto python_setuptools_build_meta). The
	 # wheel is shipped as-is and installed on the target by install.sh into a
	 # runtime venv; it is NOT unpacked into the image site-packages here.
	 # --no-build-isolation uses the setuptools+wheel from the base image.
	 rm -rf $(eiq_aaf_connector_S)/dist
	 python3 -m pip wheel $(eiq_aaf_connector_S) --no-deps --no-build-isolation \
	     --wheel-dir $(eiq_aaf_connector_S)/dist $(LOG_MUTE)
	 # Install the launcher binary (creates/uses the runtime venv on device).
	 install -d $(eiq_aaf_connector_PKGROOT)/usr/bin
	 install -m 0755 $(eiq_aaf_connector_S)/aaf-connector $(eiq_aaf_connector_PKGROOT)/usr/bin
	 # Ship the built wheel under /usr/share/python-wheels.
	 install -d $(eiq_aaf_connector_PKGROOT)/usr/share/python-wheels
	 install -m 0644 $(eiq_aaf_connector_S)/dist/*.whl $(eiq_aaf_connector_PKGROOT)/usr/share/python-wheels
	 # Ship the on-device installer and the server config.
	 install -d $(eiq_aaf_connector_PKGROOT)/usr/share/eiq/aaf-connector
	 install -m 0755 $(eiq_aaf_connector_S)/install.sh $(eiq_aaf_connector_PKGROOT)/usr/share/eiq/aaf-connector/install.sh
	 install -m 0644 $(eiq_aaf_connector_S)/config/server_config.json $(eiq_aaf_connector_PKGROOT)/usr/share/eiq/aaf-connector
	 $(call fbprint_d,"eiq_aaf_connector")


# Package the built runtime into a Debian .deb using the control dir under
# src/apps/ml/eiq_aaf_connector/debian. Requires 'make eiq_aaf_connector' to
# have populated the recipe pkgroot first.
eiq_aaf_connector_deb: eiq_aaf_connector
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/ml/eiq_aaf_connector
