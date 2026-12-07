const std = @import("std");

const Button = union(enum) {
    append: usize,
    multiply: usize,
    divide: usize,
    replace: struct {
        from: u8,
        to: u8,
    },
    octal: void,
    bksp: void,
};

fn press(button: Button, x: usize, buf: []u8) !usize {
    return switch (button) {
        .append => |y| x * 10 + y,
        .multiply => |y| x * y,
        .divide => |y| x / y,
        .bksp => x / 10,

        .replace => |r| blk: {
            const str = try std.fmt.bufPrint(buf, "{d}", .{x});

            for (str) |*c| {
                if (c.* == r.from) c.* = r.to;
            }

            break :blk try std.fmt.parseInt(usize, str, 10);
        },

        .octal => blk: {
            const str = try std.fmt.bufPrint(buf, "{o}", .{x});
            break :blk try std.fmt.parseInt(usize, str, 10);
        },
    };
}

fn dfs(x: usize, depth: usize, set: *std.AutoHashMap(usize, void), buttons: []const Button, buf: []u8) !void {
    if (depth == 0) {
        try set.put(x, {});
        return;
    }

    for (buttons) |button| {
        const y = try press(button, x, buf);
        try dfs(y, depth - 1, set, buttons, buf);
    }
}

pub fn solve(allocator: std.mem.Allocator, input: []const u8, writer: *std.Io.Writer) !void {
    var str_buttons = std.mem.tokenizeAny(u8, input, " \t\r\n");
    var buttons: [9]Button = undefined;
    var len: u8 = 0;

    while (str_buttons.next()) |str_button| {
        if (str_button[1] == 'o') {
            buttons[len] = .octal;
        } else if (str_button[1] == 'b') {
            buttons[len] = .bksp;
        } else if (str_button[2] == '-') {
            const from = str_button[1];
            const to = str_button[4];
            buttons[len] = .{
                .replace = .{
                    .to = to,
                    .from = from,
                },
            };
        } else if (str_button[1] == '*') {
            buttons[len] = .{
                .multiply = try std.fmt.parseInt(usize, str_button[2 .. str_button.len - 1], 10),
            };
        } else if (str_button[1] == '/') {
            buttons[len] = .{
                .divide = try std.fmt.parseInt(usize, str_button[2 .. str_button.len - 1], 10),
            };
        } else {
            buttons[len] = .{
                .append = try std.fmt.parseInt(usize, str_button[1 .. str_button.len - 1], 10),
            };
        }

        len += 1;
    }

    var set = std.AutoHashMap(usize, void).init(allocator);
    defer set.deinit();

    var buf: [64]u8 = undefined;

    try dfs(0, 3, &set, &buttons, &buf);

    var it = set.keyIterator();

    var result: usize = 0;

    while (it.next()) |key| {
        result += key.*;
    }

    try writer.print("{d}\n", .{result});
}
