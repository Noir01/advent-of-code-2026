const std = @import("std");

fn step(buf: []u8, len: usize, i: usize) usize {
    const src = buf[i - 1 ..][0..i];

    for (src, 0..) |c, x| {
        buf[len + src.len - 1 - x] = c;
    }

    return len + src.len;
}

pub fn solve(_: std.mem.Allocator, input: []const u8, writer: *std.Io.Writer) !void {
    var lines = std.mem.tokenizeAny(u8, input, "\t\r\n");

    // Seed
    var line = lines.next().?;
    var tokens = std.mem.tokenizeSequence(u8, line, ": ");
    _ = tokens.next(); // Seed:
    const seed = tokens.next().?;

    // Password start
    line = lines.next().?;
    tokens = std.mem.tokenizeSequence(u8, line, ": ");
    _ = tokens.next(); // Password start:
    const pass_start = try std.fmt.parseInt(usize, tokens.next().?, 10);

    // Password length
    line = lines.next().?;
    tokens = std.mem.tokenizeSequence(u8, line, ": ");
    _ = tokens.next(); // Password start:
    const pass_len = try std.fmt.parseInt(usize, tokens.next().?, 10);

    var buf: [4096]u8 = undefined;
    @memcpy(buf[0..seed.len], seed);

    var len = seed.len;
    var i: usize = 1;

    while (len < pass_start + pass_len) : (i += 1) {
        len = step(&buf, len, i);
    }

    try writer.print("{s}", .{buf[pass_start - 1 ..][0..pass_len]});
}
