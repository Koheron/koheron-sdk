ROOTFS_MK := $(lastword $(MAKEFILE_LIST))
include $(dir $(ROOTFS_MK))../make/dependencies.mk

###############################################################################
# HTTP API
###############################################################################

TMP_API_PATH := $(TMP)/api/$(UBUNTU_ARCH)
include $(OS_PATH)/compiler-settings.mk
API_COMPILER_SETTINGS := $(TMP_API_PATH)/.compiler-settings
$(eval $(call compiler_settings_stamp,$(API_COMPILER_SETTINGS),$(GCC_ARCH)-g++-$(GCC_VERSION)))

API_FILES := \
  $(TMP_API_PATH)/koheron-api \
  $(TMP_API_PATH)/koheron-install \
  $(TMP_API_PATH)/koheron-server-init
API_SOURCES := $(wildcard $(OS_PATH)/api/native/*.cpp $(OS_PATH)/api/native/*.hpp) $(OS_PATH)/api/Makefile $(SERVER_PATH)/network/sha1.cpp $(SERVER_PATH)/network/sha1.hpp

.PHONY: api
api: $(API_FILES)

$(API_FILES) &: $(API_SOURCES) $(API_COMPILER_SETTINGS)
	$(DOCKER) env PKG_CONFIG_LIBDIR=/usr/lib/$(GCC_ARCH)/pkgconfig \
	  make -j$(N_CPUS) -f $(OS_PATH)/api/Makefile CXX=$(GCC_ARCH)-g++-$(GCC_VERSION) BUILD_DIR=$(TMP_API_PATH) COMPILER_SETTINGS=$(API_COMPILER_SETTINGS)

ifeq ($(origin PASSWORD),undefined)
PASSWORD := $(if $(value PASSWD),$(value PASSWD),changeme)
endif
export PASSWORD TIMEZONE

api_sync www_sync: export SSHPASS = $(value PASSWORD)

.PHONY: api_sync
api_sync: $(API_FILES)
	sshpass -e rsync -avz -e "ssh -i /ssh-private-key" $(API_FILES) "root@$(HOST):/usr/local/api/"
	# Check the runtime libraries before changing active services or nginx.
	sshpass -e ssh -i /ssh-private-key "root@$(HOST)" '/usr/local/api/koheron-api --version'
	sshpass -e rsync -avz -e "ssh -i /ssh-private-key" "$(OS_PATH)/systemd/koheron-api.service" "$(OS_PATH)/systemd/koheron-api.socket" "$(OS_PATH)/systemd/koheron-server-init.service" "$(OS_PATH)/systemd/nginx.service" "root@$(HOST):/etc/systemd/system/"
	sshpass -e rsync -avz -e "ssh -i /ssh-private-key" "$(OS_PATH)/config/nginx.conf" "root@$(HOST):/etc/nginx/nginx.conf"
	sshpass -e rsync -avz -e "ssh -i /ssh-private-key" "$(OS_PATH)/config/nginx-server.conf" "root@$(HOST):/etc/nginx/sites-available/koheron.conf"
	sshpass -e ssh -i /ssh-private-key "root@$(HOST)" 'systemctl disable --now uwsgi.service uwsgi.socket || true; systemctl daemon-reload && systemctl enable --now koheron-api.socket koheron-api.service && systemctl restart koheron-api.service && nginx -t && systemctl reload nginx'

.PHONY: api_clean
api_clean:
	rm -rf $(TMP_API_PATH)

###############################################################################
# WWW
###############################################################################

WEB_PATH ?= $(OS_PATH)/../web
include $(WEB_PATH)/compiler-inputs.mk
WWW_PATH:= $(OS_PATH)/www
TMP_WWW_PATH:= $(TMP)/www

WWW_ASSETS := \
  $(TMP_WWW_PATH)/koheron.css \
  $(TMP_WWW_PATH)/instruments.js \
  $(TMP_WWW_PATH)/index.html \
  $(TMP_WWW_PATH)/instrument_summary.html \
  $(TMP_WWW_PATH)/main.css \
  $(TMP_WWW_PATH)/instrument.css \
  $(TMP_WWW_PATH)/system.css \
  $(TMP_WWW_PATH)/bootstrap.min.js \
  $(TMP_WWW_PATH)/bootstrap.min.css \
  $(TMP_WWW_PATH)/jquery.min.js \
  $(TMP_WWW_PATH)/koheron.svg \
  $(TMP_WWW_PATH)/koheron_logo.svg \
  $(TMP_WWW_PATH)/kbird.ico \
  $(TMP_WWW_PATH)/lato-v11-latin-400.woff2 \
  $(TMP_WWW_PATH)/lato-v11-latin-700.woff2 \
  $(TMP_WWW_PATH)/lato-v11-latin-900.woff2 \
  $(TMP_WWW_PATH)/glyphicons-halflings-regular.woff2 \
  $(TMP_WWW_PATH)/navigation.html \
  $(TMP_WWW_PATH)/html-imports.min.js \
  $(TMP_WWW_PATH)/html-imports.min.js.map

.PHONY: www
www : $(WWW_ASSETS)
	# Retire the cached page when upgrading an existing dashboard build.
	rm -f "$(TMP_WWW_PATH)/logs_rate.html"

.PHONY: www_sync
www_sync: www
	sshpass -e rsync -avz -e "ssh -i /ssh-private-key" "$(TMP_WWW_PATH)/." "root@$(HOST):/usr/local/www/"
	sshpass -e ssh -i /ssh-private-key "root@$(HOST)" "rm -f /usr/local/www/logs_rate.html"

.PHONY: clean_www
clean_www:
	rm -rf $(TMP_WWW_PATH)

WWW_TS_FILES := $(WEB_PATH)/koheron.ts
WWW_TS_FILES += $(WEB_PATH)/instrument/poller.ts
WWW_TS_FILES += $(WWW_PATH)/instruments.ts
WWW_TS_FILES += $(WWW_PATH)/runtime.ts
WWW_TS_FILES += $(WWW_PATH)/instruments_widget.ts
WWW_TS_FILES += $(WWW_PATH)/instrument_summary.ts
WWW_TS_FILES += $(WWW_PATH)/koheron_server_log.ts
WWW_TS_FILES += $(WWW_PATH)/koheron_system.ts
WWW_TS_FILES += $(WWW_PATH)/system_info_widget.ts

$(TMP_WWW_PATH)/instruments.js: $(WWW_TS_FILES) $(WEB_COMPILER_INPUTS) $(OS_PATH)/rootfs.mk
	mkdir -p $(@D)
	$(WEB_COMPILE) --output "$@" $(WWW_TS_FILES)

WWW_ASSET_DOWNLOADER := $(WEB_PATH)/download_asset.sh

$(TMP_WWW_PATH)/koheron.css: $(WWW_ASSET_DOWNLOADER)
	mkdir -p $(@D)
	bash "$(WWW_ASSET_DOWNLOADER)" "$@" "https://assets.koheron.com/css/main.css"

WWW_PAGES := $(addprefix $(TMP_WWW_PATH)/,index.html instrument_summary.html)
WWW_PAGE_ASSETS := $(addprefix $(TMP_WWW_PATH)/,instruments.js main.css instrument.css system.css)
WWW_ASSET_VERSIONER := $(WEB_PATH)/version_assets.py

$(WWW_PAGES): $(TMP_WWW_PATH)/%.html: $(WWW_PATH)/%.html $(WWW_PAGE_ASSETS) $(WWW_ASSET_VERSIONER) $(OS_PATH)/rootfs.mk
	mkdir -p $(@D)
	python3 "$(WWW_ASSET_VERSIONER)" "$<" "$(TMP_WWW_PATH)" "$@"

$(TMP_WWW_PATH)/navigation.html: $(WEB_PATH)/navigation.html
	mkdir -p $(@D)
	cp $< $@

$(TMP_WWW_PATH)/instrument.css: $(WEB_PATH)/instrument/instrument.css
	mkdir -p $(@D)
	cp $< $@

$(TMP_WWW_PATH)/system.css: $(WWW_PATH)/system.css
	mkdir -p $(@D)
	cp $< $@

$(TMP_WWW_PATH)/main.css: $(WEB_PATH)/main.css
	mkdir -p $(@D)
	cp $< $@

include $(WEB_PATH)/ui-assets.mk
$(eval $(call ui_asset_rules,$(TMP_WWW_PATH)))

$(TMP_WWW_PATH)/koheron.svg: $(WWW_ASSET_DOWNLOADER)
	mkdir -p $(@D)
	bash "$(WWW_ASSET_DOWNLOADER)" "$@" "https://assets.koheron.com/images/logo/koheron.svg"

$(TMP_WWW_PATH)/koheron_logo.svg: $(WWW_ASSET_DOWNLOADER)
	mkdir -p $(@D)
	bash "$(WWW_ASSET_DOWNLOADER)" "$@" "https://assets.koheron.com/images/logo/koheron_logo.svg"

$(TMP_WWW_PATH)/kbird.ico: $(WWW_ASSET_DOWNLOADER)
	mkdir -p $(@D)
	bash "$(WWW_ASSET_DOWNLOADER)" "$@" "https://assets.koheron.com/images/logo/koheron.ico"

$(TMP_WWW_PATH)/lato-v11-latin-400.woff2: $(WWW_ASSET_DOWNLOADER)
	mkdir -p $(@D)
	bash "$(WWW_ASSET_DOWNLOADER)" "$@" "https://fonts.gstatic.com/s/lato/v13/1YwB1sO8YE1Lyjf12WNiUA.woff2"

$(TMP_WWW_PATH)/lato-v11-latin-700.woff2: $(WWW_ASSET_DOWNLOADER)
	mkdir -p $(@D)
	bash "$(WWW_ASSET_DOWNLOADER)" "$@" "https://fonts.gstatic.com/s/lato/v13/H2DMvhDLycM56KNuAtbJYA.woff2"

$(TMP_WWW_PATH)/lato-v11-latin-900.woff2: $(WWW_ASSET_DOWNLOADER)
	mkdir -p $(@D)
	bash "$(WWW_ASSET_DOWNLOADER)" "$@" "https://fonts.gstatic.com/s/lato/v13/tI4j516nok_GrVf4dhunkg.woff2"

$(TMP_WWW_PATH)/html-imports.min.js: $(WWW_ASSET_DOWNLOADER)
	mkdir -p $(@D)
	bash "$(WWW_ASSET_DOWNLOADER)" "$@" "https://raw.githubusercontent.com/webcomponents/html-imports/master/html-imports.min.js"

$(TMP_WWW_PATH)/html-imports.min.js.map: $(WWW_ASSET_DOWNLOADER)
	mkdir -p $(@D)
	bash "$(WWW_ASSET_DOWNLOADER)" "$@" "https://raw.githubusercontent.com/webcomponents/html-imports/master/html-imports.min.js.map"

###############################################################################
# BASE ROOTFS
###############################################################################

UBUNTU_VERSION ?= 26.04.1

ROOT_TAR      := ubuntu-base-$(UBUNTU_VERSION)-base-$(UBUNTU_ARCH).tar.gz
ROOT_TAR_URL  := https://cdimage.ubuntu.com/ubuntu-base/releases/$(UBUNTU_VERSION)/release/$(ROOT_TAR)
ROOT_TAR_PATH := $(TMP)/$(ROOT_TAR)

# Versioned checksum list shared by Ubuntu architectures.
SHA256SUMS_URL  := https://cdimage.ubuntu.com/ubuntu-base/releases/$(UBUNTU_VERSION)/release/SHA256SUMS
SHA256SUMS_PATH := $(TMP)/ubuntu-base-$(UBUNTU_VERSION)-SHA256SUMS

BASE_ROOTFS_TAR := $(TMP)/ubuntu-base-$(UBUNTU_VERSION)-base-koheron-$(UBUNTU_ARCH).tgz
BASE_ROOTFS_SETTINGS := $(BASE_ROOTFS_TAR).settings.sha256
OVERLAY_TAR     := $(TMP_OS_PATH)/rootfs_overlay.tar
ABS_ROOT_TAR_PATH := $(abspath $(ROOT_TAR_PATH))
ABS_OVERLAY_TAR   := $(abspath $(OVERLAY_TAR))
OVERLAY_DIR       := $(TMP_OS_PATH)/rootfs_overlay

$(SHA256SUMS_PATH):
	mkdir -p $(@D)
	@download=$$(mktemp "$@.download.XXXXXX"); \
	  trap 'rm -f -- "$$download"' EXIT; \
	  trap 'exit 130' INT; trap 'exit 143' TERM; \
	  curl -fsSL --retry 3 "$(SHA256SUMS_URL)" -o "$$download"; \
	  if ! awk -v archive="$(ROOT_TAR)" \
	    '{ name=$$2; sub(/^\*/, "", name); if (name == archive) { count++; if (NF != 2 || length($$1) != 64 || $$1 ~ /[^0-9a-f]/) bad=1; } } END { exit (count != 1 || bad) }' \
	    "$$download"; then \
	    echo "No unique valid SHA-256 checksum for $(ROOT_TAR)" >&2; exit 1; \
	  fi; \
	  chmod 0644 "$$download"; \
	  mv -f -- "$$download" "$@"
	$(call ok,$@)

