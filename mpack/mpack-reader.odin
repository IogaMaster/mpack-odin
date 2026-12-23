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
 * Declares the core MPack Tag Reader.
 */
package mpack

import "core:c"
import "core:c/libc"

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


// The denominator to determine whether a read is a small
// fraction of the buffer size.
READER_SMALL_FRACTION_DENOMINATOR :: 32

/**
* @defgroup reader Reader API
*
* The MPack Reader API contains functions for imperatively reading dynamically
* typed data from a MessagePack stream.
*
* See @ref docs/reader.md for examples.
*
* @note If you are not writing code for an embedded device (or otherwise do
* not need maximum performance with minimal memory usage), you should not use
* this. You probably want to use the @link node Node API@endlink instead.
*
* This forms the basis of the @link expect Expect API@endlink, which can be
* used to interpret the stream of elements in expected types and value ranges.
*
* @{
*/

/**
* @def MPACK_READER_MINIMUM_BUFFER_SIZE
*
* The minimum buffer size for a reader with a fill function.
*/
READER_MINIMUM_BUFFER_SIZE :: 32

/**
* The MPack reader's fill function. It should fill the buffer with at
* least one byte and at most the given @c count, returning the number
* of bytes written to the buffer.
*
* In case of error, it should flag an appropriate error on the reader
* (usually @ref mpack_error_io), or simply return zero. If zero is
* returned, mpack_error_io is raised.
*
* @note When reading from a stream, you should only copy and return
* the bytes that are immediately available. It is always safe to return
* less than the requested count as long as some non-zero number of bytes
* are read; if more bytes are needed, the read function will simply be
* called again.
*
* @see mpack_reader_context()
*/
Reader_Fill :: proc "c" (reader: ^Reader, buffer: cstring, count: c.size_t) -> c.size_t

/**
* The MPack reader's skip function. It should discard the given number
* of bytes from the source (for example by seeking forward.)
*
* In case of error, it should flag an appropriate error on the reader.
*
* @see mpack_reader_context()
*/
Reader_Skip :: proc "c" (reader: ^Reader, count: c.size_t)

/**
* An error handler function to be called when an error is flagged on
* the reader.
*
* The error handler will only be called once on the first error flagged;
* any subsequent reads and errors are ignored, and the reader is
* permanently in that error state.
*
* MPack is safe against non-local jumps out of error handler callbacks.
* This means you are allowed to longjmp or throw an exception (in C++,
* Objective-C, or with SEH) out of this callback.
*
* Bear in mind when using longjmp that local non-volatile variables that
* have changed are undefined when setjmp() returns, so you can't put the
* reader on the stack in the same activation frame as the setjmp without
* declaring it volatile.
*
* You must still eventually destroy the reader. It is not destroyed
* automatically when an error is flagged. It is safe to destroy the
* reader within this error callback, but you will either need to perform
* a non-local jump, or store something in your context to identify
* that the reader is destroyed since any future accesses to it cause
* undefined behavior.
*/
Reader_Error :: proc "c" (reader: ^Reader, error: Error)

/**
* A teardown function to be called when the reader is destroyed.
*/
Reader_Teardown :: proc "c" (reader: ^Reader)

/* Hide internals from documentation */
/** @cond */
Reader :: struct {
	_context: rawptr,          /* Context for reader callbacks */
	fill:     Reader_Fill,     /* Function to read bytes into the buffer */
	error_fn: Reader_Error,    /* Function to call on error */
	teardown: Reader_Teardown, /* Function to teardown the context on destroy */
	skip:     Reader_Skip,     /* Function to skip bytes from the source */
	buffer:   cstring,         /* Writeable byte buffer */
	size:     c.size_t,        /* Size of the buffer */
	data:     cstring,         /* Current data pointer (in the buffer, if it is used) */
	end:      cstring,         /* The end of available data (in the buffer, if it is used) */
	error:    Error,           /* Error state */
}

