# Copyright 2021-2024,2026 NXP
#
# SPDX-License-Identifier: BSD-3-Clause


# GStreamer plugins 'bad' and helper libraries
# https://gstreamer.freedesktop.org

# depends on libsbc-dev libsndfile1-dev libwebp-dev


$(eval $(call pkg_dirs,gst_plugins_bad,apps/multimedia))
gst_plugins_bad_SYSROOT := $(PKG_WORK_DIR)/gst_plugins_bad/recipe-sysroot

#gst_plugins_bad:
gst_plugins_bad: gst_plugins_base
	@$(call download_repo,gst_plugins_bad,apps/multimedia)
	 $(call patch_apply,gst_plugins_bad,apps/multimedia)
	 $(call pkg_make_sysroot,gst_plugins_bad,gst_plugins_base)
	 $(call pkg_prepare_build,gst_plugins_bad)
	 cd $(gst_plugins_bad_S)
	 if ! grep -q libexecdir= meson.build; then
	     sed -i "/pkgconfig_variables =/a\  'libexecdir=\$\{prefix\}/libexec'," meson.build
	     sed -i "/pkgconfig_variables =/a\  'datadir=\$\{prefix\}/share'," meson.build
	 fi
	 sed -e 's%@TARGET_CROSS@%$(CROSS_COMPILE)%g' -e 's%@STAGING_DIR@%$(gst_plugins_bad_SYSROOT)%g' \
	     -e 's%@DESTDIR@%$(gst_plugins_bad_PKGROOT)%g' $(FBDIR)/src/system/meson.cross > meson.cross
	 $(call fbprint_b,"gst_plugins_bad")
	 if [ -f $(gst_plugins_bad_SYSROOT)/usr/lib/aarch64-linux-gnu/libgstvideo-1.0.so ]; then
	     rm -f $(gst_plugins_bad_SYSROOT)/lib/aarch64-linux-gnu/{libgstbase-1.0.so,libgstbase-1.0.so.0,libgbm.so,libgbm.so.1}
	     rm -f $(gst_plugins_bad_SYSROOT)/lib/aarch64-linux-gnu/{libgstallocators-1.0.so}
	     rm -f $(gst_plugins_bad_SYSROOT)/lib/aarch64-linux-gnu/{libgstvideo-1.0.so,libgstvideo-1.0.so.0,libgstaudio-1.0.so.0}
	 fi
	 mkdir -p $(gst_plugins_bad_SYSROOT)/usr/include $(gst_plugins_bad_SYSROOT)/usr/lib/gstreamer-1.0
	 cp -af $(gst_plugins_bad_PKGROOT)/usr/lib/gstreamer-1.0 $(gst_plugins_bad_SYSROOT)/usr/lib
	 cp -af --remove-destination  $(gst_plugins_bad_PKGROOT)/usr/include/{libdrm,gstreamer-1.0} $(gst_plugins_bad_SYSROOT)/usr/include
	 cp -af $(gst_plugins_bad_PKGROOT)/usr/lib/libgstbase-1.0.so.0* $(gst_plugins_bad_SYSROOT)/usr/lib/
	 cp -af $(gst_plugins_bad_PKGROOT)/usr/lib/libgstreamer-1.0.so* $(gst_plugins_bad_SYSROOT)/usr/lib/
	 meson setup $(gst_plugins_bad_B) \
		-Dc_args="-O2 -pipe -g -feliminate-unused-debug-types \
			  -I$(gst_plugins_bad_PKGROOT)/usr/include -I$(gst_plugins_bad_PKGROOT)/usr/lib/gstreamer-1.0/include \
			  -I$(gst_plugins_bad_PKGROOT)/usr/include/gstreamer-1.0 -I$(gst_plugins_bad_SYSROOT)/usr/include" \
		-Dc_link_args="-Wl,--as-needed \
				-L$(gst_plugins_bad_PKGROOT)/usr/lib -Wl,-rpath-link=$(gst_plugins_bad_PKGROOT)/usr/lib \
				-L$(gst_plugins_bad_SYSROOT)/usr/lib -L$(gst_plugins_bad_SYSROOT)/usr/lib/aarch64-linux-gnu \
			    -ludev -lbsd -lpthread -lgstbase-1.0 -lgstreamer-1.0 -lgstallocators-1.0" \
		-Dcpp_link_args="-L$(gst_plugins_bad_PKGROOT)/usr/lib -L$(gst_plugins_bad_SYSROOT)/usr/lib -L$(gst_plugins_bad_SYSROOT)/usr/lib/aarch64-linux-gnu \
				 -ludev -lbsd -lpthread -lgstbase-1.0 -lgstreamer-1.0 -lgstallocators-1.0 -Wl,-rpath-link=$(gst_plugins_bad_PKGROOT)/usr/lib" \
		--prefix=/usr --buildtype=release \
		--cross-file meson.cross \
		--strip \
		-Dintrospection=disabled \
		-Dexamples=disabled \
		-Dnls=enabled \
		-Dgpl=disabled \
		-Ddoc=disabled \
		-Daes=enabled \
		-Dcodecalpha=enabled \
		-Ddecklink=enabled \
		-Ddvb=enabled \
		-Dfbdev=enabled \
		-Dipcpipeline=enabled \
		-Dshm=enabled \
		-Dtranscode=enabled \
		-Dandroidmedia=disabled \
		-Dapplemedia=disabled \
		-Dasio=disabled \
		-Dbs2b=disabled \
		-Dchromaprint=disabled \
		-Dd3dvideosink=disabled \
		-Dd3d11=disabled \
		-Ddirectsound=disabled \
		-Ddts=disabled \
		-Dfdkaac=disabled \
		-Dflite=disabled \
		-Dgme=disabled \
		-Dgs=disabled \
		-Dgsm=disabled \
		-Diqa=disabled \
		-Dladspa=disabled \
		-Dldac=disabled \
		-Dlv2=disabled \
		-Dmagicleap=disabled \
		-Dmediafoundation=disabled \
		-Dmicrodns=disabled \
		-Dmpeg2enc=disabled \
		-Dmplex=disabled \
		-Dmusepack=disabled \
		-Dnvcodec=disabled \
		-Dopenexr=disabled \
		-Dopenni2=disabled \
		-Dopenaptx=disabled \
		-Dopensles=disabled \
		-Donnx=disabled \
		-Dqroverlay=disabled \
		-Dspandsp=disabled \
		-Dsvthevcenc=disabled \
		-Dteletext=disabled \
		-Dwasapi=disabled \
		-Dwasapi2=disabled \
		-Dwildmidi=disabled \
		-Dwinks=disabled \
		-Dwinscreencap=disabled \
		-Dwpe=disabled \
		-Dzxing=disabled \
		\
		-Daom=disabled \
		-Dassrender=disabled \
		-Davtp=disabled \
		-Dbluez=enabled \
		-Dbz2=enabled \
		-Dclosedcaption=enabled \
		-Dcurl=enabled \
		-Ddash=enabled \
		-Ddc1394=disabled \
		-Ddirectfb=disabled \
		-Ddtls=disabled \
		-Dfaac=disabled \
		-Dfaad=disabled \
		-Dfluidsynth=disabled \
		-Dgl=enabled \
		-Dhls=enabled \
		-Dkms=enabled \
		-Dcolormanagement=disabled \
		-Dlibde265=disabled \
		-Dcurl-ssh2=disabled \
		-Dmodplug=disabled \
		-Dmsdk=disabled \
		-Dneon=disabled \
		-Dopenal=disabled \
		-Dopencv=disabled \
		-Dopenh264=disabled \
		-Dopenjpeg=disabled \
		-Dopenmpt=disabled \
		-Dhls-crypto=openssl \
		-Dopus=disabled \
		-Dorc=enabled \
		-Dresindvd=disabled \
		-Drsvg=enabled \
		-Drtmp=disabled \
		-Dsbc=enabled \
		-Dsctp=disabled \
		-Dsmoothstreaming=enabled \
		-Dsndfile=enabled \
		-Dsrt=disabled \
		-Dsrtp=disabled \
		-Dtinyalsa=disabled \
		-Dtinycompress=enabled \
		-Dttml=enabled \
		-Duvch264=enabled \
		-Dv4l2codecs=disabled \
		-Dva=disabled \
		-Dvoaacenc=disabled \
		-Dvoamrwbenc=disabled \
		-Dvulkan=disabled \
		-Dwayland=enabled \
		-Dwebp=enabled \
		-Dwebrtc=disabled \
		-Dwebrtcdsp=disabled \
		-Dx11=enabled \
		-Dx265=disabled \
		-Dzbar=disabled $(LOG_MUTE)
	DESTDIR=$(gst_plugins_bad_PKGROOT) ninja -C $(gst_plugins_bad_B) install $(LOG_MUTE)
	$(call fbprint_d,"gst_plugins_bad")
