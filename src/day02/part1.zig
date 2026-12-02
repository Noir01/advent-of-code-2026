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
    var curr = Color.r;
    var res: usize = 0;

    for (input) |waypoint| {
        const next = try parse(waypoint);
        res += steps(curr, next);
        curr = next;
    }

    try writer.print("{d}\n", .{res});
}
