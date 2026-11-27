zig := "env -u NIX_CFLAGS_COMPILE -u NIX_LDFLAGS -u CPATH -u C_INCLUDE_PATH -u CPLUS_INCLUDE_PATH zig"

default: generate

build:
    {{zig}} build -Dtarget=x86_64-linux-gnu -Doptimize=ReleaseFast --prefix mpack/libs/x86_64-linux-gnu --prefix-lib-dir .
    {{zig}} build -Dtarget=aarch64-linux-gnu -Doptimize=ReleaseFast --prefix mpack/libs/aarch64-linux-gnu --prefix-lib-dir .
    {{zig}} build -Dtarget=x86_64-windows-gnu -Doptimize=ReleaseFast --prefix mpack/libs/x86_64-windows-gnu --prefix-lib-dir .
    {{zig}} build -Dtarget=aarch64-windows-gnu -Doptimize=ReleaseFast --prefix mpack/libs/aarch64-windows-gnu --prefix-lib-dir .
    {{zig}} build -Dtarget=x86_64-macos -Doptimize=ReleaseFast --prefix mpack/libs/x86_64-macos --prefix-lib-dir .
    {{zig}} build -Dtarget=aarch64-macos -Doptimize=ReleaseFast --prefix mpack/libs/aarch64-macos --prefix-lib-dir .

generate: build
    odin build odin-c-bindgen/src -out:bindgen
    ./bindgen "bindgen.sjson"
