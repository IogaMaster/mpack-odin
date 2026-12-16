package main

import "../../mpack"
import "core:fmt"
import "core:mem"
import vmem "core:mem/virtual"
import "core:time"

// --- Sample Structs ---

Small_Packet :: struct {
	id:      u64 `mpack:"id"`,
	seq:     u32 `mpack:"seq"`,
	x:       f32 `mpack:"x"`,
	y:       f32 `mpack:"y"`,
	active:  bool `mpack:"active"`,
	tag:     string `mpack:"tag"`,
	ignored: int `mpack:"-"`,
}

Entity_Snapshot :: struct {
	entity_id: u64,
	pos:       [3]f32,
	rot:       quaternion128,
	health:    i32,
	flags:     bit_set[enum {
		Grounded,
		Moving,
		Attacking,
	};u8],
	name:      string,
}

World_Frame :: struct {
	tick:     u64,
	entities: []Entity_Snapshot,
	events:   map[string]i32,
}

// --- Mega_Payload Types ---

Entity_Id :: distinct u64
Tag_Name :: distinct string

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
	Flag_150 = 150,
}
Large_Permissions :: bit_set[Large_Flag;[3]u64]

Axis :: enum {
	X,
	Y,
	Z,
}

Payload_Value :: union {
	i64,
	string,
	[2]f32,
}

Header_Bits :: bit_field u16 {
	version: u8  | 4,
	flags:   u8  | 4,
	channel: u16 | 8,
}

Node :: struct {
	label: string,
	next:  ^Node,
}

Mega_Payload :: struct {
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
	f16_val:      f16,
	f32_val:      f32,
	f64_val:      f64,
	active:       bool,
	b32_val:      b32,
	name:         string,
	distinct_str: Tag_Name,
	cstr_val:     cstring,
	letter:       rune,
	role_int:     Role,
	role_str:     Role `mpack:"role_name,string"`,
	perms:        Permissions,
	large_perms:  Large_Permissions,
	fixed_arr:    [3]f32,
	enum_arr:     [Axis]i32,
	raw_blob:     []u8,
	scores:       []i32,
	tags:         [dynamic]string,
	dyn_bytes:    [dynamic]u8,
	small_stack:  [dynamic; 4]u16,
	stats:        map[string]i32,
	id_lookup:    map[u32]string,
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
	omit_empty_s: string `mpack:",omitempty"`,
	omit_empty_i: int `mpack:",omitempty"`,
	keep_present: string `mpack:",omitempty"`,
	ignored_bool: bool `mpack:"-"`,
	ignored_ptr:  rawptr `mpack:"-"`,
}

// --- Benchmark Harness ---

Bench_Row :: struct {
	label:         string,
	iters:         int,
	ns_per_op:     f64,
	ops_per_sec:   f64,
	payload_bytes: int,
	mb_per_sec:    f64,
	alloc_per_op:  i64,
}

Alloc_Tracker :: struct {
	backing: mem.Allocator,
	bytes:   i64,
	count:   i64,
}

tracker_proc :: proc(
	data: rawptr,
	mode: mem.Allocator_Mode,
	size, alignment: int,
	old_memory: rawptr,
	old_size: int,
	location := #caller_location,
) -> (
	[]byte,
	mem.Allocator_Error,
) {
	t := (^Alloc_Tracker)(data)
	#partial switch mode {
	case .Alloc, .Alloc_Non_Zeroed:
		t.bytes += i64(size)
		t.count += 1
	case .Resize, .Resize_Non_Zeroed:
		if size > old_size {
			t.bytes += i64(size - old_size)
		}
		t.count += 1
	}
	return t.backing.procedure(
		t.backing.data,
		mode,
		size,
		alignment,
		old_memory,
		old_size,
		location,
	)
}

make_tracker :: proc(t: ^Alloc_Tracker, backing := context.allocator) -> mem.Allocator {
	t^ = Alloc_Tracker {
		backing = backing,
	}
	return mem.Allocator{procedure = tracker_proc, data = t}
}

print_header :: proc() {
	fmt.printfln(
		"%-38s | %9s | %11s | %12s | %9s | %10s | %11s",
		"Benchmark",
		"Iters",
		"ns / op",
		"ops / sec",
		"Wire Size",
		"Throughput",
		"Alloc / op",
	)
	fmt.println(
		"---------------------------------------+-----------+-------------+--------------+-----------+------------+------------",
	)
}

