#!/bin/bash
# Beta uses the same app and patch settings as Stable.
PATCH_CHANNEL=beta exec bash ./src/build/kazexor.sh "$@"
