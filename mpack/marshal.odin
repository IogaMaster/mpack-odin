package mpack

import "base:runtime"
import "core:c"
import "core:c/libc"
import "core:fmt"
import "core:mem"
import "core:reflect"
import "core:slice"
import "core:strings"

Cached_Field :: struct {
	name:       string,
	offset:     uintptr,
	type:       ^runtime.Type_Info,
	base_type:  ^runtime.Type_Info,
	skip:       bool,
	omit_empty: bool,
	required:   bool,
	enum_str:   bool,
}

Cached_Struct :: struct {
	fields:  []Cached_Field,
	has_req: bool,
}

@(private = "file")
struct_cache: map[typeid]Cached_Struct
@(private = "file")
cache_arena: mem.Arena
@(private = "file")
cache_arena_ready := false

get_cached_struct :: proc(id: typeid) -> Cached_Struct {
	if !cache_arena_ready {
		// Backing buffer for cached struct metadata across the process lifetime
		backing, _ := mem.alloc_bytes(256 * 1024, 16, context.allocator)
		mem.arena_init(&cache_arena, backing)
		cache_arena_ready = true
	}

	if cached, ok := struct_cache[id]; ok {
		return cached
	}

	raw_fields := reflect.struct_fields_zipped(id)
	cache_alloc := mem.arena_allocator(&cache_arena)
	out_fields, _ := make([]Cached_Field, len(raw_fields), cache_alloc)
	has_req := false

	for f, idx in raw_fields {
		f_base := runtime.type_info_base(f.type)
		tag, has_tag := reflect.struct_tag_lookup(f.tag, "mpack")

		skip := has_tag && tag == "-"
		field_name := f.name
		omit_empty := false
		required := false
		enum_str := false

		if has_tag && !skip {
			name, _, opts := strings.partition(tag, ",")
			if name != "" {
				field_name = strings.clone(name, cache_alloc)
			}
			omit_empty = strings.contains(opts, "omitempty")
			required = strings.contains(opts, "required")
			if required {
				has_req = true
			}
			_, is_enum := f_base.variant.(^runtime.Type_Info_Enum)
			enum_str = is_enum && strings.contains(opts, "string")
		}

		out_fields[idx] = Cached_Field {
			name       = field_name,
			offset     = f.offset,
			type       = f.type,
			base_type  = f_base,
			skip       = skip,
			omit_empty = omit_empty,
			required   = required,
			enum_str   = enum_str,
		}
	}

	entry := Cached_Struct {
		fields  = out_fields,
		has_req = has_req,
	}
	struct_cache[id] = entry
	return entry
}

marshal_into :: proc(
	scratch: ^[dynamic]u8,
	v: any,
	as_array := false,
	allocator := context.allocator,
	temp_allocator := context.temp_allocator,
	loc := #caller_location,
) -> Error {
	clear(scratch)
	buf, err := marshal(v, as_array, allocator, temp_allocator, loc)
	if err != .ok do return err
	append(scratch, ..buf)
	delete(buf, allocator)
	return .ok
}

