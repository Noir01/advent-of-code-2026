const std = @import("std");
const Io = std.Io;

const Part = struct {
    day: u8,
    number: u8,
    solve: *const fn (std.mem.Allocator, []const u8, *Io.Writer) anyerror!void,
};

const parts = [_]Part{
    .{ .day = 1, .number = 1, .solve = @import("day01/part1.zig").solve },
    .{ .day = 1, .number = 2, .solve = @import("day01/part2.zig").solve },
    .{ .day = 2, .number = 1, .solve = @import("day02/part1.zig").solve },
    .{ .day = 2, .number = 2, .solve = @import("day02/part2.zig").solve },
    .{ .day = 3, .number = 1, .solve = @import("day03/part1.zig").solve },
    .{ .day = 3, .number = 2, .solve = @import("day03/part2.zig").solve },
    .{ .day = 4, .number = 1, .solve = @import("day04/part1.zig").solve },
    .{ .day = 4, .number = 2, .solve = @import("day04/part2.zig").solve },
};

const Selection = struct {
    day: u8,
    part: u8,
    input_path: ?[]const u8,
};

const usage =
    \\zig build run                           Run all available solutions
    \\zig build run -- <day> <part> [input]   Run a single part
    \\
    \\Use 1 1 or day01 part1 to select Day 1 Part 1.
    \\
;

pub fn main(init: std.process.Init) !u8 {
    const args = try init.minimal.args.toSlice(init.arena.allocator());
    var stdout = Io.File.stdout().writerStreaming(init.io, &.{});
    var stderr = Io.File.stderr().writerStreaming(init.io, &.{});
    return run(init, args[1..], &stdout.interface, &stderr.interface);
}

fn run(init: std.process.Init, args: []const [:0]const u8, stdout: *Io.Writer, stderr: *Io.Writer) !u8 {
    if (args.len == 1 and std.mem.eql(u8, args[0], "--help")) {
        try stdout.writeAll(usage);
        return 0;
    }

    const selection = if (args.len == 0) null else parseSelection(args) orelse {
        try stderr.writeAll(usage);
        return 2;
    };
    const input_path = if (selection) |selected| selected.input_path else null;

    var ran_any = false;
    for (parts) |part| {
        if (selection) |selected| {
            if (part.day != selected.day or part.number != selected.part) continue;
        }

        var path_buffer: [32]u8 = undefined;
        const path = input_path orelse try std.fmt.bufPrint(&path_buffer, "inputs/day{d:0>2}.txt", .{part.day});
        var arena = std.heap.ArenaAllocator.init(init.gpa);
        defer arena.deinit();
        const allocator = arena.allocator();
        const input = Io.Dir.cwd().readFileAlloc(init.io, path, allocator, .unlimited) catch |err| {
            if (selection == null and err == error.FileNotFound) continue;
            try stderr.print("Could not read {s} ({t}).\n", .{ path, err });
            return 1;
        };

        var answer: Io.Writer.Allocating = .init(allocator);
        part.solve(allocator, input, &answer.writer) catch |err| {
            if (err == error.NotImplemented) {
                if (selection == null) continue;
                try stderr.print("Day {d:0>2} part {d} is still a stub.\n", .{ part.day, part.number });
            } else {
                try stderr.print("Day {d:0>2} part {d} failed ({t}).\n", .{ part.day, part.number, err });
            }
            return 1;
        };

        if (selection != null) {
            try stdout.print("{s}\n", .{answer.written()});
            return 0;
        }
        try stdout.print("Day {d:0>2} part {d}  {s}\n", .{ part.day, part.number, answer.written() });
        ran_any = true;
    }

    if (selection) |selected| {
        try stderr.print("No solution registered for day {d:0>2} part {d}.\n", .{ selected.day, selected.part });
        return 1;
    }
    if (!ran_any) try stdout.writeAll("No solutions ran. Save your input in inputs/dayNN.txt and implement a part.\n");
    return 0;
}

fn parseSelection(args: []const [:0]const u8) ?Selection {
    if (args.len < 2 or args.len > 3) return null;
    const day = parseNumber(args[0], "day") orelse return null;
    const part = parseNumber(args[1], "part") orelse return null;
    if (day == 0 or (part != 1 and part != 2)) return null;
    return .{ .day = day, .part = part, .input_path = if (args.len == 3) args[2] else null };
}

fn parseNumber(arg: []const u8, prefix: []const u8) ?u8 {
    const digits = if (std.ascii.startsWithIgnoreCase(arg, prefix)) arg[prefix.len..] else arg;
    return std.fmt.parseInt(u8, digits, 10) catch null;
}

// Include tests from every registered part.
test {
    _ = parts;
}
