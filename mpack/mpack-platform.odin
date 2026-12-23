/*
 * Copyright (c) 2015-2026 Nicholas Fraser and the MPack authors
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy of
 * this software and associated documentation files (the "Software"), to deal in
 * the Software without restriction, including without limitation the rights to
 * use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of
 * the Software, and to permit persons to whom the Software is furnished to do so,
 * subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in all
 * copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS
 * FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR
 * COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER
 * IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN
 * CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
 */

/**
 * @file
 *
 * Abstracts all platform-specific code from MPack and handles configuration
 * options.
 *
 * This verifies the configuration and sets defaults based on the platform,
 * contains implementations of standard C functions when libc is not available,
 * and provides wrappers to all library functions.
 *
 * Documentation for configuration options is available here:
 *
 *     https://ludocode.github.io/mpack/group__config.html
 */
package mpack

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


__STDC_LIMIT_MACROS           :: 1
__STDC_FORMAT_MACROS          :: 1
__STDC_CONSTANT_MACROS        :: 1
HAS_CONFIG                    :: 0
NO_BUILTINS                   :: 0
READER                        :: 1
EXPECT                        :: 1
NODE                          :: 1
WRITER                        :: 1
COMPATIBILITY                 :: 0
EXTENSIONS                    :: 0
CONFORMING                    :: 1
STDLIB                        :: 1
STDIO                         :: 1
FLOAT                         :: 1
DOUBLE                        :: 1
BUILDER                       :: 1
DEBUG                         :: 0
STRINGS                       :: 1
CUSTOM_ASSERT                 :: 0
READ_TRACKING                 :: 0
WRITE_TRACKING                :: 0
OPTIMIZE_FOR_SIZE             :: 0
STACK_SIZE                    :: 4096
BUFFER_SIZE                   :: 4096
PAGE_SIZE                     :: 4096
NODE_PAGE_SIZE                :: PAGE_SIZE
BUILDER_PAGE_SIZE             :: PAGE_SIZE
BUILDER_INTERNAL_STORAGE      :: 0
BUILDER_INTERNAL_STORAGE_SIZE :: 256
NODE_INITIAL_DEPTH            :: 8
NODE_MAX_DEPTH_WITHOUT_MALLOC :: 32
CUSTOM_BREAK                  :: 0
EMIT_INLINE_DEFS              :: 0
AMALGAMATED                   :: 0
RELEASE_VERSION               :: 0
INTERNAL                      :: 0
INT8_MIN                      :: (-128)
INT16_MIN                     :: (-32767-1)
INT32_MIN                     :: (-2147483647-1)
INT_MIN                       :: (-2147483647-1)
INT8_MAX                      :: (127)
INT16_MAX                     :: (32767)
INT32_MAX                     :: max(i32)
INT64_MAX                     :: max(i64)
INT_MAX                       :: 2147483647
UINT8_MAX                     :: (255)
UINT16_MAX                    :: (65535)
UINT32_MAX                    :: max(u32)
UINT64_MAX                    :: max(u64)
UINT_MAX                      :: (2147483647*2+1)
HAS_GENERIC                   :: 1
FINITE_MATH                   :: 0
HAS_STDCKDINT                 :: 0
HAS_OVERFLOW_BUILTINS         :: 1