marshal :: proc(
	v: any,
	as_array := false,
	allocator := context.allocator,
	temp_allocator := context.temp_allocator,
	loc := #caller_location,
	_writer: ^Writer = nil,
) -> (
	buf: []u8,
	err: Error,
) {
	context.temp_allocator = temp_allocator

	writer: Writer
	data: cstring
	size: c.size_t
	w := _writer

	if w == nil {
		writer_init_growable(&writer, &data, &size)
		w = &writer
	}
	defer if _writer == nil {
		if err != .ok {
			writer_destroy(&writer)
		}
		if data != nil {
			libc.free(rawptr(data))
		}
	}

	if v.data == nil || v.id == nil {
		write_nil(w)
		return nil, .ok
	}

	base_type := runtime.type_info_base(type_info_of(v.id))

	switch info in base_type.variant {
	case ^runtime.Type_Info_Integer:
		if info.signed {
			switch base_type.size {
			case 1:
				write(w, i64((^i8)(v.data)^))
			case 2:
				write(w, i64((^i16)(v.data)^))
			case 4:
				write(w, i64((^i32)(v.data)^))
			case 8:
				write(w, (^i64)(v.data)^)
			case:
				return nil, .error_unsupported
			}
		} else {
			switch base_type.size {
			case 1:
				write(w, u64((^u8)(v.data)^))
			case 2:
				write(w, u64((^u16)(v.data)^))
			case 4:
				write(w, u64((^u32)(v.data)^))
			case 8:
				write(w, (^u64)(v.data)^)
			case:
				return nil, .error_unsupported
			}
		}

	case ^runtime.Type_Info_Float:
		switch base_type.size {
		case 2:
			write(w, f32((^f16)(v.data)^))
		case 4:
			write(w, (^f32)(v.data)^)
		case 8:
			write(w, (^f64)(v.data)^)
		case:
			return nil, .error_unsupported
		}

	case ^runtime.Type_Info_Boolean:
		switch base_type.size {
		case 1:
			write(w, (^bool)(v.data)^)
		case 2:
			write(w, bool((^b16)(v.data)^))
		case 4:
			write(w, bool((^b32)(v.data)^))
		case 8:
			write(w, bool((^b64)(v.data)^))
		case:
			return nil, .error_unsupported
		}

	case ^runtime.Type_Info_String:
		if info.is_cstring {
			write(w, (^cstring)(v.data)^)
		} else {
			write(w, (^string)(v.data)^)
		}

	case ^runtime.Type_Info_Enum:
		val, ok := reflect.as_int(any{v.data, info.base.id})
		if !ok {
			fmt.eprintfln("unsupported enum: %v", v.id)
			return nil, .error_unsupported
		}
		write(w, val)

	case ^runtime.Type_Info_Bit_Set:
		if info.underlying != nil {
			if _, is_int := runtime.type_info_base(info.underlying).variant.(^runtime.Type_Info_Integer);
			   is_int {
				val, ok := reflect.as_uint(any{v.data, info.underlying.id})
				if !ok {
					fmt.eprintfln("unsupported bit_set: %v", v.id)
					return nil, .error_unsupported
				}
				write(w, val)
				break
			}
		}
		write(w, ([^]u8)(v.data)[:base_type.size])

	case ^runtime.Type_Info_Array:
		build_array(w)
		for i in 0 ..< info.count {
			elem_ptr := rawptr(uintptr(v.data) + uintptr(i * info.elem_size))
			marshal(
				any{elem_ptr, info.elem.id},
				as_array,
				allocator,
				temp_allocator,
				loc,
				w,
			) or_return
		}
		complete_array(w)
	case ^runtime.Type_Info_Enumerated_Array:
		build_array(w)
		for i in 0 ..< info.count {
			elem_ptr := rawptr(uintptr(v.data) + uintptr(i * info.elem_size))
			marshal(
				any{elem_ptr, info.elem.id},
				as_array,
				allocator,
				temp_allocator,
				loc,
				w,
			) or_return
		}
		complete_array(w)

	case ^runtime.Type_Info_Slice:
		raw := (^runtime.Raw_Slice)(v.data)^
		if info.elem.id == u8 {
			if raw.len == 0 || raw.data == nil {
				write(w, ([]u8)(nil))
			} else {
				write(w, ([^]u8)(raw.data)[:raw.len])
			}
		} else {
			build_array(w)
			for i in 0 ..< raw.len {
				elem_ptr := rawptr(uintptr(raw.data) + uintptr(i * info.elem_size))
				marshal(
					any{elem_ptr, info.elem.id},
					as_array,
					allocator,
					temp_allocator,
					loc,
					w,
				) or_return
			}
			complete_array(w)
		}

	case ^runtime.Type_Info_Dynamic_Array:
		raw := (^runtime.Raw_Dynamic_Array)(v.data)^
		if info.elem.id == u8 {
			if raw.len == 0 || raw.data == nil {
				write(w, ([]u8)(nil))
			} else {
				write(w, ([^]u8)(raw.data)[:raw.len])
			}
		} else {
			build_array(w)
			for i in 0 ..< raw.len {
				elem_ptr := rawptr(uintptr(raw.data) + uintptr(i * info.elem_size))
				marshal(
					any{elem_ptr, info.elem.id},
					as_array,
					allocator,
					temp_allocator,
					loc,
					w,
				) or_return
			}
			complete_array(w)
		}

	case ^runtime.Type_Info_Fixed_Capacity_Dynamic_Array:
		count := (^int)(uintptr(v.data) + info.len_offset)^
		if info.elem.id == u8 {
			if count == 0 {
				write(w, ([]u8)(nil))
			} else {
				write(w, ([^]u8)(v.data)[:count])
			}
		} else {
			build_array(w)
			for i in 0 ..< count {
				elem_ptr := rawptr(uintptr(v.data) + uintptr(i * info.elem_size))
				marshal(
					any{elem_ptr, info.elem.id},
					as_array,
					allocator,
					temp_allocator,
					loc,
					w,
				) or_return
			}
			complete_array(w)
		}

	case ^runtime.Type_Info_Map:
		raw := (^runtime.Raw_Map)(v.data)^
		mi := info.map_info

		build_map(w)
		if raw.len > 0 && mi != nil {
			cap := runtime.map_cap(raw)
			ks, vs, hs, _, _ := runtime.map_kvh_data_dynamic(raw, mi)
			for i in 0 ..< cap {
				if !runtime.map_hash_is_valid(hs[i]) do continue
				key_ptr := rawptr(runtime.map_cell_index_dynamic(ks, mi.ks, uintptr(i)))
				val_ptr := rawptr(runtime.map_cell_index_dynamic(vs, mi.vs, uintptr(i)))
				marshal(
					any{key_ptr, info.key.id},
					as_array,
					allocator,
					temp_allocator,
					loc,
					w,
				) or_return
				marshal(
					any{val_ptr, info.value.id},
					as_array,
					allocator,
					temp_allocator,
					loc,
					w,
				) or_return
			}
		}
		complete_map(w)

	case ^runtime.Type_Info_Struct:
		cached := get_cached_struct(v.id)
		if as_array {
			build_array(w)
			for field in cached.fields {
				if field.skip do continue
				field_any := any{rawptr(uintptr(v.data) + field.offset), field.type.id}
				if field.enum_str {
					name := reflect.enum_string(field_any)
					if name == "" {
						fmt.eprintfln("unsupported enum string: %v", field.type.id)
						return nil, .error_unsupported
					}
					write(w, name)
				} else {
					marshal(field_any, as_array, allocator, temp_allocator, loc, w) or_return
				}
			}
			complete_array(w)
		} else {
			build_map(w)
			for field in cached.fields {
				if field.skip do continue
				field_any := any{rawptr(uintptr(v.data) + field.offset), field.type.id}
				if field.omit_empty && mem.check_zero_ptr(field_any.data, field.base_type.size) {
					continue
				}
				write(w, field.name)
				if field.enum_str {
					name := reflect.enum_string(field_any)
					if name == "" {
						fmt.eprintfln("unsupported enum string: %v", field.type.id)
						return nil, .error_unsupported
					}
					write(w, name)
				} else {
					marshal(field_any, as_array, allocator, temp_allocator, loc, w) or_return
				}
			}
			complete_map(w)
		}

	case ^runtime.Type_Info_Union:
		active := reflect.get_union_variant(v)
		if active.id == nil || active.data == nil {
			write_nil(w)
		} else {
			marshal(active, as_array, allocator, temp_allocator, loc, w) or_return
		}

	case ^runtime.Type_Info_Pointer:
		ptr := (^rawptr)(v.data)^
		if ptr == nil || info.elem == nil {
			write_nil(w)
		} else {
			marshal(any{ptr, info.elem.id}, as_array, allocator, temp_allocator, loc, w) or_return
		}

	case ^runtime.Type_Info_Multi_Pointer:
		ptr := (^rawptr)(v.data)^
		if ptr == nil || info.elem == nil {
			write_nil(w)
		} else {
			marshal(any{ptr, info.elem.id}, as_array, allocator, temp_allocator, loc, w) or_return
		}

	case ^runtime.Type_Info_Rune:
		write(w, i32((^rune)(v.data)^))

	case ^runtime.Type_Info_Complex:
		elem_size := base_type.size / 2
		elem_id := typeid_of(f32) if elem_size == 4 else typeid_of(f64)
		build_array(w)
		for i in 0 ..< 2 {
			elem_ptr := rawptr(uintptr(v.data) + uintptr(i * elem_size))
			marshal(any{elem_ptr, elem_id}, as_array, allocator, temp_allocator, loc, w) or_return
		}
		complete_array(w)

	case ^runtime.Type_Info_Quaternion:
		elem_size := base_type.size / 4
		elem_id := typeid_of(f32) if elem_size == 4 else typeid_of(f64)
		build_array(w)
		for i in 0 ..< 4 {
			elem_ptr := rawptr(uintptr(v.data) + uintptr(i * elem_size))
			marshal(any{elem_ptr, elem_id}, as_array, allocator, temp_allocator, loc, w) or_return
		}
		complete_array(w)

	case ^runtime.Type_Info_Matrix:
		build_array(w)
		for col in 0 ..< info.column_count {
			for row in 0 ..< info.row_count {
				idx := col * info.elem_stride + row
				elem_ptr := rawptr(uintptr(v.data) + uintptr(idx * info.elem_size))
				marshal(
					any{elem_ptr, info.elem.id},
					as_array,
					allocator,
					temp_allocator,
					loc,
					w,
				) or_return
			}
		}
		complete_array(w)

	case ^runtime.Type_Info_Simd_Vector:
		build_array(w)
		for i in 0 ..< info.count {
			elem_ptr := rawptr(uintptr(v.data) + uintptr(i * info.elem_size))
			marshal(
				any{elem_ptr, info.elem.id},
				as_array,
				allocator,
				temp_allocator,
				loc,
				w,
			) or_return
		}
		complete_array(w)

	case ^runtime.Type_Info_Any:
		inner := (^any)(v.data)^
		if inner.id == nil || inner.data == nil {
			write_nil(w)
		} else {
			marshal(inner, as_array, allocator, temp_allocator, loc, w) or_return
		}

	case ^runtime.Type_Info_Bit_Field:
		marshal(
			any{v.data, info.backing_type.id},
			as_array,
			allocator,
			temp_allocator,
			loc,
			w,
		) or_return

	case ^runtime.Type_Info_Type_Id:
		id := (^typeid)(v.data)^
		if id == nil {
			write_nil(w)
		} else {
			write(w, fmt.tprint(id))
		}

	case ^runtime.Type_Info_Named,
	     ^runtime.Type_Info_Procedure,
	     ^runtime.Type_Info_Parameters,
	     ^runtime.Type_Info_Soa_Pointer:
		fmt.eprintfln("unsupported variant: %v (%v)", v.id, base_type.variant)
		return nil, .error_unsupported
	}

	if _writer == nil {
		if w_err := writer_destroy(&writer); w_err != .ok {
			return nil, w_err
		}
		return slice.clone(([^]u8)(data)[:size], allocator, loc), .ok
	}

	return nil, .ok
}