# Recheck cached source archives before reuse, without changing their timestamps
# or rebuilding the configured base when the contents are still valid.
$(ROOT_TAR_PATH): $(SHA256SUMS_PATH) $(OS_PATH)/scripts/download_verified.sh FORCE
	bash "$(OS_PATH)/scripts/download_verified.sh" "$(SHA256SUMS_PATH)" "$@" "$(ROOT_TAR_URL)"
	$(call ok,$@)

$(BASE_ROOTFS_SETTINGS): FORCE
	@mkdir -p $(@D)
	@umask 077; fingerprint=$$(mktemp "$@.tmp.XXXXXXXX"); \
	  trap 'rm -f -- "$$fingerprint"' EXIT; \
	  trap 'exit 130' INT; trap 'exit 143' TERM; \
	  printf '%s\0%s' "$$PASSWORD" "$${TIMEZONE:-Europe/Paris}" | sha256sum > "$$fingerprint"; \
	  cmp -s "$$fingerprint" "$@" || mv -f -- "$$fingerprint" "$@"

$(BASE_ROOTFS_TAR): DOCKER_ROOT_EXTRA_ENV += -e PASSWORD -e TIMEZONE
$(BASE_ROOTFS_TAR): \
  $(OS_PATH)/scripts/build_base_rootfs_tar.sh \
  $(OS_PATH)/scripts/chroot_base_rootfs.sh \
  $(OS_PATH)/scripts/finalize_rootfs.sh \
  $(ROOT_TAR_PATH) $(BASE_ROOTFS_SETTINGS)
	@mkdir -p $(@D)
	@test -s "$(ROOT_TAR_PATH)" || { echo "Missing root tar: $(ROOT_TAR_PATH)"; exit 1; }
	$(DOCKER_ROOT) bash $(OS_PATH)/scripts/build_base_rootfs_tar.sh \
	  "$(ROOT_TAR_PATH)" "$@" "$(QEMU_BIN)"
	$(call ok,$@)

