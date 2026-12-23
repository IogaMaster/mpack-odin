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
 * Declares the MPack dynamic Node API.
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
* An error handler function to be called when an error is flagged on
* the tree.
*
* The error handler will only be called once on the first error flagged;
* any subsequent node reads and errors are ignored, and the tree is
* permanently in that error state.
*
* MPack is safe against non-local jumps out of error handler callbacks.
* This means you are allowed to longjmp or throw an exception (in C++,
* Objective-C, or with SEH) out of this callback.
*
* Bear in mind when using longjmp that local non-volatile variables that
* have changed are undefined when setjmp() returns, so you can't put the
* tree on the stack in the same activation frame as the setjmp without
* declaring it volatile.
*
* You must still eventually destroy the tree. It is not destroyed
* automatically when an error is flagged. It is safe to destroy the
* tree within this error callback, but you will either need to perform
* a non-local jump, or store something in your context to identify
* that the tree is destroyed since any future accesses to it cause
* undefined behavior.
*/
Tree_Error :: proc "c" (tree: ^Tree, error: Error)

/**
* The MPack tree's read function. It should fill the buffer with as many bytes
* as are immediately available up to the given @c count, returning the number
* of bytes written to the buffer.
*
* In case of error, it should flag an appropriate error on the reader
* (usually @ref mpack_error_io.)
*
* The blocking or non-blocking behaviour of the read should match whether you
* are using mpack_tree_parse() or mpack_tree_try_parse().
*
* If you are using mpack_tree_parse(), the read should block until at least
* one byte is read. If you return 0, mpack_tree_parse() will raise @ref
* mpack_error_io.
*
* If you are using mpack_tree_try_parse(), the read function can always
* return 0, and must never block waiting for data (otherwise
* mpack_tree_try_parse() would be equivalent to mpack_tree_parse().)
* When you return 0, mpack_tree_try_parse() will return false without flagging
* an error.
*/
Tree_Read :: proc "c" (tree: ^Tree, buffer: cstring, count: c.size_t) -> c.size_t

/**
* A teardown function to be called when the tree is destroyed.
*/
Tree_Teardown :: proc "c" (tree: ^Tree)

/* Hide internals from documentation */
/** @cond */
Node :: struct {
	data: ^Node_Data,
	tree: ^Tree,
}

Node_Data :: struct {
	type: Type,

	/*
	* The element count if the type is an array;
	* the number of key/value pairs if the type is map;
	* or the number of bytes if the type is str, bin or ext.
	*/
	len: u32,

	value: struct #raw_union {
		b:        bool,       /* The value if the type is bool. */
		f:        f32,        /* The value if the type is float. */
		d:        f64,        /* The value if the type is double. */
		i:        i64,        /* The value if the type is signed int. */
		u:        u64,        /* The value if the type is unsigned int. */
		offset:   c.size_t,   /* The byte offset for str, bin and ext */
		children: ^Node_Data, /* The children for map or array */
	},
}

Tree_Page :: struct {
	next:  ^Tree_Page,
	nodes: [1]Node_Data, // variable size
}

Tree_Parse_State :: enum u32 {
	not_started = 0,
	in_progress = 1,
	parsed      = 2,
}

Level :: struct {
	child: ^Node_Data,
	left:  c.size_t, // children left in level
}

Tree_Parser :: struct {
	state: Tree_Parse_State,

	// We keep track of the number of "possible nodes" left in the data rather
	// than the number of bytes.
	//
	// When a map or array is parsed, we ensure at least one byte for each child
	// exists and subtract them right away. This ensures that if ever a map or
	// array declares more elements than could possibly be contained in the data,
	// we will error out immediately rather than allocating storage for them.
	//
	// For example malicious data that repeats 0xDE 0xFF 0xFF (start of a map
	// with 65536 key-value pairs) would otherwise cause us to run out of
	// memory. With this, the parser can allocate at most as many nodes as
	// there are bytes in the data (plus the paging overhead, 12%.) An error
	// will be flagged immediately if and when there isn't enough data left to
	// fully read all children of all open compound types on the parsing stack.
	//
	// Once an entire message has been parsed (and there are no nodes left to
	// parse whose bytes have been subtracted), this matches the number of left
	// over bytes in the data.
	possible_nodes_left:   c.size_t,
	nodes:                 ^Node_Data, // next node in current page/pool
	nodes_left:            c.size_t,   // nodes left in current page/pool
	current_node_reserved: c.size_t,
	level:                 c.size_t,

	// It's much faster to allocate the initial parsing stack inline within the
	// parser. We replace it with a heap allocation if we need to grow it.
	stack:          ^Level,
	stack_capacity: c.size_t,
	stack_owned:    bool,
	stack_local:    [8]Level,
}

