package main

import "../../mpack"
import "core:fmt"
import vmem "core:mem/virtual"
import "core:time"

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

sink: u64

run_single_roundtrip :: proc(mode_name: string, frame: ^World_Frame, as_array: bool) {
	scratch := make([dynamic]u8, 0, 8 * 1024 * 1024)
	defer delete(scratch)

	arena: vmem.Arena
	assert(vmem.arena_init_growing(&arena) == .None)
	defer vmem.arena_destroy(&arena)
	arena_alloc := vmem.arena_allocator(&arena)

	// Warmup once so caches and initial capacity are hot
	{
		assert(mpack.marshal_into(&scratch, frame^, as_array = as_array) == .ok)
		warm_out: World_Frame
		assert(
			mpack.unmarshal(scratch[:], &warm_out, as_array = as_array, allocator = arena_alloc) ==
			.ok,
		)
		vmem.arena_free_all(&arena)
	}

	t_start := time.tick_now()

	m_start := time.tick_now()
	m_err := mpack.marshal_into(&scratch, frame^, as_array = as_array)
	assert(m_err == .ok, fmt.tprintf("marshal_into failed: %v", m_err))
	m_dur := time.tick_since(m_start)

	u_start := time.tick_now()
	decoded: World_Frame
	u_err := mpack.unmarshal(scratch[:], &decoded, as_array = as_array, allocator = arena_alloc)
	assert(u_err == .ok, fmt.tprintf("unmarshal failed: %v", u_err))
	u_dur := time.tick_since(u_start)

	total_dur := time.tick_since(t_start)

	sink += u64(len(scratch)) + u64(len(decoded.entities))

	m_ms := f64(time.duration_nanoseconds(m_dur)) / 1e6
	u_ms := f64(time.duration_nanoseconds(u_dur)) / 1e6
	tot_ms := f64(time.duration_nanoseconds(total_dur)) / 1e6

	wire_mb := f64(len(scratch)) / (1024.0 * 1024.0)
	arena_mb := f64(arena.total_used) / (1024.0 * 1024.0)

	fmt.printfln(
		"[%s] entities=%d | wire=%.2f MB (%d B) | marshal=%.3f ms | unmarshal=%.3f ms | total=%.3f ms | arena=%.2f MB",
		mode_name,
		len(frame.entities),
		wire_mb,
		len(scratch),
		m_ms,
		u_ms,
		tot_ms,
		arena_mb,
	)
}

main :: proc() {
	entity_count := 100_000
	entities := make([]Entity_Snapshot, entity_count)
	defer delete(entities)

	for &e, idx in entities {
		e = Entity_Snapshot {
			entity_id = u64(10_000 + idx),
			pos       = {f32(idx % 256) * 0.5, f32((idx / 256) % 64), f32(idx % 128) * -0.25},
			rot       = quaternion(x = 0, y = 0.70710677, z = 0, w = 0.70710677),
			health    = 100,
			flags     = {.Grounded, .Moving},
			name      = "entity_unit",
		}
	}

	events := make(map[string]i32)
	defer delete(events)
	events["wave_spawn"] = 1
	events["storm_level"] = 2

	frame := World_Frame {
		tick     = 1_000_000,
		entities = entities,
		events   = events,
	}

	run_single_roundtrip("map", &frame, false)
	run_single_roundtrip("arr", &frame, true)

	if sink == 0 {
		fmt.println("")
	}
}
