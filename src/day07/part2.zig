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

const Int = i128;

fn gcd(a: Int, b: Int) Int {
    var x = @abs(a);
    var y = @abs(b);

    while (y != 0) {
        const rem = x % y;
        x = y;
        y = rem;
    }

    return @intCast(x);
}

fn normalize(row: []Int) void {
    var divisor: Int = 0;

    for (row) |v| {
        divisor = gcd(divisor, v);
        if (divisor == 1) return;
    }

    if (divisor == 0) return;

    for (row) |*v| {
        v.* = @divExact(v.*, divisor);
    }
}

const IndexMap = std.StringHashMapUnmanaged(usize);
const PointMap = std.StringHashMapUnmanaged(Point);

fn registerUnknown(
    allocator: std.mem.Allocator,
    indices: *IndexMap,
    resolved: *const PointMap,
    name: []const u8,
) !void {
    if (resolved.contains(name)) return;
    if (std.mem.eql(u8, name, "X")) return;
    if (indices.contains(name)) return;

    try indices.put(allocator, name, indices.count());
}

fn addTerm(
    row: []Int,
    name: []const u8,
    coefficient: Int,
    indices: *const IndexMap,
    resolved: *const PointMap,
) void {
    const n = row.len - 2;

    if (resolved.get(name)) |point| {
        row[n] -= coefficient * point.x;
        row[n + 1] -= coefficient * point.y;
    } else {
        row[indices.get(name).?] += coefficient;
    }
}

fn solveRemaining(
    allocator: std.mem.Allocator,
    instructions: []const Instruction,
    resolved: *const PointMap,
) !Point {
    var indices: IndexMap = .empty;
    defer indices.deinit(allocator);

    for (instructions) |inst| {
        try registerUnknown(allocator, &indices, resolved, inst.target);

        switch (inst.location) {
            .relative => |rel| {
                try registerUnknown(allocator, &indices, resolved, rel.from);
            },
            .between => |btw| {
                try registerUnknown(allocator, &indices, resolved, btw.first);
                try registerUnknown(allocator, &indices, resolved, btw.second);
            },
        }
    }

    // X must be the last unknown.
    const x_index: usize = indices.count();
    try indices.put(allocator, "X", x_index);

    const n: usize = indices.count();
    const width = n + 2;

    // One pivot equation per unknown.
    const pivots = try allocator.alloc(?[]Int, n);
    defer allocator.free(pivots);
    @memset(pivots, null);

    // Contiguous storage for all equations.
    const matrix = try allocator.alloc(Int, instructions.len * width);
    defer allocator.free(matrix);
    @memset(matrix, 0);

    for (instructions, 0..) |inst, i| {
        const row = matrix[i * width ..][0..width];

        switch (inst.location) {
            .relative => |rel| {
                row[n] = rel.offset.x;
                row[n + 1] = rel.offset.y;

                addTerm(row, inst.target, 1, &indices, resolved);
                addTerm(row, rel.from, -1, &indices, resolved);
            },
            .between => |btw| {
                addTerm(row, inst.target, 2, &indices, resolved);
                addTerm(row, btw.first, -1, &indices, resolved);
                addTerm(row, btw.second, -1, &indices, resolved);
            },
        }

        // Eliminate previously encountered variables.
        for (0..n) |col| {
            if (row[col] == 0) continue;

            const pivot = pivots[col] orelse {
                normalize(row[col..]);
                pivots[col] = row;
                break;
            };

            const divisor = gcd(row[col], pivot[col]);

            const a = @divExact(pivot[col], divisor);
            const b = @divExact(row[col], divisor);

            for (col..width) |j| {
                row[j] = a * row[j] - b * pivot[j];
            }

            normalize(row[col..]);
        } else {
            if (row[n] != 0 or row[n + 1] != 0) {
                return error.InconsistentEquations;
            }
        }
    }

    const result = pivots[x_index] orelse
        return error.Underdetermined;

    return .{
        .x = @intCast(@divExact(result[n], result[x_index])),
        .y = @intCast(@divExact(result[n + 1], result[x_index])),
    };
}

pub fn solve(allocator: std.mem.Allocator, input: []const u8, writer: *std.Io.Writer) !void {
    var lines = std.mem.tokenizeAny(u8, input, "\t\r\n");

    var instructions: std.ArrayListUnmanaged(Instruction) = .empty;
    defer instructions.deinit(allocator);

    var resolved: PointMap = .empty;
    defer resolved.deinit(allocator);

    while (lines.next()) |line| {
        var tokens = std.mem.tokenizeAny(u8, line, " ");

        const target = tokens.next().?;

        _ = tokens.next(); // is

        const kind = tokens.next().?;

        if (std.mem.eql(u8, kind, "at")) {
            try resolved.put(allocator, target, parsePoint(tokens.next().?));
            continue;
        }

        const location: Location = blk: {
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

        try instructions.append(allocator, .{
            .target = target,
            .location = location,
        });
    }

    const result = while (true) {
        if (resolved.get("X")) |point| break point;

        const before = instructions.items.len;

        var i: usize = 0;
        while (i < instructions.items.len) {
            const instruction = instructions.items[i];
            var solved = false;

            switch (instruction.location) {
                .relative => |rel| {
                    if (resolved.get(rel.from)) |from| {
                        try resolved.put(allocator, instruction.target, .{
                            .x = from.x + rel.offset.x,
                            .y = from.y + rel.offset.y,
                        });
                        solved = true;
                    } else if (resolved.get(instruction.target)) |to| {
                        try resolved.put(allocator, rel.from, .{
                            .x = to.x - rel.offset.x,
                            .y = to.y - rel.offset.y,
                        });
                        solved = true;
                    }
                },
                .between => |btw| {
                    const first = resolved.get(btw.first);
                    const second = resolved.get(btw.second);
                    const mid = resolved.get(instruction.target);

                    if (first != null and second != null) {
                        try resolved.put(allocator, instruction.target, .{
                            .x = @divExact(first.?.x + second.?.x, 2),
                            .y = @divExact(first.?.y + second.?.y, 2),
                        });
                        solved = true;
                    } else if (mid != null and first != null) {
                        try resolved.put(allocator, btw.second, .{
                            .x = 2 * mid.?.x - first.?.x,
                            .y = 2 * mid.?.y - first.?.y,
                        });
                        solved = true;
                    } else if (mid != null and second != null) {
                        try resolved.put(allocator, btw.first, .{
                            .x = 2 * mid.?.x - second.?.x,
                            .y = 2 * mid.?.y - second.?.y,
                        });
                        solved = true;
                    }
                },
            }

            if (solved) {
                _ = instructions.swapRemove(i);
            } else {
                i += 1;
            }
        }

        if (instructions.items.len == before) {
            break try solveRemaining(allocator, instructions.items, &resolved);
        }
    };

    try writer.print("{d},{d}\n", .{ result.x, result.y });
}
