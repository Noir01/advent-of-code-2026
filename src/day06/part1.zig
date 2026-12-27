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

    const corner: *Node = for (&nodes) |*node| {
        if (node.* != null and node.*.?.degree == 2)
            break &node.*.?;
    } else unreachable;

    var a = &nodes[corner.neighbors[0]].?;
    var b = &nodes[corner.neighbors[1]].?;
    var current = corner;

    for (0..side / 2) |k| {
        current = findCommonNeighbor(&nodes, a, b, current);

        if (k + 1 == side / 2) break;

        var next: [2]*Node = undefined;
        var len: usize = 0;

        for (current.neighbors) |id| {
            const neighbor = &nodes[id].?;

            if (neighbor == a or neighbor == b) continue;

            next[len] = neighbor;
            len += 1;
        }

        a, b = .{ next[0], next[1] };
    }

    try writer.print("{d}\n", .{current.id});
}
