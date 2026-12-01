const std = @import("std");

pub fn build(b: *std.Build) void {
    const root = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = b.standardTargetOptions(.{}),
        .optimize = b.standardOptimizeOption(.{}),
    });

    const exe = b.addExecutable(.{ .name = "aoc", .root_module = root });
    b.installArtifact(exe);

    const run = b.addRunArtifact(exe);
    run.setCwd(b.path("."));
    run.addPassthruArgs();
    b.step("run", "Run Advent of Code solutions").dependOn(&run.step);

    const tests = b.addRunArtifact(b.addTest(.{ .root_module = root }));
    b.step("test", "Run solution tests").dependOn(&tests.step);
}
