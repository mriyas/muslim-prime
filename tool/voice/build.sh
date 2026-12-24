#!/bin/bash
set -eu
sdk=${ANDROID_HOME:-$HOME/Library/Android/sdk}
cmake="$sdk/cmake/3.22.1/bin/cmake"
ndk="$sdk/ndk/28.2.13676358"
"$cmake" -S tool/voice -B .runtime/native -GNinja -DCMAKE_MAKE_PROGRAM="$sdk/cmake/3.22.1/bin/ninja" -DCMAKE_TOOLCHAIN_FILE="$ndk/build/cmake/android.toolchain.cmake" -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-24 -DCMAKE_BUILD_TYPE=Release -DANDROID_STL=c++_static
"$cmake" --build .runtime/native --target prime -j4
"$ndk/toolchains/llvm/prebuilt/darwin-x86_64/bin/llvm-strip" .runtime/native/libprime.so -o android/app/src/main/jniLibs/arm64-v8a/libprime.so
