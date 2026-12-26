const std = @import("std");

const Point = struct {
    x: isize,
    y: isize,
};

const Instruction = struct {
    target: []const u8,
    location: Location,
};

const Location = union(enum) {
    absolute: Point,
    relative: struct {
        offset: Point,
        from: []const u8,
    },
    between: struct {
        first: []const u8,
        second: []const u8,
    },
};

fn parsePoint(str: []const u8) Point {
    var coords = std.mem.splitScalar(u8, str, ',');

    return .{
        .x = std.fmt.parseInt(i64, coords.next().?, 10) catch unreachable,
        .y = std.fmt.parseInt(i64, coords.next().?, 10) catch unreachable,
    };
}

fn resolveLocation(target: []const u8, instructions: *std.StringHashMapUnmanaged(Location)) Point {
    const loc = instructions.getPtr(target).?;

    const res: Point = switch (loc.*) {
        .absolute => |point| {
            return point;
        },
        .relative => |rel| blk: {
            const from = resolveLocation(rel.from, instructions);
            break :blk .{
                .x = from.x + rel.offset.x,
                .y = from.y + rel.offset.y,
            };
        },
        .between => |btw| blk: {
            const first = resolveLocation(btw.first, instructions);
            const second = resolveLocation(btw.second, instructions);

            break :blk .{
                .x = @divExact(first.x + second.x, 2),
                .y = @divExact(first.y + second.y, 2),
            };
        },
    };

    loc.* = .{ .absolute = res };
    return res;
}

pub fn solve(allocator: std.mem.Allocator, input: []const u8, writer: *std.Io.Writer) !void {
    var lines = std.mem.tokenizeAny(u8, input, "\t\r\n");

    var instructions: std.StringHashMapUnmanaged(Location) = .empty;
    defer instructions.deinit(allocator);

    while (lines.next()) |line| {
        var tokens = std.mem.tokenizeAny(u8, line, " ");

        const target = tokens.next().?;

        _ = tokens.next(); // is

        const kind = tokens.next().?;

        const location: @FieldType(Instruction, "location") = blk: {
            if (std.mem.eql(u8, kind, "at")) {
                break :blk .{
                    .absolute = parsePoint(tokens.next().?),
                };
            }

            if (std.mem.eql(u8, kind, "between")) {
                const first = tokens.next().?;
                _ = tokens.next(); // and
                const second = tokens.next().?;
                break :blk .{
                    .between = .{
                        .first = first,
                        .second = second,
                    },
                };
            }

            const offset = parsePoint(kind);
            _ = tokens.next(); // "from"

            break :blk .{
                .relative = .{
                    .offset = offset,
                    .from = tokens.next().?,
                },
            };
        };

        try instructions.put(allocator, target, location);
    }

    const result = resolveLocation("SHOVEL", &instructions);

    try writer.print("{d},{d}\n", .{ result.x, result.y });
}