.PHONY: base-rootfs
base-rootfs: $(BASE_ROOTFS_TAR)

.PHONY: clean-base-rootfs
clean-base-rootfs:
	rm -f $(BASE_ROOTFS_TAR)

###############################################################################
# ROOTFS OVERLAY
###############################################################################

# Concurrent install -D calls can race creating shared overlay directories
# with uutils. Use mkdir -p before installing files in parallel.
$(OVERLAY_DIR)/:
	mkdir -p $@

GIT_IN_REPO := $(shell command -v git >/dev/null 2>&1 && git rev-parse --is-inside-work-tree >/dev/null 2>&1 && echo yes || echo no)

GIT_COMMIT   := $(shell [ "$(GIT_IN_REPO)" = yes ] && git rev-parse --short=12 HEAD 2>/dev/null || echo unknown)
GIT_BRANCH   := $(shell [ "$(GIT_IN_REPO)" = yes ] && git rev-parse --abbrev-ref HEAD 2>/dev/null   || echo unknown)
GIT_TAG      := $(shell [ "$(GIT_IN_REPO)" = yes ] && git describe --tags --abbrev=0 2>/dev/null     || echo none)
GIT_DESCRIBE := $(shell [ "$(GIT_IN_REPO)" = yes ] && git describe --tags --always --dirty=-dirty 2>/dev/null || echo unknown)
# "dirty" = any tracked changes (ignores untracked for reproducibility; change to --untracked-files=normal if you want)
GIT_DIRTY    := $(shell \
  if [ "$(GIT_IN_REPO)" = yes ]; then \
    if [ -n "$$(git status --porcelain --untracked-files=no 2>/dev/null)" ]; then echo yes; else echo no; fi; \
  else echo n/a; fi)

