const std = @import("std");

pub fn solve(_: std.mem.Allocator, input: []const u8, writer: *std.Io.Writer) !void {
    var lines = std.mem.tokenizeScalar(u8, input, '\n');

    var result: usize = 0;

    var buffer: [16]u8 = undefined;

    while (lines.next()) |line| {
        const barcode = std.mem.trim(u8, line, "?");
        const length = barcode.len;

        if (length <= 1) {
            result += 1;
            continue;
        }

        // try bigger and bigger splits
        for (1..length + 1) |x| {
            @memcpy(buffer[0..barcode.len], barcode);
            const copy = buffer[0..barcode.len];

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
                result += x;
                break;
            }
        }
    }

    try writer.print("{d}\n", .{result});
}
