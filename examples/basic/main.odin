package main

import "../../mpack"
import "core:c"
import "core:c/libc"
import "core:fmt"

main :: proc() {
	// 1. Encode a MessagePack map into a growable memory buffer
	writer: mpack.Writer
	data: cstring
	size: c.size_t

	mpack.writer_init_growable(&writer, &data, &size)
	mpack.build_map(&writer)

	mpack.write_cstr(&writer, "title")
	mpack.write_cstr(&writer, "mpack-odin")

	mpack.write_cstr(&writer, "version")
	mpack.write_i32(&writer, 1)

	mpack.write_cstr(&writer, "active")
	mpack.write_bool(&writer, true)

	mpack.write_cstr(&writer, "scores")
	mpack.build_array(&writer)
	mpack.write_float(&writer, 98.5)
	mpack.write_float(&writer, 100.0)
	mpack.complete_array(&writer)

	mpack.complete_map(&writer)

	assert(mpack.writer_destroy(&writer) == .ok, "failed to encode MessagePack")
	defer if data != nil do libc.free(rawptr(data))

	// 2. Decode the buffer using the Tree API
	tree: mpack.Tree
	mpack.tree_init_data(&tree, data, size)
	mpack.tree_parse(&tree)
	defer assert(mpack.tree_destroy(&tree) == .ok, "failed to parse MessagePack")

	root := mpack.tree_root(&tree)

	title_node := mpack.node_map_cstr(root, "title")
	title := string(([^]u8)(mpack.node_str(title_node))[:mpack.node_strlen(title_node)])
	version := mpack.node_i32(mpack.node_map_cstr(root, "version"))
	active := mpack.node_bool(mpack.node_map_cstr(root, "active"))

	scores_node := mpack.node_map_cstr(root, "scores")
	s0 := mpack.node_float(mpack.node_array_at(scores_node, 0))
	s1 := mpack.node_float(mpack.node_array_at(scores_node, 1))

	fmt.printfln(
		"encoded %d bytes -> title=%q version=%d active=%v scores=[%.1f, %.1f]",
		size,
		title,
		version,
		active,
		s0,
		s1,
	)
}
