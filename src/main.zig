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
    .{ .day = 5, .number = 1, .solve = @import("day05/part1.zig").solve },
    .{ .day = 5, .number = 2, .solve = @import("day05/part2.zig").solve },
    .{ .day = 6, .number = 1, .solve = @import("day06/part1.zig").solve },
    .{ .day = 6, .number = 2, .solve = @import("day06/part2.zig").solve },
    .{ .day = 7, .number = 1, .solve = @import("day07/part1.zig").solve },
    .{ .day = 7, .number = 2, .solve = @import("day07/part2.zig").solve },
    .{ .day = 8, .number = 1, .solve = @import("day08/part1.zig").solve },
    .{ .day = 8, .number = 2, .solve = @import("day08/part2.zig").solve },
};

const ordered_parts = blk: {
    var ordered = parts;
    std.mem.sort(Part, &ordered, {}, struct {
        fn lessThan(_: void, a: Part, b: Part) bool {
            if (a.day == b.day) return a.number < b.number;
            return a.day < b.day;
        }
    }.lessThan);
    break :blk ordered;
};

const Selection = struct {
    day: u8,
    part: u8,
    input_path: ?[]const u8,
};

const usage =
    \\zig build run -- all                    Run all available solutions
    \\zig build run -- <day> <part> [input]   Run a single part
    \\
    \\With no arguments, zig build run also runs all available solutions.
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

    const run_all = args.len == 0 or (args.len == 1 and std.mem.eql(u8, args[0], "all"));
    const selection = if (run_all) null else parseSelection(args) orelse {
        try stderr.writeAll(usage);
        return 2;
    };
    const input_path = if (selection) |selected| selected.input_path else null;

    const no_color: []const u8 = init.environ_map.get("NO_COLOR") orelse "";
    const force_color: []const u8 = init.environ_map.get("CLICOLOR_FORCE") orelse "";
    const mode: Io.Terminal.Mode = if (run_all)
        try .detect(init.io, .stdout(), no_color.len != 0, force_color.len != 0)
    else
        .no_color;
    var results: AllResults = .{ .terminal = .{ .writer = stdout, .mode = mode } };

    for (ordered_parts) |part| {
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
        try results.add(part, answer.written());
    }

    if (selection) |selected| {
        try stderr.print("No solution registered for day {d:0>2} part {d}.\n", .{ selected.day, selected.part });
        return 1;
    }
    try results.finish();
    return 0;
}

const AllResults = struct {
    terminal: Io.Terminal,
    last_part: ?Part = null,

    const divider = "─────────────────────────────────";

    fn add(results: *AllResults, part: Part, answer: []const u8) !void {
        var day_label: ?u8 = null;
        if (results.last_part == null or results.last_part.?.day != part.day) {
            if (results.last_part) |last| {
                if (last.number == 1) try results.writeRow(null, 2, null);
            } else {
                try results.writeLine("✨ Advent of Code 2026 ✨", .cyan, true);
                try results.terminal.writer.writeByte('\n');
                try results.writeLine(divider, .bright_black, false);
            }

            if (part.number == 1) {
                day_label = part.day;
            } else {
                try results.writeRow(part.day, 1, null);
            }
        }
        try results.writeRow(day_label, part.number, answer);
        results.last_part = part;
    }

    fn finish(results: AllResults) !void {
        const last = results.last_part orelse {
            try results.terminal.writer.writeAll("No solutions ran. Save your input in inputs/dayNN.txt and implement a part.\n");
            return;
        };
        if (last.number == 1) try results.writeRow(null, 2, null);
        try results.writeLine(divider, .bright_black, false);
        try results.writeLine("✓ Complete!", .green, true);
        try results.terminal.writer.writeByte('\n');
    }

    fn writeRow(results: AllResults, day: ?u8, part: u8, answer: ?[]const u8) !void {
        const terminal = results.terminal;
        if (day) |number| {
            try terminal.setColor(.bold);
            try terminal.setColor(.yellow);
            try terminal.writer.print("Day {d:0>2}", .{number});
            try terminal.setColor(.reset);
        } else {
            try terminal.writer.writeAll("      ");
        }
        try terminal.writer.print("  │  P{d}: ", .{part});
        try terminal.setColor(if (answer == null) .red else .green);
        try terminal.writer.writeAll(std.mem.trimEnd(u8, answer orelse "-", "\r\n"));
        try terminal.setColor(.reset);
        try terminal.writer.writeByte('\n');
    }

    fn writeLine(results: AllResults, text: []const u8, color: Io.Terminal.Color, bold: bool) !void {
        const terminal = results.terminal;
        if (bold) try terminal.setColor(.bold);
        try terminal.setColor(color);
        try terminal.writer.writeAll(text);
        try terminal.setColor(.reset);
        try terminal.writer.writeByte('\n');
    }
};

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
