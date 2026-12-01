const std = @import("std");

const Entry = struct {
    id: u32,
    count: usize,
};

fn compare(_: void, a: Entry, b: Entry) bool {
    return a.count < b.count;
}

pub fn solve(allocator: std.mem.Allocator, input: []const u8, writer: *std.Io.Writer) !void {
    var counts = std.AutoHashMap(u32, usize).init(allocator);
    defer counts.deinit();

    var lines = std.mem.tokenizeAny(u8, input, "\n");

    while (lines.next()) |line| {
        const id = try std.fmt.parseInt(u32, line, 10);

        const prev = counts.get(id) orelse 0;
        try counts.put(id, prev + 1);
    }

    const entries = try allocator.alloc(Entry, counts.count());
    defer allocator.free(entries);

    var iterator = counts.iterator();
    var i: usize = 0;

    while (iterator.next()) |entry| {
        entries[i] = .{
            .id = entry.key_ptr.*,
            .count = entry.value_ptr.*,
        };
        i += 1;
    }

    std.mem.sort(Entry, entries, {}, compare);

    var product: u128 = 1;

    for (entries[0..3]) |entry| {
        product *= entry.id;
    }

    try writer.print("{d}\n", .{product});
}
