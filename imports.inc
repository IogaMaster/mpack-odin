when ODIN_OS == .Windows {
	when ODIN_ARCH == .amd64 {
		foreign import lib "libs/x86_64-windows-gnu/mpack.lib"
	} else when ODIN_ARCH == .arm64 {
		foreign import lib "libs/aarch64-windows-gnu/mpack.lib"
	}
} else when ODIN_OS == .Darwin {
	when ODIN_ARCH == .amd64 {
		foreign import lib "libs/x86_64-macos/libmpack.dylib"
	} else when ODIN_ARCH == .arm64 {
		foreign import lib "libs/aarch64-macos/libmpack.dylib"
	}
} else when ODIN_OS == .Linux {
	when ODIN_ARCH == .amd64 {
		foreign import lib "libs/x86_64-linux-gnu/libmpack.so"
	} else when ODIN_ARCH == .arm64 {
		foreign import lib "libs/aarch64-linux-gnu/libmpack.so"
	}
}
