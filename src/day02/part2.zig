const std = @import("std");

const Color = enum {
    r,
    o,
    y,
    g,
    b,
    v,
};

fn steps(from: Color, to: Color) u3 {
    if (from == to) {
        return 6;
    }

    const a: i4 = @backingInt(from);
    const b: i4 = @backingInt(to);

    return @intCast(@mod(b - a, 6));
}

pub fn solve(_: std.mem.Allocator, input: []const u8, writer: *std.Io.Writer) !void {
    var counts: [6]usize = @splat(0);
    for (input) |waypoint| {
        counts[@backingInt(std.meta.stringToEnum(Color, &.{waypoint}).?)] += 1;
    }

    var res: usize = 0;
    var curr = Color.r;

    // red
    res += counts[0] * 6;

    var i: u3 = 5;
    while (i > 0) {
        if (counts[i] != 0) {
            res += steps(curr, @fromBackingInt(i));
            curr = @fromBackingInt(i);
            counts[i] -= 1;
        }
        res += counts[i] * 6;

        i -= 1;
    }

    try writer.print("{d}\n", .{res});
}
