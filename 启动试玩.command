#!/bin/bash
set -eu
cd "$(dirname "$0")"
if [[ ! -d game/.godot/imported ]]; then
    ./tools/godot --headless --import
fi
exec ./tools/godot
