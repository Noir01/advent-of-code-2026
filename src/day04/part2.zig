const std = @import("std");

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
        const copy = try allocator.dupe(u8, barcode);
        defer allocator.free(copy);

        var valid_split = true;
        for (0..length - x) |i| {
            if (copy[i] != copy[i + x]) {
                if (copy[i] == '?') {
                    copy[i] = copy[i + x];
                } else if (copy[i + x] == '?') {
                    copy[i + x] = copy[i];
                } else {
                    valid_split = false;
                    break;
                }
            }
        }

        if (valid_split) {
            try writer.print("{d}\n", .{x});
            return;
        }
    }
}
