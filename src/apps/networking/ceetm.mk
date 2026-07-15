# Copyright 2017-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause



IPROUTE2_PKG := $(basename $(basename $(notdir $(repo_iproute2_tar_url))))

ceetm:
	@$(call download_repo,ceetm,apps/networking)
	 $(call patch_apply,ceetm,apps/networking)
	 $(call fbprint_b,"CEETM")
	 cd $(NETDIR)/ceetm
	 if [ ! -d $(IPROUTE2_PKG) ]; then
	     $(call dl_by_wget,iproute2_tar,$(IPROUTE2_PKG).tar.gz)
	     tar xzf $(FBDIR)/dl/$(IPROUTE2_PKG).tar.gz
	 fi
	 export IPROUTE2_DIR=$(NETDIR)/ceetm/$(IPROUTE2_PKG)
	 export CC=$(CROSS_COMPILE)gcc
	 $(MAKE) clean $(LOG_MUTE)
	 $(MAKE) $(LOG_MUTE)
	 $(MAKE) install $(LOG_MUTE)
	 install -d $(DESTDIR)/usr/lib/aarch64-linux-gnu/tc
	 mv $(DESTDIR)/usr/lib/tc/* $(DESTDIR)/usr/lib/aarch64-linux-gnu/tc/
	 $(call fbprint_d,"CEETM")
