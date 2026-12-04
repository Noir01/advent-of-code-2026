const std = @import("std");

const Grid = struct {
    data: []const u8,
    width: usize,
    height: usize,
    stride: usize,

    pub fn init(input: []const u8) Grid {
        const width = std.mem.indexOfScalar(u8, input, '\n') orelse input.len;
        const stride = width + 1;

        return .{
            .data = input,
            .width = width,
            .height = (input.len + 1) / stride,
            .stride = stride,
        };
    }

    pub fn at(self: Grid, x: usize, y: usize) u8 {
        return self.data[y * self.stride + x];
    }
};

const Point = struct { x: usize, y: usize };

pub fn solve(allocator: std.mem.Allocator, input: []const u8, writer: *std.Io.Writer) !void {
    const grid = Grid.init(input);
    var points: std.ArrayList(Point) = .empty;
    defer points.deinit(allocator);

    for (0..grid.height) |y| {
        for (0..grid.width) |x| {
            if (grid.at(x, y) == '#') {
                try points.append(allocator, .{ .x = x, .y = y });
            }
        }
    }

    var squares: usize = 0;
    // Count each square from its side that goes down and either stays vertical or goes right.
    for (points.items, 0..) |first, i| {
        for (points.items[i + 1 ..]) |second| {
            const dy = second.y - first.y;
            // Rotation moves left by dy, and subsequent points are at least as far down.
            if (dy > first.x) break;
            if (dy == 0 or second.x < first.x) continue;

            const dx = second.x - first.x;
            if (dx >= grid.height - second.y) continue;

            // Rotate (dx, dy) to (-dy, dx) to find the other corners.
            if (grid.at(first.x - dy, first.y + dx) == '#' and
                grid.at(second.x - dy, second.y + dx) == '#')
            {
                squares += 1;
            }
        }
    }

    try writer.print("{d}\n", .{squares});
}
