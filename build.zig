const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const mod = b.createModule(.{
        .target = target,
        .optimize = optimize,
        .link_libc = true,
    });

    mod.addCSourceFiles(.{
        .files = &.{
            "mpack_src/src/mpack/mpack-common.c",
            "mpack_src/src/mpack/mpack-expect.c",
            "mpack_src/src/mpack/mpack-node.c",
            "mpack_src/src/mpack/mpack-platform.c",
            "mpack_src/src/mpack/mpack-reader.c",
            "mpack_src/src/mpack/mpack-writer.c",
        },
        .flags = &.{"-std=c99"},
    });

    mod.addIncludePath(b.path("mpack_src/src/mpack"));

    const lib = b.addLibrary(.{
        .name = "mpack",
        .linkage = .dynamic,
        .root_module = mod,
    });

    b.installArtifact(lib);
}