# Timestamps are assigned when metadata inputs change, not at make startup.
# Explicit BUILD_ID and BUILD_TIME_UTC overrides remain supported.

RELEASE_NAME := $(BOARD)-$(NAME)

# (keep your existing paths)
MANIFEST_TXT          := $(TMP_PROJECT_PATH)/manifest-$(RELEASE_NAME).txt

RELEASE_ZIP := $(TMP_PROJECT_PATH)/$(RELEASE_NAME).zip

$(OVERLAY_DIR)/usr/local/share/koheron/manifest.txt: $(MANIFEST_TXT) | $(OVERLAY_DIR)/
	# ensure parents exist and copy
	@mkdir -p $(@D)
	install -m0644 $< $@

# Stage WWW. Retire old pages even when the overlay stamp is already current.
.PHONY: www_stage_cleanup
www_stage_cleanup:
	rm -f "$(OVERLAY_DIR)/usr/local/www/logs_rate.html"

$(OVERLAY_DIR)/usr/local/www/.stamp: $(WWW_ASSETS) | www www_stage_cleanup $(OVERLAY_DIR)/
	# ensure destination exists, then stage
	mkdir -p $(OVERLAY_DIR)/usr/local/www
	rsync -a --delete $(TMP_WWW_PATH)/ $(OVERLAY_DIR)/usr/local/www/
	touch $@

