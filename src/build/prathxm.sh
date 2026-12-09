#!/bin/bash
# Chess.com using PrathxmOp/Prathxm-Patches.
source ./src/build/utils.sh
morphe_requirements "PrathxmOp/Prathxm-Patches"
get_patches_key "chess-prathxm"
get_apk "com.chess" "chess" "bundle" "universal" || exit 1
MORPHE_STRICT=1 patch "chess" "prathxm"
