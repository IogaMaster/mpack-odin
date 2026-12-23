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
 * Declares the MPack Writer.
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


/**
* @defgroup writer Write API
*
* The MPack Write API encodes structured data of a fixed (hardcoded) schema to MessagePack.
*
* @{
*/

/**
* @def MPACK_WRITER_MINIMUM_BUFFER_SIZE
*
* The minimum buffer size for a writer with a flush function.
*/
WRITER_MINIMUM_BUFFER_SIZE :: 32

/**
* The MPack writer's flush function to flush the buffer to the output stream.
* It should flag an appropriate error on the writer if flushing fails (usually
* mpack_error_io or mpack_error_memory.)
*
* The specified context for callbacks is at writer->context.
*/
Writer_Flush :: proc "c" (writer: ^Writer, buffer: cstring, count: c.size_t)

/**
* An error handler function to be called when an error is flagged on
* the writer.
*
* The error handler will only be called once on the first error flagged;
* any subsequent writes and errors are ignored, and the writer is
* permanently in that error state.
*
* MPack is safe against non-local jumps out of error handler callbacks.
* This means you are allowed to longjmp or throw an exception (in C++,
* Objective-C, or with SEH) out of this callback.
*
* Bear in mind when using longjmp that local non-volatile variables that
* have changed are undefined when setjmp() returns, so you can't put the
* writer on the stack in the same activation frame as the setjmp without
* declaring it volatile.
*
* You must still eventually destroy the writer. It is not destroyed
* automatically when an error is flagged. It is safe to destroy the
* writer within this error callback, but you will either need to perform
* a non-local jump, or store something in your context to identify
* that the writer is destroyed since any future accesses to it cause
* undefined behavior.
*/
Writer_Error :: proc "c" (writer: ^Writer, error: Error)

/**
* A teardown function to be called when the writer is destroyed.
*/
Writer_Teardown :: proc "c" (writer: ^Writer)

/**
* Build buffer pages form a linked list.
*
* They don't always fill up. If there is not enough space within them to write
* a tag or place an mpack_build_t, a new page is allocated. For this reason
* they store the number of used bytes.
*/
Builder_Page :: struct {
	next:       ^Builder_Page,
	bytes_used: c.size_t,
}

/**
* Builds form a linked list of mpack_build_t, interleaved with their encoded
* contents directly in the paged builder buffer.
*/
Build :: struct {
	//mpack_builder_page_t* page;
	parent: ^Build,

	//struct mpack_build_t* next;
	bytes: c.size_t, // number of bytes between this build and the next one
	count: u32,      // number of elements (or key/value pairs) in this map/array
	type:  Type,

	// depth of nested non-build compound elements within this
	// build.
	nested_compound_elements: u32,

	// indicates that a value still needs to be written for an already
	// written key. count is not incremented until both key and value are
	// written.
	key_needs_value: bool,
}

/**
* The builder state. This is stored within mpack_writer_t.
*/
Builder :: struct {
	current_build:  ^Build, // build which is accumulating elements
	latest_build:   ^Build, // build which is accumulating bytes
	current_page:   ^Builder_Page,
	pages:          ^Builder_Page,
	stash_buffer:   cstring,
	stash_position: cstring,
	stash_end:      cstring,
}

Writer :: struct {
	flush:    Writer_Flush,    /* Function to write bytes to the output stream */
	error_fn: Writer_Error,    /* Function to call on error */
	teardown: Writer_Teardown, /* Function to teardown the context on destroy */
	_context: rawptr,          /* Context for writer callbacks */
	buffer:   cstring,         /* Byte buffer */
	position: cstring,         /* Current position within the buffer */
	end:      cstring,         /* The end of the buffer */
	error:    Error,           /* Error state */

	/* Reserved. You can use this space to allocate a custom
	* context in order to reduce heap allocations. */
	reserved: [2]rawptr,
	builder:  Builder,
}

