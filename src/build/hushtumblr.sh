#!/bin/bash
# Tumblr using SysAdminDoc/HushTumblr.
source ./src/build/utils.sh
morphe_requirements "SysAdminDoc/HushTumblr"
get_patches_key "tumblr-hushtumblr"
get_apk "com.tumblr" "tumblr" "bundle" "universal" "120-640dpi" || exit 1
MORPHE_STRICT=1 patch "tumblr" "hushtumblr"
