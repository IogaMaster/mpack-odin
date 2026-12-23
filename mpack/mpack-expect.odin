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
 * Declares the MPack static Expect API.
 */
package mpack

import "core:c"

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


@(default_calling_convention="c", link_prefix="mpack_")
foreign lib {
	/**
	* Reads an 8-bit unsigned integer.
	*
	* The underlying type may be an integer type of any size and signedness,
	* as long as the value can be represented in an 8-bit unsigned int.
	*
	* Returns zero if an error occurs.
	*/
	expect_u8 :: proc(reader: ^Reader) -> u8 ---

	/**
	* Reads a 16-bit unsigned integer.
	*
	* The underlying type may be an integer type of any size and signedness,
	* as long as the value can be represented in a 16-bit unsigned int.
	*
	* Returns zero if an error occurs.
	*/
	expect_u16 :: proc(reader: ^Reader) -> u16 ---

	/**
	* Reads a 32-bit unsigned integer.
	*
	* The underlying type may be an integer type of any size and signedness,
	* as long as the value can be represented in a 32-bit unsigned int.
	*
	* Returns zero if an error occurs.
	*/
	expect_u32 :: proc(reader: ^Reader) -> u32 ---

	/**
	* Reads a 64-bit unsigned integer.
	*
	* The underlying type may be an integer type of any size and signedness,
	* as long as the value can be represented in a 64-bit unsigned int.
	*
	* Returns zero if an error occurs.
	*/
	expect_u64 :: proc(reader: ^Reader) -> u64 ---

	/**
	* Reads an 8-bit signed integer.
	*
	* The underlying type may be an integer type of any size and signedness,
	* as long as the value can be represented in an 8-bit signed int.
	*
	* Returns zero if an error occurs.
	*/
	expect_i8 :: proc(reader: ^Reader) -> i8 ---

	/**
	* Reads a 16-bit signed integer.
	*
	* The underlying type may be an integer type of any size and signedness,
	* as long as the value can be represented in a 16-bit signed int.
	*
	* Returns zero if an error occurs.
	*/
	expect_i16 :: proc(reader: ^Reader) -> i16 ---

	/**
	* Reads a 32-bit signed integer.
	*
	* The underlying type may be an integer type of any size and signedness,
	* as long as the value can be represented in a 32-bit signed int.
	*
	* Returns zero if an error occurs.
	*/
	expect_i32 :: proc(reader: ^Reader) -> i32 ---

	/**
	* Reads a 64-bit signed integer.
	*
	* The underlying type may be an integer type of any size and signedness,
	* as long as the value can be represented in a 64-bit signed int.
	*
	* Returns zero if an error occurs.
	*/
	expect_i64 :: proc(reader: ^Reader) -> i64 ---

	/**
	* Reads a number, returning the value as a float. The underlying value can be an
	* integer, float or double; the value is converted to a float.
	*
	* @note Reading a double or a large integer with this function can incur a
	* loss of precision.
	*
	* @throws mpack_error_type if the underlying value is not a float, double or integer.
	*/
	expect_float :: proc(reader: ^Reader) -> f32 ---

	/**
	* Reads a number, returning the value as a double. The underlying value can be an
	* integer, float or double; the value is converted to a double.
	*
	* @note Reading a very large integer with this function can incur a
	* loss of precision.
	*
	* @throws mpack_error_type if the underlying value is not a float, double or integer.
	*/
	expect_double :: proc(reader: ^Reader) -> f64 ---

	/**
	* Reads a float. The underlying value must be a float, not a double or an integer.
	* This ensures no loss of precision can occur.
	*
	* @throws mpack_error_type if the underlying value is not a float.
	*/
	expect_float_strict :: proc(reader: ^Reader) -> f32 ---

	/**
	* Reads a double. The underlying value must be a float or double, not an integer.
	* This ensures no loss of precision can occur.
	*
	* @throws mpack_error_type if the underlying value is not a float or double.
	*/
	expect_double_strict :: proc(reader: ^Reader) -> f64 ---

	/**
	* Reads an 8-bit unsigned integer, ensuring that it falls within the given range.
	*
	* The underlying type may be an integer type of any size and signedness,
	* as long as the value can be represented in an 8-bit unsigned int.
	*
	* Returns min_value if an error occurs.
	*/
	expect_u8_range :: proc(reader: ^Reader, min_value: u8, max_value: u8) -> u8 ---

	/**
	* Reads a 16-bit unsigned integer, ensuring that it falls within the given range.
	*
	* The underlying type may be an integer type of any size and signedness,
	* as long as the value can be represented in a 16-bit unsigned int.
	*
	* Returns min_value if an error occurs.
	*/
	expect_u16_range :: proc(reader: ^Reader, min_value: u16, max_value: u16) -> u16 ---

	/**
	* Reads a 32-bit unsigned integer, ensuring that it falls within the given range.
	*
	* The underlying type may be an integer type of any size and signedness,
	* as long as the value can be represented in a 32-bit unsigned int.
	*
	* Returns min_value if an error occurs.
	*/
	expect_u32_range :: proc(reader: ^Reader, min_value: u32, max_value: u32) -> u32 ---

	/**
	* Reads a 64-bit unsigned integer, ensuring that it falls within the given range.
	*
	* The underlying type may be an integer type of any size and signedness,
	* as long as the value can be represented in a 64-bit unsigned int.
	*
	* Returns min_value if an error occurs.
	*/
	expect_u64_range :: proc(reader: ^Reader, min_value: u64, max_value: u64) -> u64 ---

	/**
	* Reads an 8-bit signed integer, ensuring that it falls within the given range.
	*
	* The underlying type may be an integer type of any size and signedness,
	* as long as the value can be represented in an 8-bit signed int.
	*
	* Returns min_value if an error occurs.
	*/
	expect_i8_range :: proc(reader: ^Reader, min_value: i8, max_value: i8) -> i8 ---

	/**
	* Reads a 16-bit signed integer, ensuring that it falls within the given range.
	*
	* The underlying type may be an integer type of any size and signedness,
	* as long as the value can be represented in a 16-bit signed int.
	*
	* Returns min_value if an error occurs.
	*/
	expect_i16_range :: proc(reader: ^Reader, min_value: i16, max_value: i16) -> i16 ---

	/**
	* Reads a 32-bit signed integer, ensuring that it falls within the given range.
	*
	* The underlying type may be an integer type of any size and signedness,
	* as long as the value can be represented in a 32-bit signed int.
	*
	* Returns min_value if an error occurs.
	*/
	expect_i32_range :: proc(reader: ^Reader, min_value: i32, max_value: i32) -> i32 ---

	/**
	* Reads a 64-bit signed integer, ensuring that it falls within the given range.
	*
	* The underlying type may be an integer type of any size and signedness,
	* as long as the value can be represented in a 64-bit signed int.
	*
	* Returns min_value if an error occurs.
	*/
	expect_i64_range :: proc(reader: ^Reader, min_value: i64, max_value: i64) -> i64 ---

	/**
	* Reads a number, ensuring that it falls within the given range and returning
	* the value as a float. The underlying value can be an integer, float or
	* double; the value is converted to a float.
	*
	* @note Reading a double or a large integer with this function can incur a
	* loss of precision.
	*
	* @throws mpack_error_type if the underlying value is not a float, double or integer.
	*/
	expect_float_range :: proc(reader: ^Reader, min_value: f32, max_value: f32) -> f32 ---

	/**
	* Reads a number, ensuring that it falls within the given range and returning
	* the value as a double. The underlying value can be an integer, float or
	* double; the value is converted to a double.
	*
	* @note Reading a very large integer with this function can incur a
	* loss of precision.
	*
	* @throws mpack_error_type if the underlying value is not a float, double or integer.
	*/
	expect_double_range :: proc(reader: ^Reader, min_value: f64, max_value: f64) -> f64 ---

	/**
	* Reads an unsigned integer, ensuring that it exactly matches the given value.
	*
	* mpack_error_type is raised if the value is not representable as an unsigned
	* integer or if it does not exactly match the given value.
	*/
	expect_uint_match :: proc(reader: ^Reader, value: u64) ---

	/**
	* Reads a signed integer, ensuring that it exactly matches the given value.
	*
	* mpack_error_type is raised if the value is not representable as a signed
	* integer or if it does not exactly match the given value.
	*/
	expect_int_match :: proc(reader: ^Reader, value: i64) ---

	/**
	* Reads a nil, raising @ref mpack_error_type if the value is not nil.
	*/
	expect_nil :: proc(reader: ^Reader) ---

	/**
	* Reads a boolean.
	*
	* @note Integers will raise mpack_error_type; the value must be strictly a boolean.
	*/
	expect_bool :: proc(reader: ^Reader) -> bool ---

	/**
	* Reads a boolean, raising @ref mpack_error_type if its value is not @c true.
	*/
	expect_true :: proc(reader: ^Reader) ---

	/**
	* Reads a boolean, raising @ref mpack_error_type if its value is not @c false.
	*/
	expect_false :: proc(reader: ^Reader) ---

	/**
	* Reads the start of a map, returning its element count.
	*
	* A number of values follow equal to twice the element count of the map,
	* alternating between keys and values. @ref mpack_done_map() must be called
	* once all elements have been read.
	*
	* @note Maps in JSON are unordered, so it is recommended not to expect
	* a specific ordering for your map values in case your data is converted
	* to/from JSON.
	*
	* @warning This call is dangerous! It does not have a size limit, and it
	* does not have any way of checking whether there is enough data in the
	* message (since the data could be coming from a stream.) When looping
	* through the map's contents, you must check for errors on each iteration
	* of the loop. Otherwise an attacker could craft a message declaring a map
	* of a billion elements which would throw your parsing code into an
	* infinite loop! You should strongly consider using mpack_expect_map_max()
	* with a safe maximum size instead.
	*
	* @throws mpack_error_type if the value is not a map.
	*/
	expect_map :: proc(reader: ^Reader) -> u32 ---

	/**
	* Reads the start of a map with a number of elements in the given range, returning
	* its element count.
	*
	* A number of values follow equal to twice the element count of the map,
	* alternating between keys and values. @ref mpack_done_map() must be called
	* once all elements have been read.
	*
	* @note Maps in JSON are unordered, so it is recommended not to expect
	* a specific ordering for your map values in case your data is converted
	* to/from JSON.
	*
	* min_count is returned if an error occurs.
	*
	* @throws mpack_error_type if the value is not a map or if its size does
	* not fall within the given range.
	*/
	expect_map_range :: proc(reader: ^Reader, min_count: u32, max_count: u32) -> u32 ---

	/**
	* Reads the start of a map of the exact size given.
	*
	* A number of values follow equal to twice the element count of the map,
	* alternating between keys and values. @ref mpack_done_map() must be called
	* once all elements have been read.
	*
	* @note Maps in JSON are unordered, so it is recommended not to expect
	* a specific ordering for your map values in case your data is converted
	* to/from JSON.
	*
	* @throws mpack_error_type if the value is not a map or if its size
	* does not match the given count.
	*/
	expect_map_match :: proc(reader: ^Reader, count: u32) ---

	/**
	* Reads a nil node or the start of a map, returning whether a map was
	* read and placing its number of key/value pairs in count.
	*
	* If a map was read, a number of values follow equal to twice the element count
	* of the map, alternating between keys and values. @ref mpack_done_map() should
	* also be called once all elements have been read (only if a map was read.)
	*
	* @note Maps in JSON are unordered, so it is recommended not to expect
	* a specific ordering for your map values in case your data is converted
	* to/from JSON.
	*
	* @warning This call is dangerous! It does not have a size limit, and it
	* does not have any way of checking whether there is enough data in the
	* message (since the data could be coming from a stream.) When looping
	* through the map's contents, you must check for errors on each iteration
	* of the loop. Otherwise an attacker could craft a message declaring a map
	* of a billion elements which would throw your parsing code into an
	* infinite loop! You should strongly consider using mpack_expect_map_max_or_nil()
	* with a safe maximum size instead.
	*
	* @returns @c true if a map was read successfully; @c false if nil was read
	*     or an error occurred.
	* @throws mpack_error_type if the value is not a nil or map.
	*/
	expect_map_or_nil :: proc(reader: ^Reader, count: ^u32) -> bool ---

	/**
	* Reads a nil node or the start of a map with a number of elements at most
	* max_count, returning whether a map was read and placing its number of
	* key/value pairs in count.
	*
	* If a map was read, a number of values follow equal to twice the element count
	* of the map, alternating between keys and values. @ref mpack_done_map() should
	* anlso be called once all elements have been read (only if a map was read.)
	*
	* @note Maps in JSON are unordered, so it is recommended not to expect
	* a specific ordering for your map values in case your data is converted
	* to/from JSON. Consider using mpack_expect_key_cstr() or mpack_expect_key_uint()
	* to switch on the key; see @ref docs/expect.md for examples.
	*
	* @returns @c true if a map was read successfully; @c false if nil was read
	*     or an error occurred.
	* @throws mpack_error_type if the value is not a nil or map.
	*/
	expect_map_max_or_nil :: proc(reader: ^Reader, max_count: u32, count: ^u32) -> bool ---

	/**
	* Reads the start of an array, returning its element count.
	*
	* A number of values follow equal to the element count of the array.
	* @ref mpack_done_array() must be called once all elements have been read.
	*
	* @warning This call is dangerous! It does not have a size limit, and it
	* does not have any way of checking whether there is enough data in the
	* message (since the data could be coming from a stream.) When looping
	* through the array's contents, you must check for errors on each iteration
	* of the loop. Otherwise an attacker could craft a message declaring an array
	* of a billion elements which would throw your parsing code into an
	* infinite loop! You should strongly consider using mpack_expect_array_max()
	* with a safe maximum size instead.
	*/
	expect_array :: proc(reader: ^Reader) -> u32 ---

	/**
	* Reads the start of an array with a number of elements in the given range,
	* returning its element count.
	*
	* A number of values follow equal to the element count of the array.
	* @ref mpack_done_array() must be called once all elements have been read.
	*
	* min_count is returned if an error occurs.
	*
	* @throws mpack_error_type if the value is not an array or if its size does
	* not fall within the given range.
	*/
	expect_array_range :: proc(reader: ^Reader, min_count: u32, max_count: u32) -> u32 ---

	/**
	* Reads the start of an array of the exact size given.
	*
	* A number of values follow equal to the element count of the array.
	* @ref mpack_done_array() must be called once all elements have been read.
	*
	* @throws mpack_error_type if the value is not an array or if its size does
	* not match the given count.
	*/
	expect_array_match :: proc(reader: ^Reader, count: u32) ---

	/**
	* Reads a nil node or the start of an array, returning whether an array was
	* read and placing its number of elements in count.
	*
	* If an array was read, a number of values follow equal to the element count
	* of the array. @ref mpack_done_array() should also be called once all elements
	* have been read (only if an array was read.)
	*
	* @warning This call is dangerous! It does not have a size limit, and it
	* does not have any way of checking whether there is enough data in the
	* message (since the data could be coming from a stream.) When looping
	* through the array's contents, you must check for errors on each iteration
	* of the loop. Otherwise an attacker could craft a message declaring an array
	* of a billion elements which would throw your parsing code into an
	* infinite loop! You should strongly consider using mpack_expect_array_max_or_nil()
	* with a safe maximum size instead.
	*
	* @returns @c true if an array was read successfully; @c false if nil was read
	*     or an error occurred.
	* @throws mpack_error_type if the value is not a nil or array.
	*/
	expect_array_or_nil :: proc(reader: ^Reader, count: ^u32) -> bool ---

	/**
	* Reads a nil node or the start of an array with a number of elements at most
	* max_count, returning whether an array was read and placing its number of
	* key/value pairs in count.
	*
	* If an array was read, a number of values follow equal to the element count
	* of the array. @ref mpack_done_array() should also be called once all elements
	* have been read (only if an array was read.)
	*
	* @returns @c true if an array was read successfully; @c false if nil was read
	*     or an error occurred.
	* @throws mpack_error_type if the value is not a nil or array.
	*/
	expect_array_max_or_nil :: proc(reader: ^Reader, max_count: u32, count: ^u32) -> bool ---
	expect_array_alloc_impl :: proc(reader: ^Reader, element_size: c.size_t, max_count: u32, out_count: ^u32, allow_nil: bool) -> rawptr ---

	/**
	* Reads the start of a string, returning its size in bytes.
	*
	* The bytes follow and must be read separately with mpack_read_bytes()
	* or mpack_read_bytes_inplace(). mpack_done_str() must be called
	* once all bytes have been read.
	*
	* NUL bytes are allowed in the string, and no encoding checks are done.
	*
	* mpack_error_type is raised if the value is not a string.
	*/
	expect_str :: proc(reader: ^Reader) -> u32 ---

	/**
	* Reads a string of at most the given size, writing it into the
	* given buffer and returning its size in bytes.
	*
	* This does not add a null-terminator! Use mpack_expect_cstr() to
	* add a null-terminator.
	*
	* NUL bytes are allowed in the string, and no encoding checks are done.
	*/
	expect_str_buf :: proc(reader: ^Reader, buf: cstring, bufsize: c.size_t) -> c.size_t ---

	/**
	* Reads a string into the given buffer, ensuring it is a valid UTF-8 string
	* and returning its size in bytes.
	*
	* This does not add a null-terminator! Use mpack_expect_utf8_cstr() to
	* add a null-terminator.
	*
	* This does not accept any UTF-8 variant such as Modified UTF-8, CESU-8 or
	* WTF-8. Only pure UTF-8 is allowed.
	*
	* NUL bytes are allowed in the string (as they are in UTF-8.)
	*
	* Raises mpack_error_too_big if there is not enough room for the string.
	* Raises mpack_error_type if the value is not a string or is not a valid UTF-8 string.
	*/
	expect_utf8 :: proc(reader: ^Reader, buf: cstring, bufsize: c.size_t) -> c.size_t ---

	/**
	* Reads a string, ensuring it exactly matches the given string.
	*
	* Remember that maps are unordered in JSON. Don't use this for map keys
	* unless the map has only a single key!
	*/
	expect_str_match :: proc(reader: ^Reader, str: cstring, length: c.size_t) ---

	/**
	* Reads a string into the given buffer, ensures it has no null bytes,
	* and adds a null-terminator at the end.
	*
	* Raises mpack_error_too_big if there is not enough room for the string and null-terminator.
	* Raises mpack_error_type if the value is not a string or contains a null byte.
	*/
	expect_cstr :: proc(reader: ^Reader, buf: cstring, size: c.size_t) ---

	/**
	* Reads a string into the given buffer, ensures it is a valid UTF-8 string
	* without NUL characters, and adds a null-terminator at the end.
	*
	* This does not accept any UTF-8 variant such as Modified UTF-8, CESU-8 or
	* WTF-8. Only pure UTF-8 is allowed, but without the NUL character, since
	* it cannot be represented in a null-terminated string.
	*
	* Raises mpack_error_too_big if there is not enough room for the string and null-terminator.
	* Raises mpack_error_type if the value is not a string or is not a valid UTF-8 string.
	*/
	expect_utf8_cstr :: proc(reader: ^Reader, buf: cstring, size: c.size_t) ---

	/**
	* Reads a string with the given total maximum size (including space for a
	* null-terminator), allocates storage for it, ensures it has no null-bytes,
	* and adds a null-terminator at the end. You assume ownership of the
	* returned pointer if reading succeeds.
	*
	* The allocated string must be freed with MPACK_FREE() (or simply free()
	* if MPack's allocator hasn't been customized.)
	*
	* @throws mpack_error_too_big If the string plus null-terminator is larger than the given maxsize.
	* @throws mpack_error_type If the value is not a string or contains a null byte.
	*/
	expect_cstr_alloc :: proc(reader: ^Reader, maxsize: c.size_t) -> cstring ---

	/**
	* Reads a string with the given total maximum size (including space for a
	* null-terminator), allocates storage for it, ensures it is valid UTF-8
	* with no null-bytes, and adds a null-terminator at the end. You assume
	* ownership of the returned pointer if reading succeeds.
	*
	* The length in bytes of the string, not including the null-terminator,
	* will be written to size.
	*
	* This does not accept any UTF-8 variant such as Modified UTF-8, CESU-8 or
	* WTF-8. Only pure UTF-8 is allowed, but without the NUL character, since
	* it cannot be represented in a null-terminated string.
	*
	* The allocated string must be freed with MPACK_FREE() (or simply free()
	* if MPack's allocator hasn't been customized.)
	* if you want a null-terminator.
	*
	* @throws mpack_error_too_big If the string plus null-terminator is larger
	*     than the given maxsize.
	* @throws mpack_error_type If the value is not a string or contains
	*     invalid UTF-8 or a null byte.
	*/
	expect_utf8_cstr_alloc :: proc(reader: ^Reader, maxsize: c.size_t) -> cstring ---

	/**
	* Reads the start of a binary blob, returning its size in bytes.
	*
	* The bytes follow and must be read separately with mpack_read_bytes()
	* or mpack_read_bytes_inplace(). @ref mpack_done_bin() must be called
	* once all bytes have been read.
	*
	* mpack_error_type is raised if the value is not a binary blob.
	*/
	expect_bin :: proc(reader: ^Reader) -> u32 ---

	/**
	* Reads a binary blob into the given buffer, returning its size in bytes.
	*
	* For compatibility, this will accept if the underlying type is string or
	* binary (since in MessagePack 1.0, strings and binary data were combined
	* under the "raw" type which became string in 1.1.)
	*/
	expect_bin_buf :: proc(reader: ^Reader, buf: cstring, size: c.size_t) -> c.size_t ---

	/**
	* Reads a binary blob with the exact given size into the given buffer.
	*
	* For compatibility, this will accept if the underlying type is string or
	* binary (since in MessagePack 1.0, strings and binary data were combined
	* under the "raw" type which became string in 1.1.)
	*
	* @throws mpack_error_type if the value is not a binary blob or if its size
	* does not match.
	*/
	expect_bin_size_buf :: proc(reader: ^Reader, buf: cstring, size: u32) ---

	/**
	* Reads a binary blob with the given total maximum size, allocating storage for it.
	*/
	expect_bin_alloc :: proc(reader: ^Reader, maxsize: c.size_t, size: ^c.size_t) -> cstring ---

	/**
	* Reads a MessagePack object header (an MPack tag), expecting it to exactly
	* match the given tag.
	*
	* If the type is compound (i.e. is a map, array, string, binary or
	* extension type), additional reads are required to get the contained
	* data, and the corresponding done function must be called when done.
	*
	* @throws mpack_error_type if the tag does not match
	*
	* @see mpack_read_bytes()
	* @see mpack_done_array()
	* @see mpack_done_map()
	* @see mpack_done_str()
	* @see mpack_done_bin()
	* @see mpack_done_ext()
	*/
	expect_tag :: proc(reader: ^Reader, tag: Tag) ---

	/**
	* Expects a string matching one of the strings in the given array,
	* returning its array index.
	*
	* If the value does not match any of the given strings,
	* @ref mpack_error_type is flagged. Use mpack_expect_enum_optional()
	* if you want to allow other values than the given strings.
	*
	* If any error occurs or the reader is in an error state, @a count
	* is returned.
	*
	* This can be used to quickly parse a string into an enum when the
	* enum values range from 0 to @a count-1. If the last value in the
	* enum is a special "count" value, it can be passed as the count,
	* and the return value can be cast directly to the enum type.
	*
	* @code{.c}
	* typedef enum           { APPLE ,  BANANA ,  ORANGE , COUNT} fruit_t;
	* const char* fruits[] = {"apple", "banana", "orange"};
	*
	* fruit_t fruit = (fruit_t)mpack_expect_enum(reader, fruits, COUNT);
	* @endcode
	*
	* See @ref docs/expect.md for more examples.
	*
	* The maximum string length is the size of the buffer (strings are read in-place.)
	*
	* @param reader The reader
	* @param strings An array of expected strings of length count
	* @param count The number of strings
	* @return The index of the matched string, or @a count in case of error
	*/
	expect_enum :: proc(reader: ^Reader, strings: [^]cstring, count: c.size_t) -> c.size_t ---

	/**
	* Expects a string matching one of the strings in the given array
	* returning its array index, or @a count if no strings match.
	*
	* If the value is not a string, or it does not match any of the
	* given strings, @a count is returned and no error is flagged.
	*
	* If any error occurs or the reader is in an error state, @a count
	* is returned.
	*
	* This can be used to quickly parse a string into an enum when the
	* enum values range from 0 to @a count-1. If the last value in the
	* enum is a special "count" value, it can be passed as the count,
	* and the return value can be cast directly to the enum type.
	*
	* @code{.c}
	* typedef enum           { APPLE ,  BANANA ,  ORANGE , COUNT} fruit_t;
	* const char* fruits[] = {"apple", "banana", "orange"};
	*
	* fruit_t fruit = (fruit_t)mpack_expect_enum_optional(reader, fruits, COUNT);
	* @endcode
	*
	* See @ref docs/expect.md for more examples.
	*
	* The maximum string length is the size of the buffer (strings are read in-place.)
	*
	* @param reader The reader
	* @param strings An array of expected strings of length count
	* @param count The number of strings
	*
	* @return The index of the matched string, or @a count if it does not
	* match or an error occurs
	*/
	expect_enum_optional :: proc(reader: ^Reader, strings: [^]cstring, count: c.size_t) -> c.size_t ---

	/**
	* Expects an unsigned integer map key between 0 and count-1, marking it
	* as found in the given bool array and returning it.
	*
	* This is a helper for switching among int keys in a map. It is
	* typically used with an enum to define the key values. It should
	* be called in the expression of a switch() statement. See @ref
	* docs/expect.md for an example.
	*
	* The found array must be cleared before expecting the first key. If the
	* flag for a given key is already set when found (i.e. the map contains a
	* duplicate key), mpack_error_invalid is flagged.
	*
	* If the key is not a non-negative integer, or if the key is @a count or
	* larger, @a count is returned and no error is flagged. If you want an error
	* on unrecognized keys, flag an error in the default case in your switch;
	* otherwise you must call mpack_discard() to discard its content.
	*
	* @param reader The reader
	* @param found An array of bool flags of length count
	* @param count The number of values in the found array, and one more than the
	*              maximum allowed key
	*
	* @see @ref docs/expect.md
	*/
	expect_key_uint :: proc(reader: ^Reader, found: [^]bool, count: c.size_t) -> c.size_t ---

	/**
	* Expects a string map key matching one of the strings in the given key list,
	* marking it as found in the given bool array and returning its index.
	*
	* This is a helper for switching among string keys in a map. It is
	* typically used with an enum with names matching the strings in the
	* array to define the key indices. It should be called in the expression
	* of a switch() statement. See @ref docs/expect.md for an example.
	*
	* The found array must be cleared before expecting the first key. If the
	* flag for a given key is already set when found (i.e. the map contains a
	* duplicate key), mpack_error_invalid is flagged.
	*
	* If the key is unrecognized, count is returned and no error is flagged. If
	* you want an error on unrecognized keys, flag an error in the default case
	* in your switch; otherwise you must call mpack_discard() to discard its content.
	*
	* The maximum key length is the size of the buffer (keys are read in-place.)
	*
	* @param reader The reader
	* @param keys An array of expected string keys of length count
	* @param found An array of bool flags of length count
	* @param count The number of values in the keys and found arrays
	*
	* @see @ref docs/expect.md
	*/
	expect_key_cstr :: proc(reader: ^Reader, keys: [^]cstring, found: [^]bool, count: c.size_t) -> c.size_t ---
}

