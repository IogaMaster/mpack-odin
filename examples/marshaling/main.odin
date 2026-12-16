package main

import "../../mpack"
import "core:c"
import "core:fmt"
import vmem "core:mem/virtual"
import "core:slice"

main :: proc() {
	// Distinct types
	Entity_Id :: distinct u64
	Tag_Name :: distinct string

	// Enums & Bit_Sets
	Role :: enum u8 {
		Guest  = 0,
		Member = 1,
		Admin  = 2,
	}

	Permission :: enum {
		Read,
		Write,
		Execute,
		Delete,
	}
	Permissions :: bit_set[Permission;u32]

	Large_Flag :: enum u16 {
		Flag_0   = 0,
		Flag_150 = 150, // >128 bits -> array-backed bit_set (info.underlying == nil)
	}
	Large_Permissions :: bit_set[Large_Flag;[3]u64]

	// Enumerated array
	Axis :: enum {
		X,
		Y,
		Z,
	}

	// Union
	Payload_Value :: union {
		i64,
		string,
		[2]f32,
	}

	// Packed Bit_Field
	Header_Bits :: bit_field u16 {
		version: u8  | 4,
		flags:   u8  | 4,
		channel: u16 | 8,
	}

	// Self-referential node
	Node :: struct {
		label: string,
		next:  ^Node,
	}

	// Comprehensive mega-struct covering all supported Type_Info variants
	Mega_Payload :: struct {
		// 1. Integers & Distinct Integers
		uid:          Entity_Id `mpack:"uid"`,
		i8_val:       i8,
		i16_val:      i16,
		i32_val:      i32,
		i64_val:      i64,
		int_val:      int,
		u8_val:       u8,
		u16_val:      u16,
		u32_val:      u32,
		u64_val:      u64,
		uint_val:     uint,

		// 2. Floats, Booleans, Strings, Runes
		f16_val:      f16,
		f32_val:      f32,
		f64_val:      f64,
		active:       bool,
		b32_val:      b32,
		name:         string,
		distinct_str: Tag_Name,
		cstr_val:     cstring,
		letter:       rune,

		// 3. Enums & Bit_Sets
		role_int:     Role,
		role_str:     Role `mpack:"role_name,string"`,
		perms:        Permissions,
		large_perms:  Large_Permissions,

		// 4. Arrays, Slices, Dynamic Arrays, Fixed-Capacity Dynamic Arrays
		fixed_arr:    [3]f32,
		enum_arr:     [Axis]i32,
		raw_blob:     []u8,
		scores:       []i32,
		tags:         [dynamic]string,
		dyn_bytes:    [dynamic]u8,
		small_stack:  [dynamic; 4]u16,

		// 5. Maps (nested & varied keys)
		stats:        map[string]i32,
		id_lookup:    map[u32]string,

		// 6. Nested Structs, Pointers, Multi-Pointers, Unions
		meta:         struct {
			region: string `mpack:"reg"`,
			build:  u32,
			nested: struct {
				verified: bool,
				hash:     [4]u8,
			},
		},
		linked_list:  ^Node,
		null_ptr:     ^Node,
		multi_ptr:    [^]i32,
		variant_num:  Payload_Value,
		variant_str:  Payload_Value,
		variant_nil:  Payload_Value,

		// 7. Math, SIMD, Bit_Field, Any, Type_Id
		c64:          complex64,
		c128:         complex128,
		q128:         quaternion128,
		q256:         quaternion256,
		mat3:         matrix[3, 3]f32,
		simd_vec:     #simd[4]f32,
		packed_hdr:   Header_Bits,
		boxed_any:    any,
		nil_any:      any,
		stored_tid:   typeid,
		nil_tid:      typeid,

		// 8. Tag Rules (`omitempty` and `-`)
		omit_empty_s: string `mpack:",omitempty"`,
		omit_empty_i: int `mpack:",omitempty"`,
		keep_present: string `mpack:",omitempty"`,
		ignored_bool: bool `mpack:"-"`,
		ignored_ptr:  rawptr `mpack:"-"`,
	}

	// Build linked list & dynamic collections
	tail := Node {
		label = "tail",
		next  = nil,
	}
	head := Node {
		label = "head",
		next  = &tail,
	}

	multi_backing := [2]i32{777, 888}
	boxed_int := 9999

	tags := make([dynamic]string)
	defer delete(tags)
	append(&tags, "alpha", "beta", "gamma")

	dyn_bytes := make([dynamic]u8)
	defer delete(dyn_bytes)
	append(&dyn_bytes, 0xCA, 0xFE, 0xBA, 0xBE)

	small_stack: [dynamic; 4]u16
	append(&small_stack, 10, 20, 30)

	stats := make(map[string]i32)
	defer delete(stats)
	stats["kills"] = 14
	stats["deaths"] = 2

	id_lookup := make(map[u32]string)
	defer delete(id_lookup)
	id_lookup[1] = "spawn"
	id_lookup[2] = "boss_arena"

	payload := Mega_Payload {
		uid = 9001,
		i8_val = -42,
		i16_val = -1234,
		i32_val = -100_000,
		i64_val = -9_000_000_000,
		int_val = -77,
		u8_val = 250,
		u16_val = 65000,
		u32_val = 4_000_000_000,
		u64_val = 18_000_000_000_000,
		uint_val = 88,
		f16_val = 1.5,
		f32_val = 95.5,
		f64_val = 3.141592653589793,
		active = true,
		b32_val = true,
		name = "player_1",
		distinct_str = "distinct_tag",
		cstr_val = "hello_cstr",
		letter = 'Ω',
		role_int = .Admin,
		role_str = .Member,
		perms = {.Read, .Write, .Delete},
		large_perms = {.Flag_0, .Flag_150},
		fixed_arr = {1.0, 2.0, 3.0},
		enum_arr = {.X = 10, .Y = 20, .Z = 30},
		raw_blob = {0xDE, 0xAD, 0xBE, 0xEF},
		scores = {100, 200, 300, 400},
		tags = tags,
		dyn_bytes = dyn_bytes,
		small_stack = small_stack,
		stats = stats,
		id_lookup = id_lookup,
		meta = {region = "us-west", build = 42, nested = {verified = true, hash = {1, 2, 3, 4}}},
		linked_list = &head,
		null_ptr = nil,
		multi_ptr = raw_data(multi_backing[:]),
		variant_num = i64(1337),
		variant_str = "union_text",
		variant_nil = nil,
		c64 = 1 + 2i,
		c128 = 3 + 4i,
		q128 = quaternion(x = 1, y = 2, z = 3, w = 4),
		q256 = quaternion(x = 5, y = 6, z = 7, w = 8),
		mat3 = matrix[3, 3]f32{
			1, 2, 3,
			4, 5, 6,
			7, 8, 9,
		},
		simd_vec = {10, 20, 30, 40},
		packed_hdr = {version = 3, flags = 9, channel = 255},
		boxed_any = boxed_int,
		nil_any = nil,
		stored_tid = typeid_of(Mega_Payload),
		nil_tid = nil,
		omit_empty_s = "",
		omit_empty_i = 0,
		keep_present = "included!",
		ignored_bool = true,
		ignored_ptr = &head,
	}

	buf, err := mpack.marshal(payload)
	assert(err == .ok, fmt.tprintf("marshal failed: %v", err))
	defer delete(buf)

	fmt.printfln("encoded %d bytes!", len(buf))

	// Parse back with MPack's Tree API to verify integrity
	tree: mpack.Tree
	mpack.tree_init_data(&tree, cstring(raw_data(buf)), c.size_t(len(buf)))
	mpack.tree_parse(&tree)
	defer assert(mpack.tree_destroy(&tree) == .ok, "tree parse failed")

	root := mpack.tree_root(&tree)
	fmt.printfln("root map length: %d", mpack.node_map_count(root))
	fmt.printfln("uid: %d", mpack.node_u64(mpack.node_map_cstr(root, "uid")))
	fmt.printfln(
		"stored_tid: %q",
		string(
			([^]u8)(mpack.node_str(mpack.node_map_cstr(root, "stored_tid")))[:mpack.node_strlen(
				mpack.node_map_cstr(root, "stored_tid"),
			)],
		),
	)
	fmt.printfln(
		"linked_list.next.label: %q",
		string(
			([^]u8)(
				mpack.node_str(
					mpack.node_map_cstr(
						mpack.node_map_cstr(mpack.node_map_cstr(root, "linked_list"), "next"),
						"label",
					),
				),
			)[:4],
		),
	)

	// Round-trip unmarshal into a fresh struct using an arena
	arena: vmem.Arena
	assert(vmem.arena_init_growing(&arena) == .None)
	defer vmem.arena_destroy(&arena)
	arena_alloc := vmem.arena_allocator(&arena)

	decoded: Mega_Payload
	u_err := mpack.unmarshal(buf, &decoded, allocator = arena_alloc)
	assert(u_err == .ok, fmt.tprintf("unmarshal failed: %v", u_err))

	// 1. Integers & distinct types
	assert(decoded.uid == payload.uid)
	assert(decoded.i8_val == payload.i8_val)
	assert(decoded.i16_val == payload.i16_val)
	assert(decoded.i32_val == payload.i32_val)
	assert(decoded.i64_val == payload.i64_val)
	assert(decoded.int_val == payload.int_val)
	assert(decoded.u8_val == payload.u8_val)
	assert(decoded.u16_val == payload.u16_val)
	assert(decoded.u32_val == payload.u32_val)
	assert(decoded.u64_val == payload.u64_val)
	assert(decoded.uint_val == payload.uint_val)

	// 2. Floats, booleans, strings, runes
	assert(decoded.f16_val == payload.f16_val)
	assert(decoded.f32_val == payload.f32_val)
	assert(decoded.f64_val == payload.f64_val)
	assert(decoded.active == payload.active)
	assert(decoded.b32_val == payload.b32_val)
	assert(decoded.name == payload.name)
	assert(decoded.distinct_str == payload.distinct_str)
	assert(decoded.cstr_val == payload.cstr_val)
	assert(decoded.letter == payload.letter)

	// 3. Enums & bit_sets
	assert(decoded.role_int == payload.role_int)
	assert(decoded.role_str == payload.role_str)
	assert(decoded.perms == payload.perms)
	assert(decoded.large_perms == payload.large_perms)

	// 4. Arrays, slices, dynamic arrays, fixed-capacity dynamic arrays
	assert(decoded.fixed_arr == payload.fixed_arr)
	assert(decoded.enum_arr == payload.enum_arr)
	assert(slice.equal(decoded.raw_blob, payload.raw_blob))
	assert(slice.equal(decoded.scores, payload.scores))
	assert(slice.equal(decoded.tags[:], payload.tags[:]))
	assert(slice.equal(decoded.dyn_bytes[:], payload.dyn_bytes[:]))
	assert(len(decoded.small_stack) == len(payload.small_stack))
	assert(slice.equal(decoded.small_stack[:], payload.small_stack[:]))

	// 5. Maps
	assert(len(decoded.stats) == len(payload.stats))
	assert(decoded.stats["kills"] == 14 && decoded.stats["deaths"] == 2)
	assert(len(decoded.id_lookup) == len(payload.id_lookup))
	assert(decoded.id_lookup[1] == "spawn" && decoded.id_lookup[2] == "boss_arena")

	// 6. Nested structs, pointers, multi-pointers, unions
	assert(decoded.meta == payload.meta)
	assert(decoded.linked_list != nil && decoded.linked_list.label == "head")
	assert(decoded.linked_list.next != nil && decoded.linked_list.next.label == "tail")
	assert(decoded.linked_list.next.next == nil)
	assert(decoded.null_ptr == nil)
	assert(decoded.multi_ptr != nil && decoded.multi_ptr[0] == 777)
	assert(decoded.variant_num == i64(1337))
	assert(decoded.variant_str == "union_text")
	assert(decoded.variant_nil == nil)

	// 7. Math, SIMD, bit_field
	assert(decoded.c64 == payload.c64)
	assert(decoded.c128 == payload.c128)
	assert(decoded.q128 == payload.q128)
	assert(decoded.q256 == payload.q256)
	assert(decoded.mat3 == payload.mat3)
	assert(decoded.simd_vec == payload.simd_vec)
	assert(decoded.packed_hdr == payload.packed_hdr)

	// 8. Tag rules (`omitempty` and `-`)
	assert(decoded.omit_empty_s == "")
	assert(decoded.omit_empty_i == 0)
	assert(decoded.keep_present == "included!")
	assert(decoded.ignored_bool == false)
	assert(decoded.ignored_ptr == nil)

	// --- Required Field Validation Test ---
	Packet :: struct {
		id:    u64 `mpack:"uid,required"`,
		label: string,
	}

	Partial_Packet :: struct {
		label: string,
	}

	// 1. Missing required field -> must return .error_data
	partial_buf, p_err := mpack.marshal(Partial_Packet{label = "incomplete"})
	assert(p_err == .ok)
	defer delete(partial_buf)

	bad_packet: Packet
	req_err := mpack.unmarshal(partial_buf, &bad_packet, allocator = arena_alloc)
	assert(req_err == .error_data, fmt.tprintf("expected .error_data, got %v", req_err))

	// 2. Present required field -> must succeed
	full_buf, f_err := mpack.marshal(Packet{id = 123, label = "complete"})
	assert(f_err == .ok)
	defer delete(full_buf)

	good_packet: Packet
	ok_err := mpack.unmarshal(full_buf, &good_packet, allocator = arena_alloc)
	assert(ok_err == .ok && good_packet.id == 123 && good_packet.label == "complete")

	fmt.println("required tag validation verified!")

	fmt.println("round-trip unmarshal verified!")
}
