#!/bin/bash
# Beta uses the same Android Auto patch settings as Stable.
PATCH_CHANNEL=beta exec bash ./src/build/gearhead.sh "$@"
