package mpack

import "base:runtime"
import "core:c"
import "core:mem"
import "core:reflect"

unmarshal :: proc(
	buf: []u8,
	v: any,
	as_array := false,
	allocator := context.allocator,
	temp_allocator := context.temp_allocator,
	loc := #caller_location,
	_reader: ^Reader = nil,
) -> (
	err: Error,
) {
	context.allocator = allocator
	context.temp_allocator = temp_allocator

	reader: Reader
	r := _reader

	if r == nil {
		reader_init_data(&reader, cstring(raw_data(buf)), c.size_t(len(buf)))
		r = &reader
	}
	defer if _reader == nil {
		if destroy_err := reader_destroy(&reader); err == .ok && destroy_err != .ok {
			err = destroy_err
		}
	}

	target := v
	if _reader == nil {
		if target.data == nil || target.id == nil do return .error_invalid
		ptr_info :=
			runtime.type_info_base(type_info_of(target.id)).variant.(^runtime.Type_Info_Pointer) or_else nil
		if ptr_info == nil || ptr_info.elem == nil do return .error_invalid
		ptr := (^rawptr)(target.data)^
		if ptr == nil do return .error_invalid
		target = any{ptr, ptr_info.elem.id}
	}

	base_type := runtime.type_info_base(type_info_of(target.id))

	switch info in base_type.variant {
	case ^runtime.Type_Info_Integer:
		if info.signed {
			val := expect_i64(r)
			if r.error != .ok do return r.error
			switch base_type.size {
			case 1:
				(^i8)(target.data)^ = i8(val)
			case 2:
				(^i16)(target.data)^ = i16(val)
			case 4:
				(^i32)(target.data)^ = i32(val)
			case 8:
				(^i64)(target.data)^ = val
			case:
				return .error_unsupported
			}
		} else {
			val := expect_u64(r)
			if r.error != .ok do return r.error
			switch base_type.size {
			case 1:
				(^u8)(target.data)^ = u8(val)
			case 2:
				(^u16)(target.data)^ = u16(val)
			case 4:
				(^u32)(target.data)^ = u32(val)
			case 8:
				(^u64)(target.data)^ = val
			case:
				return .error_unsupported
			}
		}

	case ^runtime.Type_Info_Float:
		switch base_type.size {
		case 2:
			val := expect_float(r)
			if r.error != .ok do return r.error
			(^f16)(target.data)^ = f16(val)
		case 4:
			val := expect_float(r)
			if r.error != .ok do return r.error
			(^f32)(target.data)^ = val
		case 8:
			val := expect_double(r)
			if r.error != .ok do return r.error
			(^f64)(target.data)^ = val
		case:
			return .error_unsupported
		}

	case ^runtime.Type_Info_Boolean:
		val := expect_bool(r)
		if r.error != .ok do return r.error
		switch base_type.size {
		case 1:
			(^bool)(target.data)^ = val
		case 2:
			(^b16)(target.data)^ = b16(val)
		case 4:
			(^b32)(target.data)^ = b32(val)
		case 8:
			(^b64)(target.data)^ = b64(val)
		case:
			return .error_unsupported
		}

	case ^runtime.Type_Info_String:
		if info.is_cstring {
			if peek_tag(r).type == .nil {
				expect_nil(r)
				(^cstring)(target.data)^ = nil
			} else {
				slen := expect_str(r)
				if r.error != .ok do return r.error
				str_buf, alloc_err := make([]u8, slen + 1, allocator, loc)
				if alloc_err != nil do return .error_memory
				if slen > 0 {
					read_bytes(r, cstring(raw_data(str_buf)), c.size_t(slen))
				}
				if r.error != .ok do return r.error
				str_buf[slen] = 0
				(^cstring)(target.data)^ = cstring(raw_data(str_buf))
			}
		} else {
			slen := expect_str(r)
			if r.error != .ok do return r.error
			if slen == 0 {
				(^string)(target.data)^ = ""
			} else {
				str_buf, alloc_err := make([]u8, slen, allocator, loc)
				if alloc_err != nil do return .error_memory
				read_bytes(r, cstring(raw_data(str_buf)), c.size_t(slen))
				if r.error != .ok do return r.error
				(^string)(target.data)^ = string(str_buf)
			}
		}

	case ^runtime.Type_Info_Enum:
		if peek_tag(r).type == .str {
			slen := expect_str(r)
			if r.error != .ok do return r.error
			name_buf, alloc_err := make([]u8, slen, temp_allocator, loc)
			if alloc_err != nil do return .error_memory
			if slen > 0 {
				read_bytes(r, cstring(raw_data(name_buf)), c.size_t(slen))
			}
			if r.error != .ok do return r.error

			name := string(name_buf)
			found := false
			for enum_name, idx in info.names {
				if enum_name == name {
					val := info.values[idx]
					switch info.base.size {
					case 1:
						(^i8)(target.data)^ = i8(val)
					case 2:
						(^i16)(target.data)^ = i16(val)
					case 4:
						(^i32)(target.data)^ = i32(val)
					case 8:
						(^i64)(target.data)^ = i64(val)
					case:
						return .error_unsupported
					}
					found = true
					break
				}
			}
			if !found do return .error_data
		} else {
			unmarshal(
				nil,
				any{target.data, info.base.id},
				as_array,
				allocator,
				temp_allocator,
				loc,
				r,
			) or_return
		}

	case ^runtime.Type_Info_Bit_Set:
		if info.underlying != nil {
			if _, is_int := runtime.type_info_base(info.underlying).variant.(^runtime.Type_Info_Integer);
			   is_int {
				unmarshal(
					nil,
					any{target.data, info.underlying.id},
					as_array,
					allocator,
					temp_allocator,
					loc,
					r,
				) or_return
				break
			}
		}
		blen := expect_bin(r)
		if r.error != .ok do return r.error
		if int(blen) != base_type.size do return .error_type
		if blen > 0 {
			read_bytes(r, cstring(target.data), c.size_t(blen))
			if r.error != .ok do return r.error
		}

	case ^runtime.Type_Info_Array:
		alen := expect_array(r)
		if r.error != .ok do return r.error
		if int(alen) != info.count do return .error_type
		for i in 0 ..< info.count {
			elem_ptr := rawptr(uintptr(target.data) + uintptr(i * info.elem_size))
			unmarshal(
				nil,
				any{elem_ptr, info.elem.id},
				as_array,
				allocator,
				temp_allocator,
				loc,
				r,
			) or_return
		}

	case ^runtime.Type_Info_Enumerated_Array:
		alen := expect_array(r)
		if r.error != .ok do return r.error
		if int(alen) != info.count do return .error_type
		for i in 0 ..< info.count {
			elem_ptr := rawptr(uintptr(target.data) + uintptr(i * info.elem_size))
			unmarshal(
				nil,
				any{elem_ptr, info.elem.id},
				as_array,
				allocator,
				temp_allocator,
				loc,
				r,
			) or_return
		}

	case ^runtime.Type_Info_Slice:
		if info.elem.id == u8 {
			blen := expect_bin(r)
			if r.error != .ok do return r.error
			if blen == 0 {
				(^[]u8)(target.data)^ = nil
			} else {
				out_bytes, alloc_err := make([]u8, blen, allocator, loc)
				if alloc_err != nil do return .error_memory
				read_bytes(r, cstring(raw_data(out_bytes)), c.size_t(blen))
				if r.error != .ok do return r.error
				(^[]u8)(target.data)^ = out_bytes
			}
		} else {
			alen := expect_array(r)
			if r.error != .ok do return r.error
			raw := (^runtime.Raw_Slice)(target.data)
			if alen == 0 {
				raw^ = {}
			} else {
				mem_bytes, alloc_err := mem.alloc_bytes(
					int(alen) * info.elem_size,
					info.elem.align,
					allocator,
					loc,
				)
				if alloc_err != nil do return .error_memory
				raw.data = raw_data(mem_bytes)
				raw.len = int(alen)
				for i in 0 ..< int(alen) {
					elem_ptr := rawptr(uintptr(raw.data) + uintptr(i * info.elem_size))
					unmarshal(
						nil,
						any{elem_ptr, info.elem.id},
						as_array,
						allocator,
						temp_allocator,
						loc,
						r,
					) or_return
				}
			}
		}

	case ^runtime.Type_Info_Dynamic_Array:
		if info.elem.id == u8 {
			blen := expect_bin(r)
			if r.error != .ok do return r.error
			dyn, alloc_err := make([dynamic]u8, blen, allocator, loc)
			if alloc_err != nil do return .error_memory
			if blen > 0 {
				read_bytes(r, cstring(raw_data(dyn)), c.size_t(blen))
				if r.error != .ok do return r.error
			}
			(^[dynamic]u8)(target.data)^ = dyn
		} else {
			alen := expect_array(r)
			if r.error != .ok do return r.error
			raw := (^runtime.Raw_Dynamic_Array)(target.data)
			raw^ = runtime.Raw_Dynamic_Array {
				allocator = allocator,
			}
			if alen > 0 {
				mem_bytes, alloc_err := mem.alloc_bytes(
					int(alen) * info.elem_size,
					info.elem.align,
					allocator,
					loc,
				)
				if alloc_err != nil do return .error_memory
				raw.data = raw_data(mem_bytes)
				raw.len = int(alen)
				raw.cap = int(alen)
				for i in 0 ..< int(alen) {
					elem_ptr := rawptr(uintptr(raw.data) + uintptr(i * info.elem_size))
					unmarshal(
						nil,
						any{elem_ptr, info.elem.id},
						as_array,
						allocator,
						temp_allocator,
						loc,
						r,
					) or_return
				}
			}
		}

	case ^runtime.Type_Info_Fixed_Capacity_Dynamic_Array:
		if info.elem.id == u8 {
			blen := expect_bin(r)
			if r.error != .ok do return r.error
			if int(blen) > info.capacity do return .error_too_big
			if blen > 0 {
				read_bytes(r, cstring(target.data), c.size_t(blen))
				if r.error != .ok do return r.error
			}
			(^int)(uintptr(target.data) + info.len_offset)^ = int(blen)
		} else {
			alen := expect_array(r)
			if r.error != .ok do return r.error
			if int(alen) > info.capacity do return .error_too_big
			for i in 0 ..< int(alen) {
				elem_ptr := rawptr(uintptr(target.data) + uintptr(i * info.elem_size))
				unmarshal(
					nil,
					any{elem_ptr, info.elem.id},
					as_array,
					allocator,
					temp_allocator,
					loc,
					r,
				) or_return
			}
			(^int)(uintptr(target.data) + info.len_offset)^ = int(alen)
		}

	case ^runtime.Type_Info_Map:
		mlen := expect_map(r)
		if r.error != .ok do return r.error
		raw := (^runtime.Raw_Map)(target.data)
		raw^ = runtime.Raw_Map {
			allocator = allocator,
		}
		mi := info.map_info
		if mlen > 0 && mi != nil {
			tmp_key, k_err := mem.alloc_bytes(info.key.size, info.key.align, temp_allocator, loc)
			tmp_val, v_err := mem.alloc_bytes(
				info.value.size,
				info.value.align,
				temp_allocator,
				loc,
			)
			if k_err != nil || v_err != nil do return .error_memory

			for _ in 0 ..< mlen {
				mem.zero_slice(tmp_key)
				mem.zero_slice(tmp_val)
				unmarshal(
					nil,
					any{raw_data(tmp_key), info.key.id},
					as_array,
					allocator,
					temp_allocator,
					loc,
					r,
				) or_return
				unmarshal(
					nil,
					any{raw_data(tmp_val), info.value.id},
					as_array,
					allocator,
					temp_allocator,
					loc,
					r,
				) or_return
				hash := mi.key_hasher(raw_data(tmp_key), runtime.map_seed(raw^))
				runtime.__dynamic_map_set(raw, mi, hash, raw_data(tmp_key), raw_data(tmp_val), loc)
			}
		}

	case ^runtime.Type_Info_Struct:
		cached := get_cached_struct(target.id)
		if as_array {
			alen := expect_array(r)
			if r.error != .ok do return r.error

			active_idx := 0
			for field in cached.fields {
				if field.skip do continue
				if int(alen) <= active_idx {
					if field.required do return .error_data
					break
				}
				field_any := any{rawptr(uintptr(target.data) + field.offset), field.type.id}
				unmarshal(nil, field_any, as_array, allocator, temp_allocator, loc, r) or_return
				active_idx += 1
			}
			// Discard any trailing extra array elements if sender has extra fields
			for int(alen) > active_idx {
				discard(r)
				if r.error != .ok do return r.error
				active_idx += 1
			}
		} else {
			mlen := expect_map(r)
			if r.error != .ok do return r.error

			seen: [128]bool
			dyn_seen: []bool
			if len(cached.fields) > 128 {
				s_err: mem.Allocator_Error
				dyn_seen, s_err = make([]bool, len(cached.fields), temp_allocator, loc)
				if s_err != nil do return .error_memory
			}

			for _ in 0 ..< mlen {
				klen := expect_str(r)
				if r.error != .ok do return r.error
				key_buf, alloc_err := make([]u8, klen, temp_allocator, loc)
				if alloc_err != nil do return .error_memory
				if klen > 0 {
					read_bytes(r, cstring(raw_data(key_buf)), c.size_t(klen))
				}
				if r.error != .ok do return r.error

				key := string(key_buf)
				matched := false
				for field, idx in cached.fields {
					if field.skip do continue
					if field.name == key {
						if len(cached.fields) <= 128 {
							seen[idx] = true
						} else {
							dyn_seen[idx] = true
						}
						field_any := any {
							rawptr(uintptr(target.data) + field.offset),
							field.type.id,
						}
						unmarshal(
							nil,
							field_any,
							as_array,
							allocator,
							temp_allocator,
							loc,
							r,
						) or_return
						matched = true
						break
					}
				}

				if !matched {
					discard(r)
					if r.error != .ok do return r.error
				}
			}

			if cached.has_req {
				for field, idx in cached.fields {
					if !field.required do continue
					was_seen := seen[idx] if len(cached.fields) <= 128 else dyn_seen[idx]
					if !was_seen do return .error_data
				}
			}
		}

	case ^runtime.Type_Info_Union:
		wire_type := peek_tag(r).type
		if wire_type == .nil {
			expect_nil(r)
			mem.zero(target.data, base_type.size)
			break
		}
		matched_variant: ^runtime.Type_Info
		for variant_ti in info.variants {
			v_base := runtime.type_info_base(variant_ti)
			#partial switch v_info in v_base.variant {
			case ^runtime.Type_Info_Boolean:
				if wire_type == ._bool do matched_variant = variant_ti
			case ^runtime.Type_Info_Integer, ^runtime.Type_Info_Enum:
				if wire_type == ._int || wire_type == ._uint do matched_variant = variant_ti
			case ^runtime.Type_Info_Float:
				if wire_type == .float ||
				   wire_type == .double ||
				   wire_type == ._int ||
				   wire_type == ._uint {
					matched_variant = variant_ti
				}
			case ^runtime.Type_Info_String:
				if wire_type == .str do matched_variant = variant_ti
			case ^runtime.Type_Info_Slice, ^runtime.Type_Info_Dynamic_Array:
				if wire_type == .bin || wire_type == .array do matched_variant = variant_ti
			case ^runtime.Type_Info_Array, ^runtime.Type_Info_Enumerated_Array:
				if wire_type == .array do matched_variant = variant_ti
			case ^runtime.Type_Info_Struct, ^runtime.Type_Info_Map:
				if wire_type == ._map || wire_type == .array do matched_variant = variant_ti
			}
			if matched_variant != nil do break
		}
		if matched_variant == nil do return .error_type
		unmarshal(
			nil,
			any{target.data, matched_variant.id},
			as_array,
			allocator,
			temp_allocator,
			loc,
			r,
		) or_return
		reflect.set_union_variant_typeid(target, matched_variant.id)

	case ^runtime.Type_Info_Pointer:
		if peek_tag(r).type == .nil {
			expect_nil(r)
			(^rawptr)(target.data)^ = nil
		} else {
			if info.elem == nil do return .error_unsupported
			elem_bytes, alloc_err := mem.alloc_bytes(
				info.elem.size,
				info.elem.align,
				allocator,
				loc,
			)
			if alloc_err != nil do return .error_memory
			(^rawptr)(target.data)^ = raw_data(elem_bytes)
			unmarshal(
				nil,
				any{raw_data(elem_bytes), info.elem.id},
				as_array,
				allocator,
				temp_allocator,
				loc,
				r,
			) or_return
		}

	case ^runtime.Type_Info_Multi_Pointer:
		if peek_tag(r).type == .nil {
			expect_nil(r)
			(^rawptr)(target.data)^ = nil
		} else {
			if info.elem == nil do return .error_unsupported
			elem_bytes, alloc_err := mem.alloc_bytes(
				info.elem.size,
				info.elem.align,
				allocator,
				loc,
			)
			if alloc_err != nil do return .error_memory
			(^rawptr)(target.data)^ = raw_data(elem_bytes)
			unmarshal(
				nil,
				any{raw_data(elem_bytes), info.elem.id},
				as_array,
				allocator,
				temp_allocator,
				loc,
				r,
			) or_return
		}

	case ^runtime.Type_Info_Rune:
		val := expect_i32(r)
		if r.error != .ok do return r.error
		(^rune)(target.data)^ = rune(val)

	case ^runtime.Type_Info_Complex:
		alen := expect_array(r)
		if r.error != .ok do return r.error
		if alen != 2 do return .error_type
		elem_size := base_type.size / 2
		elem_id := typeid_of(f32) if elem_size == 4 else typeid_of(f64)
		for i in 0 ..< 2 {
			elem_ptr := rawptr(uintptr(target.data) + uintptr(i * elem_size))
			unmarshal(
				nil,
				any{elem_ptr, elem_id},
				as_array,
				allocator,
				temp_allocator,
				loc,
				r,
			) or_return
		}

	case ^runtime.Type_Info_Quaternion:
		alen := expect_array(r)
		if r.error != .ok do return r.error
		if alen != 4 do return .error_type
		elem_size := base_type.size / 4
		elem_id := typeid_of(f32) if elem_size == 4 else typeid_of(f64)
		for i in 0 ..< 4 {
			elem_ptr := rawptr(uintptr(target.data) + uintptr(i * elem_size))
			unmarshal(
				nil,
				any{elem_ptr, elem_id},
				as_array,
				allocator,
				temp_allocator,
				loc,
				r,
			) or_return
		}

	case ^runtime.Type_Info_Matrix:
		alen := expect_array(r)
		if r.error != .ok do return r.error
		if int(alen) != info.row_count * info.column_count do return .error_type
		for col in 0 ..< info.column_count {
			for row in 0 ..< info.row_count {
				idx := col * info.elem_stride + row
				elem_ptr := rawptr(uintptr(target.data) + uintptr(idx * info.elem_size))
				unmarshal(
					nil,
					any{elem_ptr, info.elem.id},
					as_array,
					allocator,
					temp_allocator,
					loc,
					r,
				) or_return
			}
		}

	case ^runtime.Type_Info_Simd_Vector:
		alen := expect_array(r)
		if r.error != .ok do return r.error
		if int(alen) != info.count do return .error_type
		for i in 0 ..< info.count {
			elem_ptr := rawptr(uintptr(target.data) + uintptr(i * info.elem_size))
			unmarshal(
				nil,
				any{elem_ptr, info.elem.id},
				as_array,
				allocator,
				temp_allocator,
				loc,
				r,
			) or_return
		}

	case ^runtime.Type_Info_Bit_Field:
		unmarshal(
			nil,
			any{target.data, info.backing_type.id},
			as_array,
			allocator,
			temp_allocator,
			loc,
			r,
		) or_return

	case ^runtime.Type_Info_Any, ^runtime.Type_Info_Type_Id:
		if peek_tag(r).type == .nil {
			expect_nil(r)
		} else {
			discard(r)
		}

	case ^runtime.Type_Info_Named,
	     ^runtime.Type_Info_Procedure,
	     ^runtime.Type_Info_Parameters,
	     ^runtime.Type_Info_Soa_Pointer:
		return .error_unsupported
	}

	if r.error != .ok {
		return r.error
	}
	return .ok
}
