# mpack-odin

Odin bindings for [MPack](https://github.com/ludocode/mpack), a C implementation of the MessagePack binary serialization format.

Includes prebuilt shared libraries for:
- `x86_64-linux-gnu` / `aarch64-linux-gnu`
- `x86_64-macos` / `aarch64-macos`
- `x86_64-windows-gnu` / `aarch64-windows-gnu`

## Usage

Import the `mpack` package into your Odin project and place the shared library from `mpack/libs/<target>/` alongside your executable (or on your library search path).

See [`examples/basic.odin`](examples/basic.odin) for a complete encoding and decoding example using `mpack.Writer` and `mpack.Tree`.

> **Note:** Slices returned by `mpack.node_str` and `mpack.node_bin_data` point directly into the `mpack.Tree` buffer. Keep the `Tree` alive until you are done reading them (or clone them before calling `mpack.tree_destroy`).

## Running Examples & Tests

Set `LD_LIBRARY_PATH` (Linux) or `DYLD_LIBRARY_PATH` (macOS) to the matching platform folder in `mpack/libs/`:

```bash
# Run example
LD_LIBRARY_PATH=mpack/libs/x86_64-linux-gnu odin run examples/basic.odin -file

# Run tests
LD_LIBRARY_PATH=mpack/libs/x86_64-linux-gnu odin test tests/
```

## Regenerating Bindings

Bindings are generated using [odin-c-bindgen](https://github.com/karl-zylinski/odin-c-bindgen) from `mpack_src/` and `bindgen.sjson`.

To generate them yourself:
- Have odin, zig, just installed
- Have clang headers

Then:
```bash
just generate
```

This will build the dynamic libraries for all targets.
Then generate the bindings.

## License

MIT — see `LICENSE` and upstream [MPack](https://github.com/ludocode/mpack) license terms.