print_row :: proc(r: Bench_Row) {
	fmt.printfln(
		"%-38s | %9d | %11.2f | %12.0f | %7d B | %7.2f MB/s | %9d B",
		r.label,
		r.iters,
		r.ns_per_op,
		r.ops_per_sec,
		r.payload_bytes,
		r.mb_per_sec,
		r.alloc_per_op,
	)
}

sink: u64

bench_type :: proc(
	label: string,
	value: ^$T,
	iters: int,
	as_array := false,
) -> (
	marshal_row, into_row, unmarshal_row, roundtrip_row: Bench_Row,
) {
	mode_tag := "arr" if as_array else "map"

	// 1. Warmup & encode reference buffer
	ref_buf, w_err := mpack.marshal(value^, as_array = as_array)
	assert(w_err == .ok, fmt.tprintf("warmup marshal failed for %s: %v", label, w_err))
	defer delete(ref_buf)
	wire_len := len(ref_buf)

	arena: vmem.Arena
	assert(vmem.arena_init_growing(&arena) == .None)
	defer vmem.arena_destroy(&arena)
	arena_alloc := vmem.arena_allocator(&arena)

	{
		warm_out: T
		assert(
			mpack.unmarshal(ref_buf, &warm_out, as_array = as_array, allocator = arena_alloc) ==
			.ok,
		)
		vmem.arena_free_all(&arena)
	}

	// 2. Marshal benchmark (allocates returned []u8 per call)
	m_tracker: Alloc_Tracker
	m_alloc := make_tracker(&m_tracker)

	m_start := time.tick_now()
	for _ in 0 ..< iters {
		buf, err := mpack.marshal(value^, as_array = as_array, allocator = m_alloc)
		assert(err == .ok)
		sink += u64(len(buf))
		delete(buf, m_alloc)
	}
	m_ns := f64(time.duration_nanoseconds(time.tick_since(m_start)))
	m_ns_op := m_ns / f64(iters)
	m_ops := 1e9 / m_ns_op

	marshal_row = Bench_Row {
		label         = fmt.tprintf("%s [%s] (marshal)", label, mode_tag),
		iters         = iters,
		ns_per_op     = m_ns_op,
		ops_per_sec   = m_ops,
		payload_bytes = wire_len,
		mb_per_sec    = (f64(wire_len) * m_ops) / (1024.0 * 1024.0),
		alloc_per_op  = m_tracker.bytes / i64(iters),
	}

	// 3. marshal_into benchmark (reuses scratch buffer after initial growth)
	scratch := make([dynamic]u8, 0, wire_len * 2)
	defer delete(scratch)
	// Pre-warm scratch capacity once outside the timed loop
	assert(mpack.marshal_into(&scratch, value^, as_array = as_array) == .ok)

	i_tracker: Alloc_Tracker
	i_alloc := make_tracker(&i_tracker)

	i_start := time.tick_now()
	for _ in 0 ..< iters {
		i_err := mpack.marshal_into(&scratch, value^, as_array = as_array, allocator = i_alloc)
		assert(i_err == .ok)
		sink += u64(len(scratch))
	}
	i_ns := f64(time.duration_nanoseconds(time.tick_since(i_start)))
	i_ns_op := i_ns / f64(iters)
	i_ops := 1e9 / i_ns_op

	into_row = Bench_Row {
		label         = fmt.tprintf("%s [%s] (marshal_into)", label, mode_tag),
		iters         = iters,
		ns_per_op     = i_ns_op,
		ops_per_sec   = i_ops,
		payload_bytes = len(scratch),
		mb_per_sec    = (f64(len(scratch)) * i_ops) / (1024.0 * 1024.0),
		alloc_per_op  = i_tracker.bytes / i64(iters),
	}

	// 4. Unmarshal benchmark (arena-backed)
	u_tracker: Alloc_Tracker
	u_alloc := make_tracker(&u_tracker, arena_alloc)

	u_start := time.tick_now()
	for i in 0 ..< iters {
		out: T
		err := mpack.unmarshal(ref_buf, &out, as_array = as_array, allocator = u_alloc)
		assert(err == .ok)
		sink += u64(size_of(out))
		if (i & 255) == 255 {
			vmem.arena_free_all(&arena)
		}
	}
	u_ns := f64(time.duration_nanoseconds(time.tick_since(u_start)))
	u_ns_op := u_ns / f64(iters)
	u_ops := 1e9 / u_ns_op

	unmarshal_row = Bench_Row {
		label         = fmt.tprintf("%s [%s] (unmarshal)", label, mode_tag),
		iters         = iters,
		ns_per_op     = u_ns_op,
		ops_per_sec   = u_ops,
		payload_bytes = wire_len,
		mb_per_sec    = (f64(wire_len) * u_ops) / (1024.0 * 1024.0),
		alloc_per_op  = u_tracker.bytes / i64(iters),
	}

	// 5. Full round-trip benchmark (marshal_into + arena unmarshal)
	rt_tracker: Alloc_Tracker
	rt_alloc := make_tracker(&rt_tracker)
	vmem.arena_free_all(&arena)

	rt_start := time.tick_now()
	for i in 0 ..< iters {
		i_err := mpack.marshal_into(&scratch, value^, as_array = as_array, allocator = rt_alloc)
		assert(i_err == .ok)

		out: T
		u_err := mpack.unmarshal(scratch[:], &out, as_array = as_array, allocator = arena_alloc)
		assert(u_err == .ok)

		sink += u64(len(scratch))
		if (i & 255) == 255 {
			vmem.arena_free_all(&arena)
		}
	}
	rt_ns := f64(time.duration_nanoseconds(time.tick_since(rt_start)))
	rt_ns_op := rt_ns / f64(iters)
	rt_ops := 1e9 / rt_ns_op

	roundtrip_row = Bench_Row {
		label         = fmt.tprintf("%s [%s] (round-trip)", label, mode_tag),
		iters         = iters,
		ns_per_op     = rt_ns_op,
		ops_per_sec   = rt_ops,
		payload_bytes = wire_len,
		mb_per_sec    = (f64(wire_len) * rt_ops) / (1024.0 * 1024.0),
		alloc_per_op  = rt_tracker.bytes / i64(iters),
	}

	return marshal_row, into_row, unmarshal_row, roundtrip_row
}