@(default_calling_convention="c", link_prefix="mpack_")
foreign lib {
	/**
	* Initializes an MPack reader with the given buffer. The reader does
	* not assume ownership of the buffer, but the buffer must be writeable
	* if a fill function will be used to refill it.
	*
	* @param reader The MPack reader.
	* @param buffer The buffer with which to read MessagePack data.
	* @param size The size of the buffer.
	* @param count The number of bytes already in the buffer.
	*/
	reader_init :: proc(reader: ^Reader, buffer: cstring, size: c.size_t, count: c.size_t) ---

	/**
	* Initializes an MPack reader directly into an error state. Use this if you
	* are writing a wrapper to mpack_reader_init() which can fail its setup.
	*/
	reader_init_error :: proc(reader: ^Reader, error: Error) ---

	/**
	* Initializes an MPack reader to parse a pre-loaded contiguous chunk of data. The
	* reader does not assume ownership of the data.
	*
	* @param reader The MPack reader.
	* @param data The data to parse.
	* @param count The number of bytes pointed to by data.
	*/
	reader_init_data :: proc(reader: ^Reader, data: cstring, count: c.size_t) ---

	/**
	* Initializes an MPack reader that reads from a file.
	*
	* The file will be automatically opened and closed by the reader.
	*/
	reader_init_filename :: proc(reader: ^Reader, filename: cstring) ---

	/**
	* Initializes an MPack reader that reads from a libc FILE. This can be used to
	* read from stdin, or from a file opened separately.
	*
	* @param reader The MPack reader.
	* @param stdfile The FILE.
	* @param close_when_done If true, fclose() will be called on the FILE when it
	*         is no longer needed. If false, the file will not be closed when
	*         reading is done.
	*
	* @warning The reader is buffered. It will read data in advance of parsing it,
	* and it may read more data than it parsed. See mpack_reader_remaining() to
	* access the extra data.
	*/
	reader_init_stdfile :: proc(reader: ^Reader, stdfile: ^libc.FILE, close_when_done: bool) ---

	/**
	* Cleans up the MPack reader, ensuring that all compound elements
	* have been completely read. Returns the final error state of the
	* reader.
	*
	* This will assert in tracking mode if the reader is not in an error
	* state and has any incomplete reads. If you want to cancel reading
	* in the middle of a document, you need to flag an error on the reader
	* before destroying it (such as mpack_error_data).
	*
	* @see mpack_read_tag()
	* @see mpack_reader_flag_error()
	* @see mpack_error_data
	*/
	reader_destroy :: proc(reader: ^Reader) -> Error ---

	/**
	* Sets the fill function to refill the data buffer when it runs out of data.
	*
	* If no fill function is used, truncated MessagePack data results in
	* mpack_error_invalid (since the buffer is assumed to contain a
	* complete MessagePack object.)
	*
	* If a fill function is used, truncated MessagePack data usually
	* results in mpack_error_io (since the fill function fails to get
	* the missing data.)
	*
	* This should normally be used with mpack_reader_set_context() to register
	* a custom pointer to pass to the fill function.
	*
	* @param reader The MPack reader.
	* @param fill The function to fetch additional data into the buffer.
	*/
	reader_set_fill :: proc(reader: ^Reader, fill: Reader_Fill) ---

	/**
	* Sets the skip function to discard bytes from the source stream.
	*
	* It's not necessary to implement this function. If the stream is not
	* seekable, don't set a skip callback. The reader will fall back to
	* using the fill function instead.
	*
	* This should normally be used with mpack_reader_set_context() to register
	* a custom pointer to pass to the skip function.
	*
	* The skip function is ignored in size-optimized builds to reduce code
	* size. Data will be skipped with the fill function when necessary.
	*
	* @param reader The MPack reader.
	* @param skip The function to discard bytes from the source stream.
	*/
	reader_set_skip :: proc(reader: ^Reader, skip: Reader_Skip) ---

	/**
	* Places the reader in the given error state, calling the error callback if one
	* is set.
	*
	* This allows you to externally flag errors, for example if you are validating
	* data as you read it.
	*
	* If the reader is already in an error state, this call is ignored and no
	* error callback is called.
	*/
	reader_flag_error :: proc(reader: ^Reader, error: Error) ---

	/**
	* Returns bytes left in the reader's buffer.
	*
	* If you are done reading MessagePack data but there is other interesting data
	* following it, the reader may have buffered too much data. The number of bytes
	* remaining in the buffer and a pointer to the position of those bytes can be
	* queried here.
	*
	* If you know the length of the MPack chunk beforehand, it's better to instead
	* have your fill function limit the data it reads so that the reader does not
	* have extra data. In this case you can simply check that this returns zero.
	*
	* Returns 0 if the reader is in an error state.
	*
	* @param reader The MPack reader from which to query remaining data.
	* @param data [out] A pointer to the remaining data, or NULL.
	* @return The number of bytes remaining in the buffer.
	*/
	reader_remaining :: proc(reader: ^Reader, data: ^cstring) -> c.size_t ---

	/**
	* Reads a MessagePack object header (an MPack tag.)
	*
	* If an error occurs, the reader is placed in an error state and a
	* nil tag is returned. If the reader is already in an error state,
	* a nil tag is returned.
	*
	* If the type is compound (i.e. is a map, array, string, binary or
	* extension type), additional reads are required to get the contained
	* data, and the corresponding done function must be called when done.
	*
	* @note Maps in JSON are unordered, so it is recommended not to expect
	* a specific ordering for your map values in case your data is converted
	* to/from JSON.
	*
	* @see mpack_read_bytes()
	* @see mpack_done_array()
	* @see mpack_done_map()
	* @see mpack_done_str()
	* @see mpack_done_bin()
	* @see mpack_done_ext()
	*/
	read_tag :: proc(reader: ^Reader) -> Tag ---

	/**
	* Parses the next MessagePack object header (an MPack tag) without
	* advancing the reader.
	*
	* If an error occurs, the reader is placed in an error state and a
	* nil tag is returned. If the reader is already in an error state,
	* a nil tag is returned.
	*
	* @note Maps in JSON are unordered, so it is recommended not to expect
	* a specific ordering for your map values in case your data is converted
	* to/from JSON.
	*
	* @see mpack_read_tag()
	* @see mpack_discard()
	*/
	peek_tag :: proc(reader: ^Reader) -> Tag ---

	/**
	* Skips bytes from the underlying stream. This is used only to
	* skip the contents of a string, binary blob or extension object.
	*/
	skip_bytes :: proc(reader: ^Reader, count: c.size_t) ---

	/**
	* Reads bytes from a string, binary blob or extension object, copying
	* them into the given buffer.
	*
	* A str, bin or ext must have been opened by a call to mpack_read_tag()
	* which yielded one of these types, or by a call to an expect function
	* such as mpack_expect_str() or mpack_expect_bin().
	*
	* If an error occurs, the buffer contents are undefined.
	*
	* This can be called multiple times for a single str, bin or ext
	* to read the data in chunks. The total data read must add up
	* to the size of the object.
	*
	* @param reader The MPack reader
	* @param p The buffer in which to copy the bytes
	* @param count The number of bytes to read
	*/
	read_bytes :: proc(reader: ^Reader, p: cstring, count: c.size_t) ---

	/**
	* Reads bytes from a string, ensures that the string is valid UTF-8,
	* and copies the bytes into the given buffer.
	*
	* A string must have been opened by a call to mpack_read_tag() which
	* yielded a string, or by a call to an expect function such as
	* mpack_expect_str().
	*
	* The given byte count must match the complete size of the string as
	* returned by the tag or expect function. You must ensure that the
	* buffer fits the data.
	*
	* This does not accept any UTF-8 variant such as Modified UTF-8, CESU-8 or
	* WTF-8. Only pure UTF-8 is allowed.
	*
	* If an error occurs, the buffer contents are undefined.
	*
	* Unlike mpack_read_bytes(), this cannot be used to read the data in
	* chunks (since this might split a character's UTF-8 bytes, and the
	* reader does not keep track of the UTF-8 decoding state between reads.)
	*
	* @throws mpack_error_type if the string contains invalid UTF-8.
	*/
	read_utf8 :: proc(reader: ^Reader, p: cstring, byte_count: c.size_t) ---

	/**
	* Reads bytes from a string, ensures that the string contains no NUL
	* bytes, copies the bytes into the given buffer and adds a null-terminator.
	*
	* A string must have been opened by a call to mpack_read_tag() which
	* yielded a string, or by a call to an expect function such as
	* mpack_expect_str().
	*
	* The given byte count must match the size of the string as returned
	* by the tag or expect function. The string will only be copied if
	* the buffer is large enough to store it.
	*
	* If an error occurs, the buffer will contain an empty string.
	*
	* @note If you know the object will be a string before reading it,
	* it is highly recommended to use mpack_expect_cstr() instead.
	* Alternatively you could use mpack_peek_tag() and call
	* mpack_expect_cstr() if it's a string.
	*
	* @throws mpack_error_too_big if the string plus null-terminator is larger than the given buffer size
	* @throws mpack_error_type if the string contains a null byte.
	*
	* @see mpack_peek_tag()
	* @see mpack_expect_cstr()
	* @see mpack_expect_utf8_cstr()
	*/
	read_cstr :: proc(reader: ^Reader, buf: cstring, buffer_size: c.size_t, byte_count: c.size_t) ---

	/**
	* Reads bytes from a string, ensures that the string is valid UTF-8
	* with no NUL bytes, copies the bytes into the given buffer and adds a
	* null-terminator.
	*
	* A string must have been opened by a call to mpack_read_tag() which
	* yielded a string, or by a call to an expect function such as
	* mpack_expect_str().
	*
	* The given byte count must match the size of the string as returned
	* by the tag or expect function. The string will only be copied if
	* the buffer is large enough to store it.
	*
	* This does not accept any UTF-8 variant such as Modified UTF-8, CESU-8 or
	* WTF-8. Only pure UTF-8 is allowed, but without the NUL character, since
	* it cannot be represented in a null-terminated string.
	*
	* If an error occurs, the buffer will contain an empty string.
	*
	* @note If you know the object will be a string before reading it,
	* it is highly recommended to use mpack_expect_utf8_cstr() instead.
	* Alternatively you could use mpack_peek_tag() and call
	* mpack_expect_utf8_cstr() if it's a string.
	*
	* @throws mpack_error_too_big if the string plus null-terminator is larger than the given buffer size
	* @throws mpack_error_type if the string contains invalid UTF-8 or a null byte.
	*
	* @see mpack_peek_tag()
	* @see mpack_expect_utf8_cstr()
	*/
	read_utf8_cstr :: proc(reader: ^Reader, buf: cstring, buffer_size: c.size_t, byte_count: c.size_t) ---

	/** @cond */
	// This can optionally add a null-terminator, but it does not check
	// whether the data contains null bytes. This must be done separately
	// in a cstring read function (possibly as part of a UTF-8 check.)
	read_bytes_alloc_impl :: proc(reader: ^Reader, count: c.size_t, null_terminated: bool) -> cstring ---

	/**
	* Reads bytes from a string, binary blob or extension object in-place in
	* the buffer. This can be used to avoid copying the data.
	*
	* A str, bin or ext must have been opened by a call to mpack_read_tag()
	* which yielded one of these types, or by a call to an expect function
	* such as mpack_expect_str() or mpack_expect_bin().
	*
	* If the bytes are from a string, the string is not null-terminated! Use
	* mpack_read_cstr() to copy the string into a buffer and add a null-terminator.
	*
	* The returned pointer is invalidated on the next read, or when the buffer
	* is destroyed.
	*
	* The reader will move data around in the buffer if needed to ensure that
	* the pointer can always be returned, so this should only be used if
	* count is very small compared to the buffer size. If you need to check
	* whether a small size is reasonable (for example you intend to handle small and
	* large sizes differently), you can call mpack_should_read_bytes_inplace().
	*
	* This can be called multiple times for a single str, bin or ext
	* to read the data in chunks. The total data read must add up
	* to the size of the object.
	*
	* NULL is returned if the reader is in an error state.
	*
	* @throws mpack_error_too_big if the requested size is larger than the buffer size
	*
	* @see mpack_should_read_bytes_inplace()
	*/
	read_bytes_inplace :: proc(reader: ^Reader, count: c.size_t) -> cstring ---

	/**
	* Reads bytes from a string in-place in the buffer and ensures they are
	* valid UTF-8. This can be used to avoid copying the data.
	*
	* A string must have been opened by a call to mpack_read_tag() which
	* yielded a string, or by a call to an expect function such as
	* mpack_expect_str().
	*
	* The string is not null-terminated! Use mpack_read_utf8_cstr() to
	* copy the string into a buffer and add a null-terminator.
	*
	* The returned pointer is invalidated on the next read, or when the buffer
	* is destroyed.
	*
	* The reader will move data around in the buffer if needed to ensure that
	* the pointer can always be returned, so this should only be used if
	* count is very small compared to the buffer size. If you need to check
	* whether a small size is reasonable (for example you intend to handle small and
	* large sizes differently), you can call mpack_should_read_bytes_inplace().
	*
	* This does not accept any UTF-8 variant such as Modified UTF-8, CESU-8 or
	* WTF-8. Only pure UTF-8 is allowed.
	*
	* Unlike mpack_read_bytes_inplace(), this cannot be used to read the data in
	* chunks (since this might split a character's UTF-8 bytes, and the
	* reader does not keep track of the UTF-8 decoding state between reads.)
	*
	* NULL is returned if the reader is in an error state.
	*
	* @throws mpack_error_type if the string contains invalid UTF-8
	* @throws mpack_error_too_big if the requested size is larger than the buffer size
	*
	* @see mpack_should_read_bytes_inplace()
	*/
	read_utf8_inplace :: proc(reader: ^Reader, count: c.size_t) -> cstring ---

	/**
	* Reads and discards the next object. This will read and discard all
	* contained data as well if it is a compound type.
	*/
	discard :: proc(reader: ^Reader) ---
}

