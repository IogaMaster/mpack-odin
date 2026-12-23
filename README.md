# mpack-odin

Odin bindings for [MPack](https://github.com/ludocode/mpack), a C implementation of the MessagePack binary serialization format.

Includes prebuilt static and shared libraries for:
- `x86_64-linux-gnu` / `aarch64-linux-gnu`
- `x86_64-macos` / `aarch64-macos`
- `x86_64-windows-gnu` / `aarch64-windows-gnu`
- `x86_64-windows-msvc` / `aarch64-windows-msvc`

## Usage

**Using `mpack` is completely build-system independent.** Because prebuilt libraries are included in `mpack/lib/`, you do not need `tyr`, `zig`, or a C compiler to use this package in your project—just copy or vendor the `mpack/` folder (or pull it with your preferred package manager) and import it into your Odin code.

If you are using [tyr](https://github.com/IogaMaster/tyr), you can add it to your `DEPS`:

```odin
DEPS := []tyr.Dependency{
    tyr.make_github_dep("mpack", "IogaMaster/mpack-odin", subdir = "mpack"),
}
```

Static libraries (`libmpack.a` / `mpack.lib`) are linked by default. If you prefer dynamic linking, compile with `-define:MPACK_SHARED=true` and place the matching shared library from `mpack/lib/<target>/` alongside your executable (or on your library search path).
Windows defaults to the `msvc` build, if you want the `GNU` build, compile with `-define:MPACK_WINDOWS_GNU=true`.

See [`examples/basic/main.odin`](examples/basic/main.odin) for a complete encoding and decoding example using `mpack.Writer` and `mpack.Tree`.

> **Note:** Slices returned by `mpack.node_str` and `mpack.node_bin_data` point directly into the `mpack.Tree` buffer. Keep the `Tree` alive until you are done reading them (or clone them before calling `mpack.tree_destroy`).

## Regenerating Libraries & Bindings

`tyr` and `zig` are **only** required if you want to rebuild the C libraries or regenerate the Odin bindings yourself.

Bindings are generated with [odin-c-bindgen](https://github.com/karl-zylinski/odin-c-bindgen) using `bindgen/bindgen.sjson`. Dependencies (`mpack` and `odin-c-bindgen`) are fetched automatically by [tyr](https://github.com/IogaMaster/tyr).

Requirements:
- `odin` and `tyr`
- `zig` (to cross-compile the C libraries)
- `libclang` headers (for `odin-c-bindgen`)

Build the libraries and regenerate the bindings:

```bash
# First time only, compile the build script:
odin build build.odin -file

# Cross-compile static and shared libraries into mpack/lib/<target>/
./build libs

# Regenerate the Odin bindings
./build bindgen

# (Optional) Build and run an example via tyr:
./build example basic
```

## License

MIT — see `LICENSE` and upstream [MPack](https://github.com/ludocode/mpack) license terms.
