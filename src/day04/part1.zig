const std = @import("std");

fn isValid(barcode: []const u8, period: usize) bool {
    for (0..period) |offset| {
        var known: u8 = '?';
        var i = offset;

        while (i < barcode.len) : (i += period) {
            const c = barcode[i];

            if (c == '?') continue;
            if (known != '?' and known != c) return false;

            known = c;
        }
    }

    return true;
}

pub fn solve(_: std.mem.Allocator, input: []const u8, writer: *std.Io.Writer) !void {
    var lines = std.mem.tokenizeScalar(u8, input, '\n');

    var result: usize = 0;

    while (lines.next()) |line| {
        const barcode = std.mem.trim(u8, line, "?");
        const length = barcode.len;

        if (length <= 1) {
            result += 1;
            continue;
        }

        // try bigger and bigger splits
        for (1..length + 1) |x| {
            if (isValid(barcode, x)) {
                result += x;
                break;
            }
        }
    }

    try writer.print("{d}\n", .{result});
}
