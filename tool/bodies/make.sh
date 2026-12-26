#!/bin/sh
# Rebuilds assets/talim-3d/body-data.js. Needs Node and, the first time, the internet.
# The shapes are from MakeHuman, released as CC0: free for any use.
set -e
cd "$(dirname "$0")"
mkdir -p .cache/out
base=https://raw.githubusercontent.com/makehumancommunity/makehuman/master/makehuman/data
for f in 3dobjs/base.obj rigs/default.mhskel rigs/default_weights.mhw $(node targets.js); do
  [ -s ".cache/$(basename "$f")" ] || curl -sSfL -o ".cache/$(basename "$f")" "$base/$f"
done
node build.js male & a=$!
node build.js female & b=$!
wait $a; wait $b
node pack.js
