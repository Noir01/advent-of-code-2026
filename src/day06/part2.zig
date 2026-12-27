const std = @import("std");

const Node = struct {
    id: usize,
    neighbors: [4]usize = undefined,
    degree: usize = 0,
};

const Point = struct {
    x: isize,
    y: isize,

    fn sub(a: Point, b: Point) Point {
        return .{ .x = a.x - b.x, .y = a.y - b.y };
    }

    fn add(a: Point, b: Point) Point {
        return .{ .x = a.x + b.x, .y = a.y + b.y };
    }

    fn transform(p: Point, swap: bool, sx: isize, sy: isize) Point {
        return .{
            .x = sx * (if (swap) p.y else p.x),
            .y = sy * (if (swap) p.x else p.y),
        };
    }
};

fn straightAhead(
    nodes: []?Node,
    prev: *Node,
    current: *Node,
) ?*Node {
    candidates: for (current.neighbors[0..current.degree]) |id| {
        if (id == prev.id) continue;

        const candidate = &nodes[id].?;

        for (prev.neighbors[0..prev.degree]) |a| {
            if (a == current.id) continue;

            for (candidate.neighbors[0..candidate.degree]) |b| {
                if (a == b) continue :candidates;
            }
        }

        return candidate;
    }

    return null;
}

const Ray = struct {
    endpoint: usize,
    distance: isize,
};

fn walkToEdge(nodes: []?Node, start: *Node) Ray {
    if (start.degree < 4) {
        return .{ .endpoint = start.id, .distance = 0 };
    }

    var prev = start;
    var current = &nodes[start.neighbors[0]].?;
    var distance: isize = 1;

    while (current.degree == 4) {
        const next = straightAhead(nodes, prev, current).?;

        prev = current;
        current = next;
        distance += 1;
    }

    return .{
        .endpoint = current.id,
        .distance = distance,
    };
}

fn nextBoundary(
    nodes: []?Node,
    prev: *Node,
    current: *Node,
) *Node {
    for (current.neighbors[0..current.degree]) |id| {
        if (id == prev.id) continue;

        const candidate = &nodes[id].?;

        if (candidate.degree < 4) return candidate;
    }

    unreachable;
}

pub fn solve(_: std.mem.Allocator, input: []const u8, writer: *std.Io.Writer) !void {
    var nodes: [2048]?Node = @splat(null);

    var lines = std.mem.tokenizeAny(u8, input, "\t\r\n");
    while (lines.next()) |line| {
        var tokens = std.mem.tokenizeAny(u8, line, ",-");

        const source = try std.fmt.parseInt(usize, tokens.next().?, 10);
        if (nodes[source] == null) {
            nodes[source] = Node{ .id = source };
        }

        while (tokens.next()) |token| {
            const neighbor = try std.fmt.parseInt(usize, token, 10);
            if (nodes[neighbor] == null) {
                nodes[neighbor] = Node{ .id = neighbor };
            }

            const a = &nodes[source].?;
            const x = &nodes[neighbor].?;

            a.neighbors[a.degree] = neighbor;
            a.degree += 1;
            x.neighbors[x.degree] = source;
            x.degree += 1;
        }
    }

    var count: usize = 0;
    for (nodes) |node| {
        if (node != null) {
            count += 1;
        }
    }
    const side: usize = std.math.sqrt(count);

    const rays = [_]Ray{
        walkToEdge(&nodes, &nodes[1].?),
        walkToEdge(&nodes, &nodes[2].?),
        walkToEdge(&nodes, &nodes[3].?),
        walkToEdge(&nodes, &nodes[2026].?),
    };

    var points: [4]Point = undefined;

    const max: isize = @intCast(side - 1);

    const corner = blk: {
        var current = &nodes[rays[0].endpoint].?;
        if (current.degree == 2) break :blk current;

        var prev = for (current.neighbors[0..current.degree]) |id| {
            if (nodes[id].?.degree < 4)
                break &nodes[id].?;
        } else unreachable;

        while (current.degree != 2) {
            const next = nextBoundary(&nodes, prev, current);
            prev = current;
            current = next;
        }

        break :blk current;
    };

    var current = corner;
    var prev = &nodes[corner.neighbors[1]].?;

    for (0..4) |edge| {
        for (0..side - 1) |i| {
            const t: isize = @intCast(i);

            for (rays, 0..) |ray, j| {
                if (ray.endpoint != current.id) continue;

                const d = ray.distance;

                points[j] = switch (edge) {
                    // Top, moving right
                    0 => .{ .x = t, .y = d },

                    // Right, moving down
                    1 => .{ .x = max - d, .y = t },

                    // Bottom, moving left
                    2 => .{ .x = max - t, .y = max - d },

                    // Left, moving up
                    3 => .{ .x = d, .y = max - t },

                    else => unreachable,
                };
            }

            const next = nextBoundary(&nodes, prev, current);
            prev = current;
            current = next;
        }
    }

    const expected = [_]Point{
        .{ .x = 47, .y = 30 },
        .{ .x = 29, .y = 59 },
        .{ .x = 56, .y = 35 },
    };

    const signs = [_]isize{ -1, 1 };

    for ([_]bool{ false, true }) |swap| {
        for (signs) |sx| {
            orientations: for (signs) |sy| {
                for (1..3) |i| {
                    const actual = points[i].sub(points[0]);
                    const wanted = expected[i].sub(expected[0]);

                    if (!std.meta.eql(actual.transform(swap, sx, sy), wanted))
                        continue :orientations;
                }

                const delta = points[3].sub(points[0]);
                const result = expected[0].add(delta.transform(swap, sx, sy));

                try writer.print("{d},{d}", .{ result.x, result.y });
                return;
            }
        }
    }

    unreachable;
}
