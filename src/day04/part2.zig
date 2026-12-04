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

pub fn solve(allocator: std.mem.Allocator, input: []const u8, writer: *std.Io.Writer) !void {
    const trimmed = std.mem.trim(u8, input, "?");
    const owned = try allocator.dupe(u8, trimmed);
    defer allocator.free(owned);

    var barcode = owned;
    var length: usize = 0;

    for (barcode) |c| {
        if (c != '\n') {
            barcode[length] = c;
            length += 1;
        }
    }

    barcode = barcode[0..length];

    // try bigger and bigger splits
    for (1..length + 1) |x| {
        if (isValid(barcode, x)) {
            try writer.print("{d}\n", .{x});
            return;
        }
    }
}