# Stage API
$(OVERLAY_DIR)/usr/local/api/.stamp: $(API_FILES) | $(OVERLAY_DIR)/
	# ensure destination exists, then stage
	mkdir -p $(OVERLAY_DIR)/usr/local/api
	find $(OVERLAY_DIR)/usr/local/api -mindepth 1 -maxdepth 1 -exec rm -rf -- {} +
	install -m0755 $(API_FILES) $(OVERLAY_DIR)/usr/local/api/
	touch $@

# Systemd units
$(OVERLAY_DIR)/etc/systemd/system/%: $(OS_PATH)/systemd/%
	@mkdir -p $(@D)
	install -m0644 $< $@

# Re-evaluate platform selection when reusing a staged overlay. Other platforms
# receive a comment-only drop-in, preserving their systemd watchdog defaults.
$(OVERLAY_DIR)/etc/systemd/system.conf.d/60-koheron-watchdog.conf: $(OS_PATH)/config/systemd/60-koheron-watchdog.conf FORCE
	@mkdir -p $(dir $@)
	@{ if [ '$(ZYNQ_TYPE)' = zynq ]; then cat "$<"; \
	   else printf '%s\n' '# No Koheron watchdog override for this platform.'; fi; } > $@.tmp
	@cmp -s $@.tmp $@ || mv -f -- $@.tmp $@
	@rm -f -- $@.tmp
	@chmod 0644 $@

# FTDI receive latency (boot enumeration and hotplug)
$(OVERLAY_DIR)/etc/udev/rules.d/99-koheron-ftdi.rules: $(OS_PATH)/config/udev/99-koheron-ftdi.rules
	@mkdir -p $(@D)
	install -m0644 $< $@