main :: proc() {
	print_header()

	// 1. Small Packet (map mode)
	small := Small_Packet {
		id      = 420001,
		seq     = 99,
		x       = 12.5,
		y       = -8.25,
		active  = true,
		tag     = "player_move",
		ignored = 12345,
	}
	s_m, s_i, s_u, s_rt := bench_type("Small_Packet", &small, 200_000, as_array = false)
	print_row(s_m)
	print_row(s_i)
	print_row(s_u)
	print_row(s_rt)

	// 2. World Frame (map vs positional array)
	entities := make([]Entity_Snapshot, 32)
	defer delete(entities)
	for &e, idx in entities {
		e = Entity_Snapshot {
			entity_id = u64(1000 + idx),
			pos       = {f32(idx) * 1.5, 0.0, f32(idx) * -2.0},
			rot       = quaternion(x = 0, y = 0.707, z = 0, w = 0.707),
			health    = 100,
			flags     = {.Grounded, .Moving},
			name      = "crew_member",
		}
	}

	events := make(map[string]i32)
	defer delete(events)
	events["wave_spawn"] = 3
	events["pot_hauled"] = 12
	events["storm_level"] = 2

	frame := World_Frame {
		tick     = 987654,
		entities = entities,
		events   = events,
	}
	f_m, f_i, f_u, f_rt := bench_type("World_Frame (32 ent)", &frame, 25_000, as_array = false)
	print_row(f_m)
	print_row(f_i)
	print_row(f_u)
	print_row(f_rt)

	fa_m, fa_i, fa_u, fa_rt := bench_type("World_Frame (32 ent)", &frame, 25_000, as_array = true)
	print_row(fa_m)
	print_row(fa_i)
	print_row(fa_u)
	print_row(fa_rt)

	// 3. Mega Payload (map vs positional array)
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

	mega := Mega_Payload {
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

	m_m, m_i, m_u, m_rt := bench_type("Mega_Payload", &mega, 20_000, as_array = false)
	print_row(m_m)
	print_row(m_i)
	print_row(m_u)
	print_row(m_rt)

	ma_m, ma_i, ma_u, ma_rt := bench_type("Mega_Payload", &mega, 20_000, as_array = true)
	print_row(ma_m)
	print_row(ma_i)
	print_row(ma_u)
	print_row(ma_rt)

	if sink == 0 {
		fmt.println("")
	}
}
