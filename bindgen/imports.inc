when ODIN_OS == .Windows {
	when ODIN_ARCH == .amd64 {
		when #config(MPACK_WINDOWS_GNU, false) {
			when #config(MPACK_SHARED, false) {
				foreign import lib "lib/x86_64-windows-gnu/mpack.dll"
			} else {
				foreign import lib "lib/x86_64-windows-gnu/mpack.lib"
			}
		} else {
			when #config(MPACK_SHARED, false) {
				foreign import lib "lib/x86_64-windows-msvc/mpack.dll"
			} else {
				foreign import lib "lib/x86_64-windows-msvc/mpack.lib"
			}
		}
	} else when ODIN_ARCH == .arm64 {
		when #config(MPACK_WINDOWS_GNU, false) {
			when #config(MPACK_SHARED, false) {
				foreign import lib "lib/aarch64-windows-gnu/mpack.dll"
			} else {
				foreign import lib "lib/aarch64-windows-gnu/mpack.lib"
			}
		} else {
			when #config(MPACK_SHARED, false) {
				foreign import lib "lib/aarch64-windows-msvc/mpack.dll"
			} else {
				foreign import lib "lib/aarch64-windows-msvc/mpack.lib"
			}
		}
	}
} else when ODIN_OS == .Linux {
	when ODIN_ARCH == .amd64 {
		when #config(MPACK_SHARED, false) {
			foreign import lib "lib/x86_64-linux-gnu/libmpack.so"
		} else {
			foreign import lib "lib/x86_64-linux-gnu/libmpack.a"
		}
	} else when ODIN_ARCH == .arm64 {
		when #config(MPACK_SHARED, false) {
			foreign import lib "lib/aarch64-linux-gnu/libmpack.so"
		} else {
			foreign import lib "lib/aarch64-linux-gnu/libmpack.a"
		}
	}
} else when ODIN_OS == .Darwin {
	when ODIN_ARCH == .amd64 {
		when #config(MPACK_SHARED, false) {
			foreign import lib "lib/x86_64-macos/libmpack.dylib"
		} else {
			foreign import lib "lib/x86_64-macos/libmpack.a"
		}
	} else when ODIN_ARCH == .arm64 {
		when #config(MPACK_SHARED, false) {
			foreign import lib "lib/aarch64-macos/libmpack.dylib"
		} else {
			foreign import lib "lib/aarch64-macos/libmpack.a"
		}
	}
}
