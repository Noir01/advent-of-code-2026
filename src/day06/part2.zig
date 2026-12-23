const std = @import("std");

const Node = struct {
    id: usize,
    neighbors: [4]usize = undefined,
    degree: usize = 0,
};

fn ensureNode(
    allocator: std.mem.Allocator,
    nodes: *[]?Node,
    id: usize,
) !void {
    if (id >= nodes.len) {
        const old_len = nodes.len;
        var capacity = old_len;

        while (capacity <= id) {
            capacity *= 4;
        }

        nodes.* = try allocator.realloc(nodes.*, capacity);
        @memset(nodes.*[old_len..], null);
    }

    if (nodes.*[id] == null) {
        nodes.*[id] = Node{ .id = id };
    }
}

fn findCommonNeighbor(
    nodes: []?Node,
    above: *Node,
    left: *Node,
    diagonal: *Node,
) *Node {
    for (above.neighbors[0..above.degree]) |a| {
        if (&nodes[a].? == diagonal) continue;

        for (left.neighbors[0..left.degree]) |b| {
            if (a == b) return &nodes[a].?;
        }
    }

    unreachable;
}

const Point = struct {
    x: isize,
    y: isize,
};

fn findPoint(grid: []*Node, side: usize, id: usize) Point {
    for (grid, 0..) |node, idx| {
        if (node.id == id) return .{
            .x = @intCast(idx % side),
            .y = @intCast(idx / side),
        };
    }
    unreachable;
}

pub fn solve(allocator: std.mem.Allocator, input: []const u8, writer: *std.Io.Writer) !void {
    var nodes = try allocator.alloc(?Node, 100);
    defer allocator.free(nodes);
    @memset(nodes, null);

    var lines = std.mem.tokenizeAny(u8, input, "\t\r\n");
    while (lines.next()) |line| {
        var tokens = std.mem.tokenizeAny(u8, line, ",-");

        const source = try std.fmt.parseInt(usize, tokens.next().?, 10);
        try ensureNode(allocator, &nodes, source);

        while (tokens.next()) |token| {
            const neighbor = try std.fmt.parseInt(usize, token, 10);
            try ensureNode(allocator, &nodes, neighbor);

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

    const grid = try allocator.alloc(*Node, side * side);
    defer allocator.free(grid);

    grid[0] = for (nodes) |*node| {
        if (node.* != null and node.*.?.degree == 2)
            break &node.*.?;
    } else unreachable;

    for (1..side - 1) |j| {
        grid[j] = for (grid[j - 1].neighbors) |node| {
            if (nodes[node].?.degree == 3 and
                (j == 1 or &nodes[node].? != grid[j - 2]))
            {
                break &nodes[node].?;
            }
        } else unreachable;
    }

    grid[side - 1] = for (grid[side - 2].neighbors) |node| {
        if (nodes[node].?.degree == 2) {
            break &nodes[node].?;
        }
    } else unreachable;

    for (1..side - 1) |i| {
        grid[i * side] = for (grid[(i - 1) * side].neighbors) |node| {
            if (nodes[node].?.degree == 3 and
                &nodes[node].? != grid[1] and
                (i == 1 or &nodes[node].? != grid[(i - 2) * side]))
            {
                break &nodes[node].?;
            }
        } else unreachable;
    }

    grid[(side - 1) * side] = for (grid[(side - 2) * side].neighbors) |node| {
        if (nodes[node].?.degree == 2) {
            break &nodes[node].?;
        }
    } else unreachable;

    for (1..side) |k| {
        // Row (including the diagonal corner)
        for (k..side) |j| {
            grid[k * side + j] = findCommonNeighbor(
                nodes,
                grid[(k - 1) * side + j],
                grid[k * side + j - 1],
                grid[(k - 1) * side + j - 1],
            );
        }

        // Column (excluding the already populated corner)
        for (k + 1..side) |i| {
            grid[i * side + k] = findCommonNeighbor(
                nodes,
                grid[(i - 1) * side + k],
                grid[i * side + k - 1],
                grid[(i - 1) * side + k - 1],
            );
        }
    }

    grid[(side - 1) * side + (side - 1)] = for (grid[(side - 1) * side + (side - 1) - 1].neighbors) |node| {
        if (nodes[node].?.degree == 3) {
            break &nodes[node].?;
        }
    } else unreachable;

    const p1 = findPoint(grid, side, 1);
    const p2 = findPoint(grid, side, 2);
    const target = findPoint(grid, side, 2026);

    var vx = p2.x - p1.x;
    var vy = p2.y - p1.y;

    const reflected = .{ -vy, -vx };
    vx, vy = reflected;

    const dx = target.x - p1.x;
    const dy = target.y - p1.y;

    const result: Point = .{
        .x = 47 - dy,
        .y = 30 - dx,
    };

    try writer.print("{d},{d}", .{ result.x, result.y });
}
