package build

import "core:fmt"
import "core:os"
import "core:path/filepath"
import "core:strings"

import "shared:tyr"

DEPS := []tyr.Dependency {
	tyr.make_github_dep("mpack_src", "ludocode/mpack"),
	tyr.make_github_dep("bindgen", "karl-zylinski/odin-c-bindgen"),
}

TARGETS := []string {
	"x86_64-linux-gnu",
	"aarch64-linux-gnu",
	"x86_64-macos",
	"aarch64-macos",
	"x86_64-windows-gnu",
	"aarch64-windows-gnu",
}

main :: proc() {
	tyr.rebuild()
	tyr.resolve(DEPS)

	config := tyr.default_build_config()
	config.name = "bindgen"
	config.root = ".tyr/deps/bindgen/src"
	bindgen := tyr.build(config)

	if has := tyr.get_flag("clean"); has do tyr.clean()
	if value, has := tyr.get_positional(); has {
		if value == "bindgen" do tyr.run(bindgen, "bindgen")
		if value == "libs" do build_libs()
		if value == "example" {
			if v, has_v := tyr.get_positional(1); has_v do build_and_run_example(v)
		}
	}
}

build_and_run_example :: proc(example: string) {
	config := tyr.default_build_config()
	config.name = example
	config.root, _ = filepath.join({"examples", example})
	example_bin := tyr.build(config)
	tyr.run(example_bin)
}

build_libs :: proc() {
	root, _ := os.get_working_directory(context.temp_allocator)
	srcs, _ := filepath.glob(
		fmt.tprintf("%s/.tyr/deps/mpack_src/src/mpack/*.c", root),
		context.temp_allocator,
	)
	inc := fmt.tprintf("-I%s/.tyr/deps/mpack_src/src/mpack", root)
	clean_env := []string {
		fmt.tprintf("PATH=%s", os.get_env("PATH", context.temp_allocator)),
		fmt.tprintf("HOME=%s", os.get_env("HOME", context.temp_allocator)),
	}

	for t in TARGETS do for mode in ([]string{"-static", "-dynamic"}) {
		dir := fmt.tprintf("mpack/lib/%s", t)
		_ = os.make_directory_all(dir)

		cmd := make([dynamic]string, context.temp_allocator)
		append(&cmd, "zig", "build-lib", mode, "--name", "mpack", "-target", t, "-O", "ReleaseFast", "-fstrip", "-lc", "-DNDEBUG", inc)
		append(&cmd, ..srcs)

		if state, _, err_out, err := os.process_exec({command = cmd[:], working_dir = dir, env = clean_env}, context.temp_allocator); err != nil || state.exit_code != 0 {
			fmt.eprintln(t, mode, string(err_out))
			os.exit(1)
		}
	}
}
