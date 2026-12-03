#!/bin/bash
# Beta uses the same patch settings as Stable.
PATCH_CHANNEL=beta exec bash ./src/build/jagjordi.sh "$@"
