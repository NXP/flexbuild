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
	 # NXP i.MX ALSA UCM profiles (overlay on stock alsa-ucm-conf)
	 install -d $(alsa_state_PKGROOT)/usr/share/alsa/ucm2
	 cp -a $(FBDIR)/src/system/alsa_ucm/ucm2/. $(alsa_state_PKGROOT)/usr/share/alsa/ucm2/
	 find $(alsa_state_PKGROOT)/usr/share/alsa/ucm2 -type f -name '*.conf' -exec chmod 0644 {} +
	 # PipeWire / WirePlumber system-wide service units
	 install -d $(alsa_state_PKGROOT)/usr/lib/systemd/system
	 install -m 0644 $(FBDIR)/src/system/pipewire/pipewire.service       $(alsa_state_PKGROOT)/usr/lib/systemd/system/pipewire.service
	 install -m 0644 $(FBDIR)/src/system/pipewire/pipewire.socket        $(alsa_state_PKGROOT)/usr/lib/systemd/system/pipewire.socket
	 install -m 0644 $(FBDIR)/src/system/pipewire/wireplumber.service    $(alsa_state_PKGROOT)/usr/lib/systemd/system/wireplumber.service
	 install -m 0644 $(FBDIR)/src/system/pipewire/pipewire-pulse.service $(alsa_state_PKGROOT)/usr/lib/systemd/system/pipewire-pulse.service
	 install -m 0644 $(FBDIR)/src/system/pipewire/pipewire-pulse.socket  $(alsa_state_PKGROOT)/usr/lib/systemd/system/pipewire-pulse.socket
	 # session-manager alias used by pipewire-pulse.service
	 ln -sf wireplumber.service \
	     $(alsa_state_PKGROOT)/usr/lib/systemd/system/pipewire-session-manager.service
	 # Static systemd enable symlinks (system scope)
	 install -d \
	     $(alsa_state_PKGROOT)/etc/systemd/system/default.target.wants \
	     $(alsa_state_PKGROOT)/etc/systemd/system/sockets.target.wants \
	     $(alsa_state_PKGROOT)/etc/systemd/system/pipewire.service.wants \
	     $(alsa_state_PKGROOT)/etc/systemd/user
	 ln -sf /usr/lib/systemd/system/pipewire.service \
	     $(alsa_state_PKGROOT)/etc/systemd/system/default.target.wants/pipewire.service
	 ln -sf /usr/lib/systemd/system/pipewire.socket \
	     $(alsa_state_PKGROOT)/etc/systemd/system/sockets.target.wants/pipewire.socket
	 ln -sf /usr/lib/systemd/system/pipewire-pulse.socket \
	     $(alsa_state_PKGROOT)/etc/systemd/system/sockets.target.wants/pipewire-pulse.socket
	 ln -sf /usr/lib/systemd/system/wireplumber.service \
	     $(alsa_state_PKGROOT)/etc/systemd/system/pipewire.service.wants/wireplumber.service
	 ln -sf /usr/lib/systemd/system/pipewire-pulse.service \
	     $(alsa_state_PKGROOT)/etc/systemd/system/pipewire.service.wants/pipewire-pulse.service
	 # Mask per-user units to avoid a second PipeWire instance
	 for u in pipewire.service pipewire.socket pipewire-pulse.service \
	           pipewire-pulse.socket wireplumber.service; do \
	     ln -sf /dev/null $(alsa_state_PKGROOT)/etc/systemd/user/$$u; \
	 done
	 $(call fbprint_d,"alsa_state")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/multimedia/alsa_state/debian. Requires 'make alsa_state' to have
# populated the recipe pkgroot first.
alsa_state_deb: alsa_state
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/multimedia/alsa_state
