const std = @import("std");

const Point = struct {
    x: i32,
    y: i32,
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
        .x = std.fmt.parseInt(i32, coords.next().?, 10) catch unreachable,
        .y = std.fmt.parseInt(i32, coords.next().?, 10) catch unreachable,
    };
}

fn gcd(a: i32, b: i32) i32 {
    var x = @abs(a);
    var y = @abs(b);

    while (y != 0) {
        const rem = x % y;
        x = y;
        y = rem;
    }

    return @intCast(x);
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

const Term = struct {
    column: usize,
    coefficient: i32,
};

const Row = struct {
    terms: []Term,
    len: usize = 0,

    x: i32 = 0,
    y: i32 = 0,

    fn append(self: *Row, column: usize, coefficient: i32) void {
        if (coefficient == 0) return;

        self.terms[self.len] = .{
            .column = column,
            .coefficient = coefficient,
        };

        self.len += 1;
    }

    // Insert in ascending column order
    fn addTerm(
        self: *Row,
        name: []const u8,
        coefficient: i32,
        indices: *const IndexMap,
        resolved: *const PointMap,
    ) void {
        if (resolved.get(name)) |point| {
            self.x -= coefficient * @as(i32, @intCast(point.x));
            self.y -= coefficient * @as(i32, @intCast(point.y));
            return;
        }

        const column = indices.get(name).?;

        var i: usize = 0;

        while (i < self.len and self.terms[i].column < column) {
            i += 1;
        }

        // Combine repeated occurrences of the same variable
        if (i < self.len and self.terms[i].column == column) {
            self.terms[i].coefficient += coefficient;

            if (self.terms[i].coefficient == 0) {
                std.mem.copyForwards(
                    Term,
                    self.terms[i .. self.len - 1],
                    self.terms[i + 1 .. self.len],
                );

                self.len -= 1;
            }

            return;
        }

        // Make room for the new term
        std.mem.copyBackwards(
            Term,
            self.terms[i + 1 .. self.len + 1],
            self.terms[i..self.len],
        );

        self.terms[i] = .{
            .column = column,
            .coefficient = coefficient,
        };

        self.len += 1;
    }

    fn normalize(self: *Row) void {
        var divisor: i32 = 0;

        for (self.terms[0..self.len]) |term| {
            divisor = gcd(divisor, term.coefficient);
            if (divisor == 1) return;
        }

        divisor = gcd(divisor, self.x);
        if (divisor == 1) return;

        divisor = gcd(divisor, self.y);
        if (divisor <= 1) return;

        for (self.terms[0..self.len]) |*term| {
            term.coefficient = @divExact(term.coefficient, divisor);
        }

        self.x = @divExact(self.x, divisor);
        self.y = @divExact(self.y, divisor);
    }

    // Compute result = a * self - b * pivot.
    fn eliminate(self: *const Row, pivot: *const Row, buffer: []Term) Row {
        const divisor = gcd(
            self.terms[0].coefficient,
            pivot.terms[0].coefficient,
        );

        const a = @divExact(pivot.terms[0].coefficient, divisor);
        const b = @divExact(self.terms[0].coefficient, divisor);

        var result = Row{
            .terms = buffer,
            .x = a * self.x - b * pivot.x,
            .y = a * self.y - b * pivot.y,
        };

        // The first terms necessarily cancel, so skip both
        var i: usize = 1;
        var j: usize = 1;

        while (i < self.len and j < pivot.len) {
            const left = self.terms[i];
            const right = pivot.terms[j];

            if (left.column < right.column) {
                result.append(
                    left.column,
                    a * left.coefficient,
                );

                i += 1;
            } else if (left.column > right.column) {
                result.append(
                    right.column,
                    -b * right.coefficient,
                );

                j += 1;
            } else {
                result.append(
                    left.column,
                    a * left.coefficient - b * right.coefficient,
                );

                i += 1;
                j += 1;
            }
        }

        // Append remaining terms from the current row
        for (self.terms[i..self.len]) |term| {
            result.append(
                term.column,
                a * term.coefficient,
            );
        }

        // Append remaining terms from the pivot row
        for (pivot.terms[j..pivot.len]) |term| {
            result.append(
                term.column,
                -b * term.coefficient,
            );
        }

        result.normalize();

        return result;
    }
};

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

    var indices: IndexMap = .empty;
    defer indices.deinit(allocator);

    for (instructions.items) |inst| {
        try registerUnknown(allocator, &indices, &resolved, inst.target);

        switch (inst.location) {
            .relative => |rel| {
                try registerUnknown(allocator, &indices, &resolved, rel.from);
            },
            .between => |btw| {
                try registerUnknown(allocator, &indices, &resolved, btw.first);
                try registerUnknown(allocator, &indices, &resolved, btw.second);
            },
        }
    }

    const x_index: usize = indices.count();
    try indices.put(allocator, "X", x_index);

    const n: usize = indices.count();

    const pivots = try allocator.alloc(?Row, n);
    @memset(pivots, null);

    defer {
        for (pivots) |maybe_pivot| {
            if (maybe_pivot) |pivot| {
                allocator.free(pivot.terms);
            }
        }

        allocator.free(pivots);
    }

    const storage = try allocator.alloc(Term, 2 * n);
    defer allocator.free(storage);

    for (instructions.items) |inst| {
        var row = Row{
            .terms = storage[0..n],
        };

        var scratch = storage[n..];

        switch (inst.location) {
            .relative => |rel| {
                row.x = @intCast(rel.offset.x);
                row.y = @intCast(rel.offset.y);

                row.addTerm(inst.target, 1, &indices, &resolved);
                row.addTerm(rel.from, -1, &indices, &resolved);
            },
            .between => |btw| {
                row.addTerm(inst.target, 2, &indices, &resolved);
                row.addTerm(btw.first, -1, &indices, &resolved);
                row.addTerm(btw.second, -1, &indices, &resolved);
            },
        }

        while (row.len != 0) {
            const first = row.terms[0];
            const col = first.column;

            // All other variables have been eliminated
            if (col == x_index) {
                try writer.print("{d},{d}\n", .{ @as(i32, @divExact(row.x, first.coefficient)), @as(i32, @divExact(row.y, first.coefficient)) });
            }

            const pivot = pivots[col] orelse {
                row.normalize();

                // Persist only the nonzero terms
                pivots[col] = .{
                    .terms = try allocator.dupe(Term, row.terms[0..row.len]),
                    .len = row.len,
                    .x = row.x,
                    .y = row.y,
                };

                break;
            };

            // Merge into scratch, then exchange buffers
            const reduced = row.eliminate(&pivot, scratch);

            scratch = row.terms;
            row = reduced;
        }
    }
}
