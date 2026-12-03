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

    pub fn inBounds(self: Grid, x: usize, y: usize) bool {
        return x < self.width and y < self.height;
    }
};

pub fn solve(_: std.mem.Allocator, input: []const u8, writer: *std.Io.Writer) !void {
    const grid = Grid.init(input);

    var squares: usize = 0;

    for (0..grid.height) |y1| {
        for (0..grid.width) |x1| {
            const top_left = grid.at(x1, y1);

            if (top_left == '#') {
                // check if matching # exists on right
                for (x1 + 1..grid.width) |x2| {
                    const top_right = grid.at(x2, y1);

                    if (top_right == '#') {
                        // check if matching #s exist on same x levels
                        const length = x2 - x1;
                        const y2 = y1 + length;

                        if (grid.inBounds(x1, y2)) {
                            const bot_left = grid.at(x1, y2);
                            const bot_right = grid.at(x2, y2);

                            if (bot_left == '#' and bot_right == '#') {
                                squares += 1;
                            }
                        }
                    }
                }
            }
        }
    }

    try writer.print("{d}\n", .{squares});
}