@(default_calling_convention="c", link_prefix="mpack_")
foreign lib {
	/**
	* Initializes an MPack writer with the given buffer. The writer
	* does not assume ownership of the buffer.
	*
	* Trying to write past the end of the buffer will result in mpack_error_too_big
	* unless a flush function is set with mpack_writer_set_flush(). To use the data
	* without flushing, call mpack_writer_buffer_used() to determine the number of
	* bytes written.
	*
	* @param writer The MPack writer.
	* @param buffer The buffer into which to write MessagePack data.
	* @param size The size of the buffer.
	*/
	writer_init :: proc(writer: ^Writer, buffer: cstring, size: c.size_t) ---

	/**
	* Initializes an MPack writer using a growable buffer.
	*
	* The data is placed in the given data pointer if and when the writer
	* is destroyed without error. The data pointer is NULL during writing,
	* and will remain NULL if an error occurs.
	*
	* The allocated data must be freed with MPACK_FREE() (or simply free()
	* if MPack's allocator hasn't been customized.)
	*
	* @throws mpack_error_memory if the buffer fails to grow when
	* flushing.
	*
	* @param writer The MPack writer.
	* @param data Where to place the allocated data.
	* @param size Where to write the size of the data.
	*/
	writer_init_growable :: proc(writer: ^Writer, data: ^cstring, size: ^c.size_t) ---

	/**
	* Initializes an MPack writer directly into an error state. Use this if you
	* are writing a wrapper to mpack_writer_init() which can fail its setup.
	*/
	writer_init_error :: proc(writer: ^Writer, error: Error) ---

	/**
	* Initializes an MPack writer that writes to a file.
	*
	* @throws mpack_error_memory if allocation fails
	* @throws mpack_error_io if the file cannot be opened
	*/
	writer_init_filename :: proc(writer: ^Writer, filename: cstring) ---

	/**
	* Initializes an MPack writer that writes to a libc FILE. This can be used to
	* write to stdout or stderr, or to a file opened separately.
	*
	* @param writer The MPack writer.
	* @param stdfile The FILE.
	* @param close_when_done If true, fclose() will be called on the FILE when it
	*         is no longer needed. If false, the file will not be flushed or
	*         closed when writing is done.
	*
	* @note The writer is buffered. If you want to write other data to the FILE in
	*         between messages, you must flush it first.
	*
	* @see mpack_writer_flush_message
	*/
	writer_init_stdfile :: proc(writer: ^Writer, stdfile: ^libc.FILE, close_when_done: bool) ---

	/**
	* Cleans up the MPack writer, flushing and closing the underlying stream,
	* if any. Returns the final error state of the writer.
	*
	* No flushing is performed if the writer is in an error state. The attached
	* teardown function is called whether or not the writer is in an error state.
	*
	* This will assert in tracking mode if the writer is not in an error
	* state and has any unclosed compound types. If you want to cancel
	* writing in the middle of a document, you need to flag an error on
	* the writer before destroying it (such as mpack_error_data).
	*
	* Note that a writer may raise an error and call your error handler during
	* the final flush. It is safe to longjmp or throw out of this error handler,
	* but if you do, the writer will not be destroyed, and the teardown function
	* will not be called. You can still get the writer's error state, and you
	* must call @ref mpack_writer_destroy() again. (The second call is guaranteed
	* not to call your error handler again since the writer is already in an error
	* state.)
	*
	* @see mpack_writer_set_error_handler
	* @see mpack_writer_set_flush
	* @see mpack_writer_set_teardown
	* @see mpack_writer_flag_error
	* @see mpack_error_data
	*/
	writer_destroy :: proc(writer: ^Writer) -> Error ---

	/**
	* Sets the flush function to write out the data when the buffer is full.
	*
	* If no flush function is used, trying to write past the end of the
	* buffer will result in mpack_error_too_big.
	*
	* This should normally be used with mpack_writer_set_context() to register
	* a custom pointer to pass to the flush function.
	*
	* @param writer The MPack writer.
	* @param flush The function to write out data from the buffer.
	*
	* @see mpack_writer_context()
	*/
	writer_set_flush :: proc(writer: ^Writer, flush: Writer_Flush) ---

	/**
	* Flushes any buffered data to the underlying stream.
	*
	* If the writer is connected to a socket and you are keeping it open,
	* you will want to call this after writing a message (or set of
	* messages) so that the data is actually sent.
	*
	* It is not necessary to call this if you are not keeping the writer
	* open afterwards. You can just call `mpack_writer_destroy()` and it
	* will flush before cleaning up.
	*
	* This will assert if no flush function is assigned to the writer.
	*
	* If write tracking is enabled, this will break and flag @ref
	* mpack_error_bug if the writer has any open compound types, ensuring
	* that no compound types are still open. This prevents a "missing
	* finish" bug from causing a never-ending message.
	*/
	writer_flush_message :: proc(writer: ^Writer) ---

	/**
	* Places the writer in the given error state, calling the error callback if one
	* is set.
	*
	* This allows you to externally flag errors, for example if you are validating
	* data as you write it, or if you want to cancel writing in the middle of a
	* document. (The writer will assert if you try to destroy it without error and
	* with unclosed compound types. In this case you should flag mpack_error_data
	* before destroying it.)
	*
	* If the writer is already in an error state, this call is ignored and no
	* error callback is called.
	*
	* @see mpack_writer_destroy
	* @see mpack_error_data
	*/
	writer_flag_error :: proc(writer: ^Writer, error: Error) ---

	/**
	* Writes a MessagePack object header (an MPack Tag.)
	*
	* If the value is a map, array, string, binary or extension type, the
	* containing elements or bytes must be written separately and the
	* appropriate finish function must be called (as though one of the
	* mpack_start_*() functions was called.)
	*
	* @see mpack_write_bytes()
	* @see mpack_finish_map()
	* @see mpack_finish_array()
	* @see mpack_finish_str()
	* @see mpack_finish_bin()
	* @see mpack_finish_ext()
	* @see mpack_finish_type()
	*/
	write_tag :: proc(writer: ^Writer, tag: Tag) ---

	/** Writes an 8-bit integer in the most efficient packing available. */
	write_i8 :: proc(writer: ^Writer, value: i8) ---

	/** Writes a 16-bit integer in the most efficient packing available. */
	write_i16 :: proc(writer: ^Writer, value: i16) ---

	/** Writes a 32-bit integer in the most efficient packing available. */
	write_i32 :: proc(writer: ^Writer, value: i32) ---

	/** Writes a 64-bit integer in the most efficient packing available. */
	write_i64 :: proc(writer: ^Writer, value: i64) ---

	/** Writes an 8-bit unsigned integer in the most efficient packing available. */
	write_u8 :: proc(writer: ^Writer, value: u8) ---

	/** Writes an 16-bit unsigned integer in the most efficient packing available. */
	write_u16 :: proc(writer: ^Writer, value: u16) ---

	/** Writes an 32-bit unsigned integer in the most efficient packing available. */
	write_u32 :: proc(writer: ^Writer, value: u32) ---

	/** Writes an 64-bit unsigned integer in the most efficient packing available. */
	write_u64 :: proc(writer: ^Writer, value: u64) ---

	/** Writes a float. */
	write_float :: proc(writer: ^Writer, value: f32) ---

	/** Writes a double. */
	write_double :: proc(writer: ^Writer, value: f64) ---

	/** Writes a boolean. */
	write_bool :: proc(writer: ^Writer, value: bool) ---

	/** Writes a boolean with value true. */
	write_true :: proc(writer: ^Writer) ---

	/** Writes a boolean with value false. */
	write_false :: proc(writer: ^Writer) ---

	/** Writes a nil. */
	write_nil :: proc(writer: ^Writer) ---

	/** Write a pre-encoded messagepack object */
	write_object_bytes :: proc(writer: ^Writer, data: cstring, bytes: c.size_t) ---

	/**
	* Opens an array.
	*
	* `count` elements must follow, and mpack_finish_array() must be called
	* when done.
	*
	* If you do not know the number of elements to be written ahead of time, call
	* mpack_build_array() instead.
	*
	* @see mpack_finish_array()
	* @see mpack_build_array() to count the number of elements automatically
	*/
	start_array :: proc(writer: ^Writer, count: u32) ---

	/**
	* Opens a map.
	*
	* `count * 2` elements must follow, and mpack_finish_map() must be called
	* when done.
	*
	* If you do not know the number of elements to be written ahead of time, call
	* mpack_build_map() instead.
	*
	* Remember that while map elements in MessagePack are implicitly ordered,
	* they are not ordered in JSON. If you need elements to be read back
	* in the order they are written, consider use an array instead.
	*
	* @see mpack_finish_map()
	* @see mpack_build_map() to count the number of key/value pairs automatically
	*/
	start_map :: proc(writer: ^Writer, count: u32) ---

	/**
	* Starts building an array.
	*
	* Elements must follow, and mpack_complete_array() must be called when done. The
	* number of elements is determined automatically.
	*
	* If you know ahead of time the number of elements in the array, it is more
	* efficient to call mpack_start_array() instead, even if you are already
	* within another open build.
	*
	* Builder containers can be nested within normal (known size) containers and
	* vice versa. You can call mpack_build_array(), then mpack_start_array()
	* inside it, then mpack_build_array() inside that, and so forth.
	*
	* @see mpack_complete_array() to complete this array
	* @see mpack_start_array() if you already know the size of the array
	* @see mpack_build_map() for implementation details
	*/
	build_array :: proc(writer: ^Writer) ---

	/**
	* Starts building a map.
	*
	* An even number of elements must follow, and mpack_complete_map() must be
	* called when done. The number of elements is determined automatically.
	*
	* If you know ahead of time the number of elements in the map, it is more
	* efficient to call mpack_start_map() instead, even if you are already within
	* another open build.
	*
	* Builder containers can be nested within normal (known size) containers and
	* vice versa. You can call mpack_build_map(), then mpack_start_map() inside
	* it, then mpack_build_map() inside that, and so forth.
	*
	* A writer in build mode diverts writes to a builder buffer that allocates as
	* needed. Once the last map or array being built is completed, the deferred
	* message is composed with computed array and map sizes into the writer.
	* Builder maps and arrays are encoded exactly the same as ordinary maps and
	* arrays in the final message.
	*
	* This indirect encoding is costly, as it incurs at least an extra copy of all
	* data written within a builder (but not additional copies for nested
	* builders.) Expect a speed penalty of half or more.
	*
	* A good strategy is to use this during early development when your messages
	* are constantly changing, and then closer to release when your message
	* formats have stabilized, replace all your build calls with start calls with
	* pre-computed sizes. Or don't, if you find the builder has little impact on
	* performance, because even with builders MPack is extremely fast.
	*
	* @note When an array or map starts being built, nothing will be flushed
	*       until it is completed. If you are building a large message that
	*       does not fit in the output stream, you won't get an error about it
	*       until everything is written.
	*
	* @see mpack_complete_map() to complete this map
	* @see mpack_start_map() if you already know the size of the map
	*/
	build_map :: proc(writer: ^Writer) ---

	/**
	* Completes an array being built.
	*
	* @see mpack_build_array()
	*/
	complete_array :: proc(writer: ^Writer) ---

	/**
	* Completes a map being built.
	*
	* @see mpack_build_map()
	*/
	complete_map :: proc(writer: ^Writer) ---

	/**
	* Writes a string.
	*
	* To stream a string in chunks, use mpack_start_str() instead.
	*
	* MPack does not care about the underlying encoding, but UTF-8 is highly
	* recommended, especially for compatibility with JSON. You should consider
	* calling mpack_write_utf8() instead, especially if you will be reading
	* it back as UTF-8.
	*
	* You should not call mpack_finish_str() after calling this; this
	* performs both start and finish.
	*/
	write_str :: proc(writer: ^Writer, str: cstring, length: u32) ---

	/**
	* Writes a string, ensuring that it is valid UTF-8.
	*
	* This does not accept any UTF-8 variant such as Modified UTF-8, CESU-8 or
	* WTF-8. Only pure UTF-8 is allowed.
	*
	* You should not call mpack_finish_str() after calling this; this
	* performs both start and finish.
	*
	* @throws mpack_error_invalid if the string is not valid UTF-8
	*/
	write_utf8 :: proc(writer: ^Writer, str: cstring, length: u32) ---

	/**
	* Writes a null-terminated string. (The null-terminator is not written.)
	*
	* MPack does not care about the underlying encoding, but UTF-8 is highly
	* recommended, especially for compatibility with JSON. You should consider
	* calling mpack_write_utf8_cstr() instead, especially if you will be reading
	* it back as UTF-8.
	*
	* You should not call mpack_finish_str() after calling this; this
	* performs both start and finish.
	*/
	write_cstr :: proc(writer: ^Writer, cstr: cstring) ---

	/**
	* Writes a null-terminated string, or a nil node if the given cstr pointer
	* is NULL. (The null-terminator is not written.)
	*
	* MPack does not care about the underlying encoding, but UTF-8 is highly
	* recommended, especially for compatibility with JSON. You should consider
	* calling mpack_write_utf8_cstr_or_nil() instead, especially if you will
	* be reading it back as UTF-8.
	*
	* You should not call mpack_finish_str() after calling this; this
	* performs both start and finish.
	*/
	write_cstr_or_nil :: proc(writer: ^Writer, cstr: cstring) ---

	/**
	* Writes a null-terminated string, ensuring that it is valid UTF-8. (The
	* null-terminator is not written.)
	*
	* This does not accept any UTF-8 variant such as Modified UTF-8, CESU-8 or
	* WTF-8. Only pure UTF-8 is allowed.
	*
	* You should not call mpack_finish_str() after calling this; this
	* performs both start and finish.
	*
	* @throws mpack_error_invalid if the string is not valid UTF-8
	*/
	write_utf8_cstr :: proc(writer: ^Writer, cstr: cstring) ---

	/**
	* Writes a null-terminated string ensuring that it is valid UTF-8, or
	* writes nil if the given cstr pointer is NULL. (The null-terminator
	* is not written.)
	*
	* This does not accept any UTF-8 variant such as Modified UTF-8, CESU-8 or
	* WTF-8. Only pure UTF-8 is allowed.
	*
	* You should not call mpack_finish_str() after calling this; this
	* performs both start and finish.
	*
	* @throws mpack_error_invalid if the string is not valid UTF-8
	*/
	write_utf8_cstr_or_nil :: proc(writer: ^Writer, cstr: cstring) ---

	/**
	* Writes a binary blob.
	*
	* To stream a binary blob in chunks, use mpack_start_bin() instead.
	*
	* You should not call mpack_finish_bin() after calling this; this
	* performs both start and finish.
	*/
	write_bin :: proc(writer: ^Writer, data: cstring, count: u32) ---

	/**
	* Opens a string. `count` bytes should be written with calls to
	* mpack_write_bytes(), and mpack_finish_str() should be called
	* when done.
	*
	* To write an entire string at once, use mpack_write_str() or
	* mpack_write_cstr() instead.
	*
	* MPack does not care about the underlying encoding, but UTF-8 is highly
	* recommended, especially for compatibility with JSON.
	*/
	start_str :: proc(writer: ^Writer, count: u32) ---

	/**
	* Opens a binary blob. `count` bytes should be written with calls to
	* mpack_write_bytes(), and mpack_finish_bin() should be called
	* when done.
	*/
	start_bin :: proc(writer: ^Writer, count: u32) ---

	/**
	* Writes a portion of bytes for a string, binary blob or extension type which
	* was opened by mpack_write_tag() or one of the mpack_start_*() functions.
	*
	* This can be called multiple times to write the data in chunks, as long as
	* the total amount of bytes written matches the count given when the compound
	* type was started.
	*
	* The corresponding mpack_finish_*() function must be called when done.
	*
	* To write an entire string, binary blob or extension type at
	* once, use one of the mpack_write_*() functions instead.
	*
	* @see mpack_write_tag()
	* @see mpack_start_str()
	* @see mpack_start_bin()
	* @see mpack_start_ext()
	* @see mpack_finish_str()
	* @see mpack_finish_bin()
	* @see mpack_finish_ext()
	* @see mpack_finish_type()
	*/
	write_bytes :: proc(writer: ^Writer, data: cstring, count: c.size_t) ---
}

