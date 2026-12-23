/*
 * Copyright (c) 2015-2021 Nicholas Fraser and the MPack authors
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
 * Defines types and functions shared by the MPack reader and writer.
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


PRINT_BYTE_COUNT :: 12

/**
* @defgroup common Tags and Common Elements
*
* Contains types, constants and functions shared by both the encoding
* and decoding portions of MPack.
*
* @{
*/

/* Version information */
VERSION_MAJOR :: 1  /**< The major version number of MPack. */
VERSION_MINOR :: 1  /**< The minor version number of MPack. */
VERSION_PATCH :: 1  /**< The patch version number of MPack. */

/** A number containing the version number of MPack for comparison purposes. */
VERSION :: ((VERSION_MAJOR*10000)+(VERSION_MINOR*100)+VERSION_PATCH)

/** @cond */
/**
* @def MPACK_MAXIMUM_TAG_SIZE
*
* The maximum encoded size of a tag in bytes.
*/
MAXIMUM_TAG_SIZE :: 9

/**
* Error states for MPack objects.
*
* When a reader, writer, or tree is in an error state, all subsequent calls
* are ignored and their return values are nil/zero. You should check whether
* the source is in an error state before using such values.
*/
Error :: enum u32 {
	ok                = 0,  /**< No error. */
	error_io          = 2,  /**< The reader or writer failed to fill or flush, or some other file or socket error occurred. */
	error_invalid     = 3,  /**< The data read is not valid MessagePack. */
	error_unsupported = 4,  /**< The data read is not supported by this configuration of MPack. (See @ref MPACK_EXTENSIONS.) */
	error_type        = 5,  /**< The type or value range did not match what was expected by the caller. */
	error_too_big     = 6,  /**< A read or write was bigger than the maximum size allowed for that operation. */
	error_memory      = 7,  /**< An allocation failure occurred. */
	error_bug         = 8,  /**< The MPack API was used incorrectly. (This will always assert in debug mode.) */
	error_data        = 9,  /**< The contained data is not valid. */
	error_eof         = 10, /**< The reader failed to read because of file or socket EOF */
}

@(default_calling_convention="c", link_prefix="mpack_")
foreign lib {
	/**
	* Converts an MPack error to a string. This function returns an empty
	* string when MPACK_DEBUG is not set.
	*/
	error_to_string :: proc(error: Error) -> cstring ---
}

/**
* Defines the type of a MessagePack tag.
*
* Note that extension types, both user defined and built-in, are represented
* in tags as @ref mpack_type_ext. The value for an extension type is stored
* separately.
*/
Type :: enum u32 {
	missing = 0,  /**< Special type indicating a missing optional value. */
	nil     = 1,  /**< A null value. */
	_bool   = 2,  /**< A boolean (true or false.) */
	_int    = 3,  /**< A 64-bit signed integer. */
	_uint   = 4,  /**< A 64-bit unsigned integer. */
	float   = 5,  /**< A 32-bit IEEE 754 floating point number. */
	double  = 6,  /**< A 64-bit IEEE 754 floating point number. */
	str     = 7,  /**< A string. */
	bin     = 8,  /**< A chunk of binary data. */
	array   = 9,  /**< An array of MessagePack objects. */
	_map    = 10, /**< An ordered map of key/value pairs of MessagePack objects. */
}

@(default_calling_convention="c", link_prefix="mpack_")
foreign lib {
	/**
	* Converts an MPack type to a string. This function returns an empty
	* string when MPACK_DEBUG is not set.
	*/
	type_to_string :: proc(type: Type) -> cstring ---
}

/* Hide internals from documentation */
/** @cond */
Tag :: struct {
	type: Type, /*< The type of value. */

	v: struct #raw_union {
		u: u64,  /*< The value if the type is unsigned int. */
		i: i64,  /*< The value if the type is signed int. */
		b: bool, /*< The value if the type is bool. */
		f: f32,  /*< The value if the type is float. */
		d: f64,  /*< The value if the type is double. */

		/* The number of bytes if the type is str, bin or ext. */
		l: u32,

		/* The element count if the type is an array, or the number of
		key/value pairs if the type is map. */
		n: u32,
	},
}

@(default_calling_convention="c", link_prefix="mpack_")
foreign lib {
	/**
	* Compares two tags with an arbitrary fixed ordering. Returns 0 if the tags are
	* equal, a negative integer if left comes before right, or a positive integer
	* otherwise.
	*
	* \warning The ordering is not guaranteed to be preserved across MPack versions; do
	* not rely on it in persistent data.
	*
	* \warning Floating point numbers are compared bit-for-bit, not using the language's
	* operator==. This means that NaNs with matching representation will compare equal.
	* This behaviour is up for debate; see comments in the definition of mpack_tag_cmp().
	*
	* See mpack_tag_equal() for more information on when tags are considered equal.
	*/
	tag_cmp :: proc(left: Tag, right: Tag) -> i32 ---
}

/** @endcond */



/** @cond */

// Sizes in bytes for the various possible tags
TAG_SIZE_FIXUINT  :: 1
TAG_SIZE_U8       :: 2
TAG_SIZE_U16      :: 3
TAG_SIZE_U32      :: 5
TAG_SIZE_U64      :: 9
TAG_SIZE_FIXINT   :: 1
TAG_SIZE_I8       :: 2
TAG_SIZE_I16      :: 3
TAG_SIZE_I32      :: 5
TAG_SIZE_I64      :: 9
TAG_SIZE_FLOAT    :: 5
TAG_SIZE_DOUBLE   :: 9
TAG_SIZE_FIXARRAY :: 1
TAG_SIZE_ARRAY16  :: 3
TAG_SIZE_ARRAY32  :: 5
TAG_SIZE_FIXMAP   :: 1
TAG_SIZE_MAP16    :: 3
TAG_SIZE_MAP32    :: 5
TAG_SIZE_FIXSTR   :: 1
TAG_SIZE_STR8     :: 2
TAG_SIZE_STR16    :: 3
TAG_SIZE_STR32    :: 5
TAG_SIZE_BIN8     :: 2
TAG_SIZE_BIN16    :: 3
TAG_SIZE_BIN32    :: 5
TAG_SIZE_FIXEXT1  :: 2
TAG_SIZE_FIXEXT2  :: 2
TAG_SIZE_FIXEXT4  :: 2
TAG_SIZE_FIXEXT8  :: 2
TAG_SIZE_FIXEXT16 :: 2
TAG_SIZE_EXT8     :: 3
TAG_SIZE_EXT16    :: 4
TAG_SIZE_EXT32    :: 6

// size in bytes for complete ext types
EXT_SIZE_TIMESTAMP4  :: (TAG_SIZE_FIXEXT4+4)
EXT_SIZE_TIMESTAMP8  :: (TAG_SIZE_FIXEXT8+8)
EXT_SIZE_TIMESTAMP12 :: (TAG_SIZE_EXT8+12)