Tree :: struct {
	error_fn:        Tree_Error,    /* Function to call on error */
	read_fn:         Tree_Read,     /* Function to call to read more data */
	teardown:        Tree_Teardown, /* Function to teardown the context on destroy */
	_context:        rawptr,        /* Context for tree callbacks */
	nil_node:        Node_Data,     /* a nil node to be returned in case of error */
	missing_node:    Node_Data,     /* a missing node to be returned in optional lookups */
	error:           Error,
	buffer:          cstring,
	buffer_capacity: c.size_t,
	data:            cstring,
	data_length:     c.size_t,      // length of data (and content of buffer, if used)
	size:            c.size_t,      // size in bytes of tree (usually matches data_length, but not if tree has trailing data)
	node_count:      c.size_t,      // total number of nodes in tree (across all pages)
	max_size:        c.size_t,      // maximum message size
	max_nodes:       c.size_t,      // maximum nodes in a message
	parser:          Tree_Parser,
	root:            ^Node_Data,
	pool:            ^Node_Data,    // pool, or NULL if no pool provided
	pool_count:      c.size_t,
	next:            ^Tree_Page,
}

@(default_calling_convention="c", link_prefix="mpack_")
foreign lib {
	/**
	* Initializes a tree parser with the given data.
	*
	* Configure the tree if desired, then call mpack_tree_parse() to parse it. The
	* tree will allocate pages of nodes as needed and will free them when
	* destroyed.
	*
	* The tree must be destroyed with mpack_tree_destroy().
	*
	* Any string or blob data types reference the original data, so the given data
	* pointer must remain valid until after the tree is destroyed.
	*/
	tree_init_data :: proc(tree: ^Tree, data: cstring, length: c.size_t) ---

	/**
	* Initializes a tree parser from an unbounded stream, or a stream of
	* unknown length.
	*
	* The parser can be used to read a single message from a stream of unknown
	* length, or multiple messages from an unbounded stream, allowing it to
	* be used for RPC communication. Call @ref mpack_tree_parse() to parse
	* a message from a blocking stream, or @ref mpack_tree_try_parse() for a
	* non-blocking stream.
	*
	* The stream will use a growable internal buffer to store the most recent
	* message, as well as allocated pages of nodes for the parse tree.
	*
	* Maximum allowances for message size and node count must be specified in this
	* function (since the stream is unbounded.) They can be changed later with
	* @ref mpack_tree_set_limits().
	*
	* @param tree The tree parser
	* @param read_fn The read function
	* @param context The context for the read function
	* @param max_message_size The maximum size of a message in bytes
	* @param max_message_nodes The maximum number of nodes per message. See
	*        @ref mpack_node_data_t for the size of nodes.
	*
	* @see mpack_tree_read_t
	* @see mpack_reader_context()
	*/
	tree_init_stream :: proc(tree: ^Tree, read_fn: Tree_Read, _context: rawptr, max_message_size: c.size_t, max_message_nodes: c.size_t) ---

	/**
	* Initializes a tree parser with the given data, using the given node data
	* pool to store the results.
	*
	* Configure the tree if desired, then call mpack_tree_parse() to parse it.
	*
	* If the data does not fit in the pool, @ref mpack_error_too_big will be flagged
	* on the tree.
	*
	* The tree must be destroyed with mpack_tree_destroy(), even if parsing fails.
	*/
	tree_init_pool :: proc(tree: ^Tree, data: cstring, length: c.size_t, node_pool: ^Node_Data, node_pool_count: c.size_t) ---

	/**
	* Initializes an MPack tree directly into an error state. Use this if you
	* are writing a wrapper to another <tt>mpack_tree_init*()</tt> function which
	* can fail its setup.
	*/
	tree_init_error :: proc(tree: ^Tree, error: Error) ---

	/**
	* Initializes a tree to parse the given file. The tree must be destroyed with
	* mpack_tree_destroy(), even if parsing fails.
	*
	* The file is opened, loaded fully into memory, and closed before this call
	* returns.
	*
	* @param tree The tree to initialize
	* @param filename The filename passed to fopen() to read the file
	* @param max_bytes The maximum size of file to load, or 0 for unlimited size.
	*/
	tree_init_filename :: proc(tree: ^Tree, filename: cstring, max_bytes: c.size_t) ---

	/**
	* Initializes a tree to parse the given libc FILE. This can be used to
	* read from stdin, or from a file opened separately.
	*
	* The tree must be destroyed with mpack_tree_destroy(), even if parsing fails.
	*
	* The FILE is fully loaded fully into memory (and closed if requested) before
	* this call returns.
	*
	* @param tree The tree to initialize.
	* @param stdfile The FILE.
	* @param max_bytes The maximum size of file to load, or 0 for unlimited size.
	* @param close_when_done If true, fclose() will be called on the FILE when it
	*         is no longer needed. If false, the file will not be closed when
	*         reading is done.
	*
	* @warning The tree will read all data in the FILE before parsing it. If this
	*          is used on stdin, the parser will block until it is closed, even if
	*          a complete message has been written to it!
	*/
	tree_init_stdfile :: proc(tree: ^Tree, stdfile: ^libc.FILE, max_bytes: c.size_t, close_when_done: bool) ---

	/**
	* Sets the maximum byte size and maximum number of nodes allowed per message.
	*
	* The default is SIZE_MAX (no limit) unless @ref mpack_tree_init_stream() is
	* called (where maximums are required.)
	*
	* If a pool of nodes is used, the node limit is the lesser of this limit and
	* the pool size.
	*
	* @param tree The tree parser
	* @param max_message_size The maximum size of a message in bytes
	* @param max_message_nodes The maximum number of nodes per message. See
	*        @ref mpack_node_data_t for the size of nodes.
	*/
	tree_set_limits :: proc(tree: ^Tree, max_message_size: c.size_t, max_message_nodes: c.size_t) ---

	/**
	* Parses a MessagePack message into a tree of immutable nodes.
	*
	* If successful, the root node will be available under @ref mpack_tree_root().
	* If not, an appropriate error will be flagged.
	*
	* This can be called repeatedly to parse a series of messages from a data
	* source. When this is called, all previous nodes from this tree and their
	* contents (including the root node) are invalidated.
	*
	* If this is called with a stream (see @ref mpack_tree_init_stream()), the
	* stream must block until data is available. (Otherwise, if this is called on
	* a non-blocking stream, parsing will fail with @ref mpack_error_io when the
	* fill function returns 0.)
	*
	* There is no way to recover a tree in an error state. It must be destroyed.
	*/
	tree_parse :: proc(tree: ^Tree) ---

	/**
	* Attempts to parse a MessagePack message from a non-blocking stream into a
	* tree of immutable nodes.
	*
	* A non-blocking read function must have been passed to the tree in
	* mpack_tree_init_stream().
	*
	* If this returns true, a message is available under
	* @ref mpack_tree_root(). The tree nodes and data will be valid until
	* the next time a parse is started.
	*
	* If this returns false, no message is available, because either not enough
	* data is available yet or an error has occurred. You must check the tree for
	* errors whenever this returns false. If there is no error, you should try
	* again later when more data is available. (You will want to select()/poll()
	* on the underlying socket or use some other asynchronous mechanism to
	* determine when it has data.)
	*
	* There is no way to recover a tree in an error state. It must be destroyed.
	*
	* @see mpack_tree_init_stream()
	*/
	tree_try_parse :: proc(tree: ^Tree) -> bool ---

	/**
	* Returns the root node of the tree, if the tree is not in an error state.
	* Returns a nil node otherwise.
	*
	* @warning You must call mpack_tree_parse() before calling this. If
	* @ref mpack_tree_parse() was never called, the tree will assert.
	*/
	tree_root :: proc(tree: ^Tree) -> Node ---

	/**
	* Destroys the tree.
	*/
	tree_destroy :: proc(tree: ^Tree) -> Error ---

	/**
	* Places the tree in the given error state, calling the error callback if one
	* is set.
	*
	* This allows you to externally flag errors, for example if you are validating
	* data as you read it.
	*
	* If the tree is already in an error state, this call is ignored and no
	* error callback is called.
	*/
	tree_flag_error :: proc(tree: ^Tree, error: Error) ---

	/**
	* Places the node's tree in the given error state, calling the error callback
	* if one is set.
	*
	* This allows you to externally flag errors, for example if you are validating
	* data as you read it.
	*
	* If the tree is already in an error state, this call is ignored and no
	* error callback is called.
	*/
	node_flag_error :: proc(node: Node, error: Error) ---

	/**
	* Returns a tag describing the given node, or a nil tag if the
	* tree is in an error state.
	*/
	node_tag :: proc(node: Node) -> Tag ---

	/**
	* Returns the type of the node.
	*/
	node_type :: proc(node: Node) -> Type ---

	/**
	* Returns true if the given node is a nil node; false otherwise.
	*
	* To ensure that a node is nil and flag an error otherwise, use
	* mpack_node_nil().
	*/
	node_is_nil :: proc(node: Node) -> bool ---

	/**
	* Returns true if the given node handle indicates a missing node; false otherwise.
	*
	* To ensure that a node is missing and flag an error otherwise, use
	* mpack_node_missing().
	*/
	node_is_missing :: proc(node: Node) -> bool ---

	/**
	* Checks that the given node is of nil type, raising @ref mpack_error_type
	* otherwise.
	*
	* Use mpack_node_is_nil() to return whether the node is nil.
	*/
	node_nil :: proc(node: Node) ---

	/**
	* Checks that the given node indicates a missing node, raising @ref
	* mpack_error_type otherwise.
	*
	* Use mpack_node_is_missing() to return whether the node is missing.
	*/
	node_missing :: proc(node: Node) ---

	/**
	* Returns the bool value of the node. If this node is not of the correct
	* type, false is returned and mpack_error_type is raised.
	*/
	node_bool :: proc(node: Node) -> bool ---

	/**
	* Checks if the given node is of bool type with value true, raising
	* mpack_error_type otherwise.
	*/
	node_true :: proc(node: Node) ---

	/**
	* Checks if the given node is of bool type with value false, raising
	* mpack_error_type otherwise.
	*/
	node_false :: proc(node: Node) ---

	/**
	* Returns the 8-bit unsigned value of the node. If this node is not
	* of a compatible type, @ref mpack_error_type is raised and zero is returned.
	*/
	node_u8 :: proc(node: Node) -> u8 ---

	/**
	* Returns the 8-bit signed value of the node. If this node is not
	* of a compatible type, @ref mpack_error_type is raised and zero is returned.
	*/
	node_i8 :: proc(node: Node) -> i8 ---

	/**
	* Returns the 16-bit unsigned value of the node. If this node is not
	* of a compatible type, @ref mpack_error_type is raised and zero is returned.
	*/
	node_u16 :: proc(node: Node) -> u16 ---

	/**
	* Returns the 16-bit signed value of the node. If this node is not
	* of a compatible type, @ref mpack_error_type is raised and zero is returned.
	*/
	node_i16 :: proc(node: Node) -> i16 ---

	/**
	* Returns the 32-bit unsigned value of the node. If this node is not
	* of a compatible type, @ref mpack_error_type is raised and zero is returned.
	*/
	node_u32 :: proc(node: Node) -> u32 ---

	/**
	* Returns the 32-bit signed value of the node. If this node is not
	* of a compatible type, @ref mpack_error_type is raised and zero is returned.
	*/
	node_i32 :: proc(node: Node) -> i32 ---

	/**
	* Returns the 64-bit unsigned value of the node. If this node is not
	* of a compatible type, @ref mpack_error_type is raised, and zero is returned.
	*/
	node_u64 :: proc(node: Node) -> u64 ---

	/**
	* Returns the 64-bit signed value of the node. If this node is not
	* of a compatible type, @ref mpack_error_type is raised and zero is returned.
	*/
	node_i64 :: proc(node: Node) -> i64 ---

	/**
	* Returns the unsigned int value of the node.
	*
	* Returns zero if an error occurs.
	*
	* @throws mpack_error_type If the node is not an integer type or does not fit in the range of an unsigned int
	*/
	node_uint :: proc(node: Node) -> u32 ---

	/**
	* Returns the int value of the node.
	*
	* Returns zero if an error occurs.
	*
	* @throws mpack_error_type If the node is not an integer type or does not fit in the range of an int
	*/
	node_int :: proc(node: Node) -> i32 ---

	/**
	* Returns the float value of the node. The underlying value can be an
	* integer, float or double; the value is converted to a float.
	*
	* @note Reading a double or a large integer with this function can incur a
	* loss of precision.
	*
	* @throws mpack_error_type if the underlying value is not a float, double or integer.
	*/
	node_float :: proc(node: Node) -> f32 ---

	/**
	* Returns the double value of the node. The underlying value can be an
	* integer, float or double; the value is converted to a double.
	*
	* @note Reading a very large integer with this function can incur a
	* loss of precision.
	*
	* @throws mpack_error_type if the underlying value is not a float, double or integer.
	*/
	node_double :: proc(node: Node) -> f64 ---

	/**
	* Returns the float value of the node. The underlying value must be a float,
	* not a double or an integer. This ensures no loss of precision can occur.
	*
	* @throws mpack_error_type if the underlying value is not a float.
	*/
	node_float_strict :: proc(node: Node) -> f32 ---

	/**
	* Returns the double value of the node. The underlying value must be a float
	* or double, not an integer. This ensures no loss of precision can occur.
	*
	* @throws mpack_error_type if the underlying value is not a float or double.
	*/
	node_double_strict :: proc(node: Node) -> f64 ---

	/**
	* Checks that the given node contains a valid UTF-8 string.
	*
	* If the string is invalid, this flags an error, which would cause subsequent calls
	* to mpack_node_str() to return NULL and mpack_node_strlen() to return zero. So you
	* can check the node for error immediately after calling this, or you can call those
	* functions to use the data anyway and check for errors later.
	*
	* @throws mpack_error_type If this node is not a string or does not contain valid UTF-8.
	*
	* @param node The string node to test
	*
	* @see mpack_node_str()
	* @see mpack_node_strlen()
	*/
	node_check_utf8 :: proc(node: Node) ---

	/**
	* Checks that the given node contains a valid UTF-8 string with no NUL bytes.
	*
	* This does not check that the string has a null-terminator! It only checks whether
	* the string could safely be represented as a C-string by appending a null-terminator.
	* (If the string does already contain a null-terminator, this will flag an error.)
	*
	* This is performed automatically by other UTF-8 cstr helper functions. Only
	* call this if you will do something else with the data directly, but you still
	* want to ensure it will be valid as a UTF-8 C-string.
	*
	* @throws mpack_error_type If this node is not a string, does not contain valid UTF-8,
	*     or contains a NUL byte.
	*
	* @param node The string node to test
	*
	* @see mpack_node_str()
	* @see mpack_node_strlen()
	* @see mpack_node_copy_utf8_cstr()
	* @see mpack_node_utf8_cstr_alloc()
	*/
	node_check_utf8_cstr :: proc(node: Node) ---

	/**
	* Returns the number of bytes in the given bin node.
	*
	* This returns zero if the tree is in an error state.
	*
	* If this node is not a bin, @ref mpack_error_type is raised and zero is returned.
	*/
	node_bin_size :: proc(node: Node) -> c.size_t ---

	/**
	* Returns the length of the given str, bin or ext node.
	*
	* This returns zero if the tree is in an error state.
	*
	* If this node is not a str, bin or ext, @ref mpack_error_type is raised and zero
	* is returned.
	*/
	node_data_len :: proc(node: Node) -> u32 ---

	/**
	* Returns the length in bytes of the given string node. This does not
	* include any null-terminator.
	*
	* This returns zero if the tree is in an error state.
	*
	* If this node is not a str, @ref mpack_error_type is raised and zero is returned.
	*/
	node_strlen :: proc(node: Node) -> c.size_t ---

	/**
	* Returns a pointer to the data contained by this node, ensuring the node is a
	* string.
	*
	* @warning Strings are not null-terminated! Use one of the cstr functions
	* to get a null-terminated string.
	*
	* The pointer is valid as long as the data backing the tree is valid.
	*
	* If this node is not a string, @ref mpack_error_type is raised and @c NULL is returned.
	*
	* @see mpack_node_copy_cstr()
	* @see mpack_node_cstr_alloc()
	* @see mpack_node_utf8_cstr_alloc()
	*/
	node_str :: proc(node: Node) -> cstring ---

	/**
	* Returns a pointer to the data contained by this node.
	*
	* @note Strings are not null-terminated! Use one of the cstr functions
	* to get a null-terminated string.
	*
	* The pointer is valid as long as the data backing the tree is valid.
	*
	* If this node is not of a str, bin or ext, @ref mpack_error_type is raised, and
	* @c NULL is returned.
	*
	* @see mpack_node_copy_cstr()
	* @see mpack_node_cstr_alloc()
	* @see mpack_node_utf8_cstr_alloc()
	*/
	node_data :: proc(node: Node) -> cstring ---

	/**
	* Returns a pointer to the data contained by this bin node.
	*
	* The pointer is valid as long as the data backing the tree is valid.
	*
	* If this node is not a bin, @ref mpack_error_type is raised and @c NULL is
	* returned.
	*/
	node_bin_data :: proc(node: Node) -> cstring ---

	/**
	* Copies the bytes contained by this node into the given buffer, returning the
	* number of bytes in the node.
	*
	* @throws mpack_error_type If this node is not a str, bin or ext type
	* @throws mpack_error_too_big If the string does not fit in the given buffer
	*
	* @param node The string node from which to copy data
	* @param buffer A buffer in which to copy the node's bytes
	* @param bufsize The size of the given buffer
	*
	* @return The number of bytes in the node, or zero if an error occurs.
	*/
	node_copy_data :: proc(node: Node, buffer: cstring, bufsize: c.size_t) -> c.size_t ---

	/**
	* Checks that the given node contains a valid UTF-8 string and copies the
	* string into the given buffer, returning the number of bytes in the string.
	*
	* @throws mpack_error_type If this node is not a string
	* @throws mpack_error_too_big If the string does not fit in the given buffer
	*
	* @param node The string node from which to copy data
	* @param buffer A buffer in which to copy the node's bytes
	* @param bufsize The size of the given buffer
	*
	* @return The number of bytes in the node, or zero if an error occurs.
	*/
	node_copy_utf8 :: proc(node: Node, buffer: cstring, bufsize: c.size_t) -> c.size_t ---

	/**
	* Checks that the given node contains a string with no NUL bytes, copies the string
	* into the given buffer, and adds a null terminator.
	*
	* If this node is not of a string type, @ref mpack_error_type is raised. If the string
	* does not fit, @ref mpack_error_data is raised.
	*
	* If any error occurs, the buffer will contain an empty null-terminated string.
	*
	* @param node The string node from which to copy data
	* @param buffer A buffer in which to copy the node's string
	* @param size The size of the given buffer
	*/
	node_copy_cstr :: proc(node: Node, buffer: cstring, size: c.size_t) ---

	/**
	* Checks that the given node contains a valid UTF-8 string with no NUL bytes,
	* copies the string into the given buffer, and adds a null terminator.
	*
	* If this node is not of a string type, @ref mpack_error_type is raised. If the string
	* does not fit, @ref mpack_error_data is raised.
	*
	* If any error occurs, the buffer will contain an empty null-terminated string.
	*
	* @param node The string node from which to copy data
	* @param buffer A buffer in which to copy the node's string
	* @param size The size of the given buffer
	*/
	node_copy_utf8_cstr :: proc(node: Node, buffer: cstring, size: c.size_t) ---

	/**
	* Allocates a new chunk of data using MPACK_MALLOC() with the bytes
	* contained by this node.
	*
	* The allocated data must be freed with MPACK_FREE() (or simply free()
	* if MPack's allocator hasn't been customized.)
	*
	* @throws mpack_error_type If this node is not a str, bin or ext type
	* @throws mpack_error_too_big If the size of the data is larger than the
	*     given maximum size
	* @throws mpack_error_memory If an allocation failure occurs
	*
	* @param node The node from which to allocate and copy data
	* @param maxsize The maximum size to allocate
	*
	* @return The allocated data, or NULL if any error occurs.
	*/
	node_data_alloc :: proc(node: Node, maxsize: c.size_t) -> cstring ---

	/**
	* Allocates a new null-terminated string using MPACK_MALLOC() with the string
	* contained by this node.
	*
	* The allocated string must be freed with MPACK_FREE() (or simply free()
	* if MPack's allocator hasn't been customized.)
	*
	* @throws mpack_error_type If this node is not a string or contains NUL bytes
	* @throws mpack_error_too_big If the size of the string plus null-terminator
	*     is larger than the given maximum size
	* @throws mpack_error_memory If an allocation failure occurs
	*
	* @param node The node from which to allocate and copy string data
	* @param maxsize The maximum size to allocate, including the null-terminator
	*
	* @return The allocated string, or NULL if any error occurs.
	*/
	node_cstr_alloc :: proc(node: Node, maxsize: c.size_t) -> cstring ---

	/**
	* Allocates a new null-terminated string using MPACK_MALLOC() with the UTF-8
	* string contained by this node.
	*
	* The allocated string must be freed with MPACK_FREE() (or simply free()
	* if MPack's allocator hasn't been customized.)
	*
	* @throws mpack_error_type If this node is not a string, is not valid UTF-8,
	*     or contains NUL bytes
	* @throws mpack_error_too_big If the size of the string plus null-terminator
	*     is larger than the given maximum size
	* @throws mpack_error_memory If an allocation failure occurs
	*
	* @param node The node from which to allocate and copy string data
	* @param maxsize The maximum size to allocate, including the null-terminator
	*
	* @return The allocated string, or NULL if any error occurs.
	*/
	node_utf8_cstr_alloc :: proc(node: Node, maxsize: c.size_t) -> cstring ---

	/**
	* Searches the given string array for a string matching the given
	* node and returns its index.
	*
	* If the node does not match any of the given strings,
	* @ref mpack_error_type is flagged. Use mpack_node_enum_optional()
	* if you want to allow values other than the given strings.
	*
	* If any error occurs or if the tree is in an error state, @a count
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
	* fruit_t fruit = (fruit_t)mpack_node_enum(node, fruits, COUNT);
	* @endcode
	*
	* @param node The node
	* @param strings An array of expected strings of length count
	* @param count The number of strings
	* @return The index of the matched string, or @a count in case of error
	*/
	node_enum :: proc(node: Node, strings: [^]cstring, count: c.size_t) -> c.size_t ---

	/**
	* Searches the given string array for a string matching the given node,
	* returning its index or @a count if no strings match.
	*
	* If the value is not a string, or it does not match any of the
	* given strings, @a count is returned and no error is flagged.
	*
	* If any error occurs or if the tree is in an error state, @a count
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
	* fruit_t fruit = (fruit_t)mpack_node_enum_optional(node, fruits, COUNT);
	* @endcode
	*
	* @param node The node
	* @param strings An array of expected strings of length count
	* @param count The number of strings
	* @return The index of the matched string, or @a count in case of error
	*/
	node_enum_optional :: proc(node: Node, strings: [^]cstring, count: c.size_t) -> c.size_t ---

	/**
	* Returns the length of the given array node. Raises mpack_error_type
	* and returns 0 if the given node is not an array.
	*/
	node_array_length :: proc(node: Node) -> c.size_t ---

	/**
	* Returns the node in the given array at the given index. If the node
	* is not an array, @ref mpack_error_type is raised and a nil node is returned.
	* If the given index is out of bounds, @ref mpack_error_data is raised and
	* a nil node is returned.
	*/
	node_array_at :: proc(node: Node, index: c.size_t) -> Node ---

	/**
	* Returns the number of key/value pairs in the given map node. Raises
	* mpack_error_type and returns 0 if the given node is not a map.
	*/
	node_map_count :: proc(node: Node) -> c.size_t ---

	/**
	* Returns the key node in the given map at the given index.
	*
	* A nil node is returned in case of error.
	*
	* @throws mpack_error_type if the node is not a map
	* @throws mpack_error_data if the given index is out of bounds
	*/
	node_map_key_at :: proc(node: Node, index: c.size_t) -> Node ---

	/**
	* Returns the value node in the given map at the given index.
	*
	* A nil node is returned in case of error.
	*
	* @throws mpack_error_type if the node is not a map
	* @throws mpack_error_data if the given index is out of bounds
	*/
	node_map_value_at :: proc(node: Node, index: c.size_t) -> Node ---

	/**
	* Returns the value node in the given map for the given integer key.
	*
	* The key must exist within the map. Use mpack_node_map_int_optional() to
	* check for optional keys.
	*
	* The key must be unique. An error is flagged if the node has multiple
	* entries with the given key.
	*
	* @throws mpack_error_type If the node is not a map
	* @throws mpack_error_data If the node does not contain exactly one entry with the given key
	*
	* @return The value node for the given key, or a nil node in case of error
	*/
	node_map_int :: proc(node: Node, num: i64) -> Node ---

	/**
	* Returns the value node in the given map for the given integer key, or a
	* missing node if the map does not contain the given key.
	*
	* The key must be unique. An error is flagged if the node has multiple
	* entries with the given key.
	*
	* @throws mpack_error_type If the node is not a map
	* @throws mpack_error_data If the node contains more than one entry with the given key
	*
	* @return The value node for the given key, or a missing node if the key does
	*         not exist, or a nil node in case of error
	*
	* @see mpack_node_is_missing()
	*/
	node_map_int_optional :: proc(node: Node, num: i64) -> Node ---

	/**
	* Returns the value node in the given map for the given unsigned integer key.
	*
	* The key must exist within the map. Use mpack_node_map_uint_optional() to
	* check for optional keys.
	*
	* The key must be unique. An error is flagged if the node has multiple
	* entries with the given key.
	*
	* @throws mpack_error_type If the node is not a map
	* @throws mpack_error_data If the node does not contain exactly one entry with the given key
	*
	* @return The value node for the given key, or a nil node in case of error
	*/
	node_map_uint :: proc(node: Node, num: u64) -> Node ---

	/**
	* Returns the value node in the given map for the given unsigned integer
	* key, or a missing node if the map does not contain the given key.
	*
	* The key must be unique. An error is flagged if the node has multiple
	* entries with the given key.
	*
	* @throws mpack_error_type If the node is not a map
	* @throws mpack_error_data If the node contains more than one entry with the given key
	*
	* @return The value node for the given key, or a missing node if the key does
	*         not exist, or a nil node in case of error
	*
	* @see mpack_node_is_missing()
	*/
	node_map_uint_optional :: proc(node: Node, num: u64) -> Node ---

	/**
	* Returns the value node in the given map for the given string key.
	*
	* The key must exist within the map. Use mpack_node_map_str_optional() to
	* check for optional keys.
	*
	* The key must be unique. An error is flagged if the node has multiple
	* entries with the given key.
	*
	* @throws mpack_error_type If the node is not a map
	* @throws mpack_error_data If the node does not contain exactly one entry with the given key
	*
	* @return The value node for the given key, or a nil node in case of error
	*/
	node_map_str :: proc(node: Node, str: cstring, length: c.size_t) -> Node ---

	/**
	* Returns the value node in the given map for the given string key, or a missing
	* node if the map does not contain the given key.
	*
	* The key must be unique. An error is flagged if the node has multiple
	* entries with the given key.
	*
	* @throws mpack_error_type If the node is not a map
	* @throws mpack_error_data If the node contains more than one entry with the given key
	*
	* @return The value node for the given key, or a missing node if the key does
	*         not exist, or a nil node in case of error
	*
	* @see mpack_node_is_missing()
	*/
	node_map_str_optional :: proc(node: Node, str: cstring, length: c.size_t) -> Node ---

	/**
	* Returns the value node in the given map for the given null-terminated
	* string key.
	*
	* The key must exist within the map. Use mpack_node_map_cstr_optional() to
	* check for optional keys.
	*
	* The key must be unique. An error is flagged if the node has multiple
	* entries with the given key.
	*
	* @throws mpack_error_type If the node is not a map
	* @throws mpack_error_data If the node does not contain exactly one entry with the given key
	*
	* @return The value node for the given key, or a nil node in case of error
	*/
	node_map_cstr :: proc(node: Node, cstr: cstring) -> Node ---

	/**
	* Returns the value node in the given map for the given null-terminated
	* string key, or a missing node if the map does not contain the given key.
	*
	* The key must be unique. An error is flagged if the node has multiple
	* entries with the given key.
	*
	* @throws mpack_error_type If the node is not a map
	* @throws mpack_error_data If the node contains more than one entry with the given key
	*
	* @return The value node for the given key, or a missing node if the key does
	*         not exist, or a nil node in case of error
	*
	* @see mpack_node_is_missing()
	*/
	node_map_cstr_optional :: proc(node: Node, cstr: cstring) -> Node ---

	/**
	* Returns true if the given node map contains exactly one entry with the
	* given integer key.
	*
	* The key must be unique. An error is flagged if the node has multiple
	* entries with the given key.
	*
	* @throws mpack_error_type If the node is not a map
	* @throws mpack_error_data If the node contains more than one entry with the given key
	*/
	node_map_contains_int :: proc(node: Node, num: i64) -> bool ---

	/**
	* Returns true if the given node map contains exactly one entry with the
	* given unsigned integer key.
	*
	* The key must be unique. An error is flagged if the node has multiple
	* entries with the given key.
	*
	* @throws mpack_error_type If the node is not a map
	* @throws mpack_error_data If the node contains more than one entry with the given key
	*/
	node_map_contains_uint :: proc(node: Node, num: u64) -> bool ---

	/**
	* Returns true if the given node map contains exactly one entry with the
	* given string key.
	*
	* The key must be unique. An error is flagged if the node has multiple
	* entries with the given key.
	*
	* @throws mpack_error_type If the node is not a map
	* @throws mpack_error_data If the node contains more than one entry with the given key
	*/
	node_map_contains_str :: proc(node: Node, str: cstring, length: c.size_t) -> bool ---

	/**
	* Returns true if the given node map contains exactly one entry with the
	* given null-terminated string key.
	*
	* The key must be unique. An error is flagged if the node has multiple
	* entries with the given key.
	*
	* @throws mpack_error_type If the node is not a map
	* @throws mpack_error_data If the node contains more than one entry with the given key
	*/
	node_map_contains_cstr :: proc(node: Node, cstr: cstring) -> bool ---
}

