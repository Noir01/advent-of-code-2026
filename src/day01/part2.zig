const std = @import("std");

const Entry = struct {
    id: u10,
    count: usize,
};

pub fn solve(allocator: std.mem.Allocator, input: []const u8, writer: *std.Io.Writer) !void {
    var counts = std.AutoHashMap(u10, usize).init(allocator);
    defer counts.deinit();

    var lines = std.mem.tokenizeAny(u8, input, "\n");

    while (lines.next()) |line| {
        const id = try std.fmt.parseInt(u10, line, 10);

        const prev = counts.get(id) orelse 0;
        try counts.put(id, prev + 1);
    }

    var first: Entry = .{ .id = 0, .count = std.math.minInt(usize) };
    var second: Entry = .{ .id = 0, .count = std.math.minInt(usize) };
    var third: Entry = .{ .id = 0, .count = std.math.minInt(usize) };

    var iterator = counts.iterator();
    while (iterator.next()) |entry| {
        if (entry.value_ptr.* < first.count) {
            third = second;
            second = first;
            first = .{
                .id = entry.key_ptr.*,
                .count = entry.value_ptr.*,
            };
        } else if (entry.value_ptr.* < second.count) {
            third = second;
            second = .{
                .id = entry.key_ptr.*,
                .count = entry.value_ptr.*,
            };
        } else if (entry.value_ptr.* < third.count) {
            third = .{
                .id = entry.key_ptr.*,
                .count = entry.value_ptr.*,
            };
        }
    }

    const product: u30 = @as(u30, first.id) * second.id * third.id;

    try writer.print("{d}\n", .{product});
}