# Login banner customization
$(OVERLAY_DIR)/etc/update-motd.d/10-help-text: $(OS_PATH)/config/update-motd.d/10-help-text
	@mkdir -p $(@D)
	install -m0755 $< $@

$(OVERLAY_DIR)/etc/update-motd.d/50-motd-news: $(OS_PATH)/config/update-motd.d/50-motd-news
	@mkdir -p $(@D)
	install -m0755 $< $@

$(OVERLAY_DIR)/etc/update-motd.d/60-unminimize: $(OS_PATH)/config/update-motd.d/60-unminimize
	@mkdir -p $(@D)
	install -m0755 $< $@

$(OVERLAY_DIR)/etc/update-motd.d/91-koheron-info: $(OS_PATH)/config/update-motd.d/91-koheron-info
	@mkdir -p $(@D)
	install -m0755 $< $@

$(OVERLAY_DIR)/etc/motd: $(OS_PATH)/config/etc/motd
	@mkdir -p $(@D)
	install -m0644 $< $@

# grow-rootfs-once
$(OVERLAY_DIR)/usr/local/sbin/grow-rootfs-once: $(OS_PATH)/scripts/grow-rootfs-once
	@mkdir -p $(@D)
	install -m0755 $< $@

# --- copy all (or selected) instruments into overlay; create a stamp ---
COPY_INSTRUMENTS ?=
COPY_INSTR_FILES := $(addprefix $(TMP)/$(BOARD)/instruments/,$(addsuffix .zip,$(COPY_INSTRUMENTS)))

$(OVERLAY_DIR)/usr/local/instruments/.stamp: FORCE $(COPY_INSTR_FILES)
	@mkdir -p $(OVERLAY_DIR)/usr/local/instruments
	@set -e; \
	  keep='$(NAME).zip $(addsuffix .zip,$(COPY_INSTRUMENTS))'; \
	  find $(OVERLAY_DIR)/usr/local/instruments -maxdepth 1 -type f -name '*.zip' | while read -r f; do \
	    b=$$(basename "$$f"); \
	    case " $$keep " in *" $$b "*) ;; *) rm -f "$$f" ;; esac; \
	  done; \
	  if [ -n "$(COPY_INSTR_FILES)" ]; then cp -f $(COPY_INSTR_FILES) $(OVERLAY_DIR)/usr/local/instruments/; fi; \
	  { \
	    printf '%s\n' $(addsuffix .zip,$(COPY_INSTRUMENTS)) | LC_ALL=C sort; \
	    for f in $(COPY_INSTR_FILES); do sha256sum "$$f"; done; \
	  } > $@.tmp
	@cmp -s $@.tmp $@ || mv -f $@.tmp $@
	@rm -f $@.tmp

$(OVERLAY_DIR)/usr/local/instruments/$(NAME).zip: $(TMP_PROJECT_PATH)/$(NAME).zip
	@mkdir -p $(@D)
	install -m0644 $< $@

$(OVERLAY_DIR)/usr/local/instruments/default: FORCE | $(OVERLAY_DIR)/
	# ensure parent dir exists and write default name
	@mkdir -p $(dir $@)
	@printf '%s\n' '$(NAME).zip' > $@.tmp
	@cmp -s $@.tmp $@ || mv -f $@.tmp $@
	@rm -f $@.tmp

# nginx
$(OVERLAY_DIR)/etc/nginx/nginx.conf: $(OS_PATH)/config/nginx.conf
	@mkdir -p $(@D)
	install -m0644 $< $@

$(OVERLAY_DIR)/etc/nginx/sites-available/koheron.conf: $(OS_PATH)/config/nginx-server.conf
	@mkdir -p $(@D)
	install -m0644 $< $@

