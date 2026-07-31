# Copyright 2021-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# Alsa scenario state files to restore sound state at system boot and save it at system shut down


$(eval $(call pkg_dirs,alsa_state,apps/multimedia))

alsa_state:
	@$(call fbprint_b,"alsa_state")
	 $(call pkg_prepare_build,alsa_state)
	 install -d $(alsa_state_PKGROOT)/var/lib/alsa $(alsa_state_PKGROOT)/etc
	 install -m 0644 $(FBDIR)/src/system/alsa_state/asound.state $(alsa_state_PKGROOT)/var/lib/alsa
	 install -m 0644 $(FBDIR)/src/system/alsa_state/asound.conf $(alsa_state_PKGROOT)/etc
	 $(call fbprint_d,"alsa_state")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/alsa_state/debian. Requires 'make alsa_state' to have
# populated the recipe pkgroot first.
alsa_state_deb: alsa_state
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/alsa_state
