const std = @import("std");

fn getChar(seed: []const u8, position: usize) u8 {
    var pos = position;

    while (pos > seed.len) {
        const n = pos - seed.len;

        const j: usize = @intFromFloat(@ceil(
            (@sqrt(1.0 + 8.0 * @as(f64, @floatFromInt(n))) - 1.0) / 2.0,
        ));

        const prev_len = seed.len + (j * (j - 1)) / 2;

        const k = pos - prev_len;

        pos = 2 * j - k;
    }

    return seed[pos - 1];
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
    const pass_start = try std.fmt.parseInt(usize, tokens.next().?, 10) + 100000000000000;

    // Password length
    line = lines.next().?;
    tokens = std.mem.tokenizeSequence(u8, line, ": ");
    _ = tokens.next(); // Password start:
    const pass_len = try std.fmt.parseInt(usize, tokens.next().?, 10);

    for (pass_start..pass_start + pass_len) |pos| {
        try writer.writeByte(getChar(seed, pos));
    }
}
