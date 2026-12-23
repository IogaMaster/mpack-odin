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
	"x86_64-windows-msvc",
	"aarch64-windows-msvc",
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
	winsdk := os.get_env("WINSDK", context.temp_allocator)
	if winsdk == "" {
		winsdk = fmt.tprintf("%s/.tyr/winsdk", root)
	}

	srcs, _ := filepath.glob(
		fmt.tprintf("%s/.tyr/deps/mpack_src/src/mpack/*.c", root),
		context.temp_allocator,
	)
	inc := fmt.tprintf("-I%s/.tyr/deps/mpack_src/src/mpack", root)
	clean_env := []string {
		fmt.tprintf("PATH=%s", os.get_env("PATH", context.temp_allocator)),
		fmt.tprintf("HOME=%s", os.get_env("HOME", context.temp_allocator)),
		fmt.tprintf("WINSDK=%s", winsdk),
	}

	for t in TARGETS do for mode in ([]string{"-static", "-dynamic"}) {
		fmt.printfln("Compiling {} for {}...", mode, t)
		dir := fmt.tprintf("mpack/lib/%s", t)
		_ = os.make_directory_all(dir)

		is_msvc := strings.contains(t, "windows-msvc")
		arch := strings.has_prefix(t, "aarch64") ? "arm64" : "x64"

		if is_msvc && !os.exists(fmt.tprintf("%s/crt/include", winsdk)) {
			xwin_cmd := []string{"xwin", "--accept-license", "--arch", "x86_64,aarch64", "splat", "--preserve-ms-arch-notation", "--output", winsdk}
			if state, _, err_out, err := os.process_exec({command = xwin_cmd, env = clean_env}, context.temp_allocator); err != nil || state.exit_code != 0 {
				fmt.eprintln("xwin failed:", string(err_out))
				os.exit(1)
			}
		}

		cmd := make([dynamic]string, context.temp_allocator)
		append(&cmd, "zig", "build-lib", mode, "--name", "mpack", "-target", t, "-O", "ReleaseFast", "-fstrip", "-lc", "-DNDEBUG")

		libc_path := ""
		if is_msvc {
			tyr_dir := fmt.tprintf("%s/.tyr", root)
			_ = os.make_directory_all(tyr_dir)
			libc_path = fmt.tprintf("%s/libc-%s.txt", tyr_dir, t)
			libc_cfg := fmt.tprintf("include_dir=%s/sdk/include/ucrt\n" + "sys_include_dir=%s/crt/include\n" + "crt_dir=%s/sdk/lib/ucrt/%s\n" + "msvc_lib_dir=%s/crt/lib/%s\n" + "kernel32_lib_dir=%s/sdk/lib/um/%s\n" + "cc_dir=\n" + "darwin_sdk_dir=\n", winsdk, winsdk, winsdk, arch, winsdk, arch, winsdk, arch)
			_ = os.write_entire_file(libc_path, transmute([]u8)libc_cfg)
			append(&cmd, "--libc", libc_path)
			append(&cmd, fmt.tprintf("-I%s/sdk/include/shared", winsdk), fmt.tprintf("-I%s/sdk/include/um", winsdk), fmt.tprintf("-L%s/crt/lib/%s", winsdk, arch), fmt.tprintf("-L%s/sdk/lib/ucrt/%s", winsdk, arch), fmt.tprintf("-L%s/sdk/lib/um/%s", winsdk, arch))
		}

		append(&cmd, inc)
		append(&cmd, ..srcs)

		state, _, err_out, err := os.process_exec({command = cmd[:], working_dir = dir, env = clean_env}, context.temp_allocator)
		if libc_path != "" {
			_ = os.remove(libc_path)
		}
		if err != nil || state.exit_code != 0 {
			fmt.eprintln(t, mode, string(err_out))
			os.exit(1)
		}
	}
}
