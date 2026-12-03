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

    pub fn inBounds(self: Grid, x: isize, y: isize) bool {
        return x >= 0 and y >= 0 and
            x < signed(self.width) and
            y < signed(self.height);
    }
};

fn signed(n: usize) isize {
    return @intCast(n);
}

pub fn solve(_: std.mem.Allocator, input: []const u8, writer: *std.Io.Writer) !void {
    const grid = Grid.init(input);

    var squares: usize = 0;

    for (0..grid.height) |y1| {
        for (0..grid.width) |x1| {
            if (grid.at(x1, y1) != '#') {
                continue;
            }

            for (0..grid.height) |y2| {
                for (0..grid.width) |x2| {
                    if (grid.at(x2, y2) != '#' or (x1 == x2 and y1 == y2)) {
                        continue;
                    }

                    const v1 = .{ signed(x2) - signed(x1), signed(y2) - signed(y1) };
                    if (!(v1[0] >= 0) or !(v1[1] > 0)) {
                        continue;
                    }

                    // try rotating v1 by 90 degrees
                    const v2 = .{ -v1[1], v1[0] };
                    const x3 = signed(x1) + v2[0];
                    const y3 = signed(y1) + v2[1];

                    if (grid.inBounds(x3, y3) and grid.at(@intCast(x3), @intCast(y3)) == '#') {
                        const x4 = x3 + v1[0];
                        const y4 = y3 + v1[1];

                        if (grid.inBounds(x4, y4) and grid.at(@intCast(x4), @intCast(y4)) == '#') {
                            squares += 1;
                        }
                    }
                }
            }
        }
    }

    try writer.print("{d}\n", .{squares});
}
