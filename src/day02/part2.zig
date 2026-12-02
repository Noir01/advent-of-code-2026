const std = @import("std");

const Color = enum {
    r,
    o,
    y,
    g,
    b,
    v,
};

fn parse(c: u8) !Color {
    return std.meta.stringToEnum(Color, &.{c}) orelse error.InvalidColor;
}

fn steps(from: Color, to: Color) u3 {
    if (from == to) {
        return 6;
    }

    const a: i4 = @backingInt(from);
    const b: i4 = @backingInt(to);

    return @intCast(@mod(b - a, 6));
}

pub fn solve(_: std.mem.Allocator, input: []const u8, writer: *std.Io.Writer) !void {
    var min_non_red: usize = 6;
    for (input) |waypoint| {
        const color = try parse(waypoint);
        const index: u3 = @backingInt(color);

        if (index != 0) {
            min_non_red = @min(min_non_red, index);
        }
    }

    const res = 6 * input.len - (6 - min_non_red);

    try writer.print("{d}\n", .{res});
}
