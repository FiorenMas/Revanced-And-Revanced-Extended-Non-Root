#!/bin/bash
# Beta uses the same app matrix and patch settings as Stable.
PATCH_CHANNEL=beta exec bash ./src/build/arandomhooman.sh "$@"