# Bundle overlay as a single tar the script can explode into /
OVERLAY_FILES := \
  $(OVERLAY_DIR)/usr/local/instruments/.stamp \
  $(OVERLAY_DIR)/usr/local/share/koheron/manifest.txt \
  $(OVERLAY_DIR)/etc/koheron-release \
  $(OVERLAY_DIR)/usr/local/www/.stamp \
  $(OVERLAY_DIR)/usr/local/api/.stamp \
  $(OVERLAY_DIR)/etc/systemd/system/unzip-default-instrument.service \
  $(OVERLAY_DIR)/etc/systemd/system/koheron-server.service \
  $(OVERLAY_DIR)/etc/systemd/system/koheron-server-init.service \
  $(OVERLAY_DIR)/etc/systemd/system/ssh-host-keys.service \
  $(OVERLAY_DIR)/etc/systemd/system/ssh.service.d/host-keys.conf \
  $(OVERLAY_DIR)/etc/systemd/system.conf.d/60-koheron-watchdog.conf \
  $(OVERLAY_DIR)/etc/udev/rules.d/99-koheron-ftdi.rules \
  $(OVERLAY_DIR)/etc/systemd/system/koheron-api.service \
  $(OVERLAY_DIR)/etc/systemd/system/koheron-api.socket \
  $(OVERLAY_DIR)/usr/local/sbin/grow-rootfs-once \
  $(OVERLAY_DIR)/etc/systemd/system/grow-rootfs-once.service \
  $(OVERLAY_DIR)/usr/local/instruments/$(NAME).zip \
  $(OVERLAY_DIR)/usr/local/instruments/default \
  $(OVERLAY_DIR)/etc/nginx/nginx.conf \
  $(OVERLAY_DIR)/etc/nginx/sites-available/koheron.conf \
  $(OVERLAY_DIR)/etc/update-motd.d/10-help-text \
  $(OVERLAY_DIR)/etc/update-motd.d/50-motd-news \
  $(OVERLAY_DIR)/etc/update-motd.d/60-unminimize \
  $(OVERLAY_DIR)/etc/update-motd.d/91-koheron-info \
  $(OVERLAY_DIR)/etc/motd \
  $(OVERLAY_DIR)/etc/systemd/system/nginx.service

EXTLINUX_CONF ?= $(OS_PATH)/extlinux.conf
IMAGE_METADATA_INPUTS := $(BASE_ROOTFS_TAR) $(OS_FILES) $(EXTLINUX_CONF) \
  $(filter-out $(OVERLAY_DIR)/usr/local/share/koheron/manifest.txt $(OVERLAY_DIR)/etc/koheron-release,$(OVERLAY_FILES)) \
  $(ROOTFS_MK) $(CONFIG_MK) $(BOARD_MK) \
  $(OS_PATH)/scripts/build_image.sh $(OS_PATH)/scripts/finalize_rootfs.sh \
  $(OS_PATH)/scripts/chroot_overlay.sh $(OS_PATH)/scripts/toolchain_versions.sh \
  $(wildcard $(VIVADO_PATH)/bin/vivado $(VITIS_PATH)/bin/vitis)
IMAGE_METADATA_SETTINGS := $(TMP_OS_PATH)/.image-metadata-settings
IMAGE_METADATA_KEYS := RELEASE_NAME BUILD_ID BUILD_TIME_UTC NAME BOARD ZYNQ_TYPE \
  LINUX_TAG UBOOT_TAG DTREE_TAG DOCKER_IMAGE GCC_ARCH GCC_VERSION KERNEL_CC \
  UBOOT_CC OS_HOSTCC UBUNTU_VERSION KOHERON_VERSION GIT_COMMIT GIT_BRANCH GIT_TAG \
  GIT_DESCRIBE GIT_DIRTY VIVADO_PATH VITIS_PATH
$(eval $(call build_settings_stamp,$(IMAGE_METADATA_SETTINGS),\
  $$(foreach K,$$(IMAGE_METADATA_KEYS),$$(call build_shell_quote,$$(K)=$$($$(K)))) \
  $$(foreach F,$$(IMAGE_METADATA_INPUTS),$$(call build_shell_quote,INPUT=$$(F)))))

# Both files describe one build and share one generated timestamp/build ID.
$(MANIFEST_TXT) $(OVERLAY_DIR)/etc/koheron-release &: $(IMAGE_METADATA_INPUTS) $(IMAGE_METADATA_SETTINGS) $(OS_PATH)/scripts/write_image_metadata.py
	python3 "$(OS_PATH)/scripts/write_image_metadata.py" "$(IMAGE_METADATA_SETTINGS)" \
	  "$(MANIFEST_TXT)" "$(OVERLAY_DIR)/etc/koheron-release"

