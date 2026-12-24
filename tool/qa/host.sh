#!/bin/bash
set -eu
bin=${ANDROID_HOME:-$HOME/Library/Android/sdk}/cmake/3.22.1/bin
"$bin/cmake" -S tool/qa -B .runtime/qa-host -GNinja -DCMAKE_MAKE_PROGRAM="$bin/ninja" -DCMAKE_BUILD_TYPE=Release
"$bin/cmake" --build .runtime/qa-host --target answers -j5
