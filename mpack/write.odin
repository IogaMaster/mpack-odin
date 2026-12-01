package mpack

// More ergonomic functions, using overloading

write :: proc {
	write_i8,
	write_i16,
	write_i32,
	write_i64,
	write_u8,
	write_u16,
	write_u32,
	write_u64,
	write_odin_int,
	write_odin_uint,
	write_bool,
	write_float,
	write_double,
	write_cstr_or_nil,
	write_odin_str,
	write_odin_bytes,
}

write_odin_int :: proc(writer: ^Writer, v: int) {
	write_i64(writer, i64(v))
}

write_odin_uint :: proc(writer: ^Writer, v: uint) {
	write_u64(writer, u64(v))
}

write_odin_str :: proc(writer: ^Writer, s: string) {
	write_str(writer, cstring(raw_data(s)), u32(len(s)))
}

write_odin_bytes :: proc(writer: ^Writer, b: []u8) {
	write_bin(writer, cstring(raw_data(b)), u32(len(b)))
}