$(OVERLAY_TAR): $(OVERLAY_FILES) | $(OVERLAY_DIR)/
	# ensure destination dir for tar exists
	mkdir -p $(@D)
	# Remove obsolete SDK files when reusing an overlay from the Python runtime.
	rm -rf $(OVERLAY_DIR)/etc/uwsgi
	rm -f $(OVERLAY_DIR)/etc/systemd/system/uwsgi.service $(OVERLAY_DIR)/etc/systemd/system/uwsgi.socket \
	  $(OVERLAY_DIR)/usr/local/koheron-server/koheron-server-init.py \
	  $(OVERLAY_DIR)/usr/local/instruments/unzip_default_instrument.sh
	tar -C $(OVERLAY_DIR) \
	    --owner=0 --group=0 --numeric-owner \
	    --mtime='UTC 1970-01-01' \
	    -cf $@ .
	$(call ok,$@)

.PHONY: clean_overlay_rootfs
clean_overlay_rootfs:
	@echo "Cleaning overlay artifacts…"
	@rm -rf $(OVERLAY_DIR) $(OVERLAY_TAR) \
	       $(OVERLAY_DIR)/usr/local/share/koheron/manifest.txt \
	       $(OVERLAY_DIR)/etc/koheron-release \
	       $(OVERLAY_DIR)/usr/local/www/.stamp \
	       $(OVERLAY_DIR)/usr/local/api/.stamp


###############################################################################
# SD CARD IMAGE
###############################################################################

$(RELEASE_ZIP): $(BASE_ROOTFS_TAR) \
  $(OS_FILES) \
  $(OS_PATH)/scripts/build_image.sh \
  $(OS_PATH)/scripts/finalize_rootfs.sh \
  $(OVERLAY_TAR) $(MANIFEST_TXT) $(EXTLINUX_CONF) \
  $(OS_PATH)/scripts/chroot_overlay.sh
	@mkdir -p $(@D)
	@test -s "$(OVERLAY_TAR)" || { echo "Missing overlay tar: $(OVERLAY_TAR)"; exit 1; }
	$(DOCKER_ROOT) env BASE_ROOTFS_TAR="$(BASE_ROOTFS_TAR)" \
		EXTLINUX_CONF="$(EXTLINUX_CONF)" \
		bash $(OS_PATH)/scripts/build_image.sh \
		"$(TMP_PROJECT_PATH)" "$(OS_PATH)" "$(TMP_OS_PATH)" \
		"$(ROOT_TAR_PATH)" "$(OVERLAY_TAR)" "$(QEMU_BIN)" \
		"$(RELEASE_NAME)" "$(BOOT_BIN)"
	$(call ok,$@)

.PHONY: image
image: $(RELEASE_ZIP)

# Flash image on SD card
FLASH_ALLOWED_VENDORS ?= TS-RDF5 TS-RDF5A
FLASH_ALLOWED_MODELS  ?= SD_Transcend Transcend
ifneq ($(origin FLASH_DEVICE),undefined)
export FLASH_DEVICE
endif
ifneq ($(origin FLASH_DEVICES),undefined)
export FLASH_DEVICES
endif

.PHONY: flash
flash: $(PYTHON_REQUIREMENTS_STAMP) $(if $(filter image,$(MAKECMDGOALS)),$(RELEASE_ZIP))
	@test -s "$(RELEASE_ZIP)" || { echo "No release image: $(RELEASE_ZIP). Run make CFG=$(CFG) image first." >&2; exit 1; }
	FLASH_ALLOWED_VENDORS="$(FLASH_ALLOWED_VENDORS)" \
	FLASH_ALLOWED_MODELS="$(FLASH_ALLOWED_MODELS)" \
	$(VENV)/bin/python3 $(OS_PATH)/scripts/flash_all.py $(RELEASE_ZIP)
