# Copyright 2017-2023,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause

# CST is a host-side code signing tool. It builds in its own source tree and
# produces/consumes signing keys there; it does not cross-compile against a
# sysroot nor install into a pkgroot. See include/pkgbuild.mk.

$(eval $(call pkg_dirs,cst,apps/security))

cst:
	@$(call download_repo,cst,apps/security)
	 $(call patch_apply,cst,apps/security)
	 $(call fbprint_b,"CST")
	 cd $(cst_S)
	 sed -i 's/^struct input_field/extern struct input_field/g' tools/*/*.c
	 sed -i 's/-g -Wall/-g -Wno-deprecated-declarations -Wall/' Makefile
	 $(MAKE) $(LOG_MUTE)
	 if [ -n "$(SECURE_PRI_KEY)" ]; then
	     echo Using specified $(SECURE_PRI_KEY) and $(SECURE_PUB_KEY) $(LOG_MUTE)
	     cp -f $(SECURE_PRI_KEY) $(cst_S)/srk.pri
	     cp -f $(SECURE_PUB_KEY) $(cst_S)/srk.pub
	 elif [ ! -f srk.pri -o ! -f srk.pub ]; then
	     ./gen_keys 1024 $(LOG_MUTE) && echo "Generated new keys!" $(LOG_MUTE)
	 else
	     echo "Using default keys srk.pri and srk.pub"
	 fi
	 $(call fbprint_d,"CST")

# Package the built runtime into a Debian .deb using the control dir under
# src/apps/security/cst/debian. Requires 'make cst' to have
# populated the recipe pkgroot first.
cst_deb: cst
	@bash $(FBDIR)/tools/build_deb.sh $(FBDIR)/src/apps/security/cst
