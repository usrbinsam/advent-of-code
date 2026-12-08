//! By convention, root.zig is the root source file when making a package.
const std = @import("std");
const Io = std.Io;

const Coords = struct { u32, u32 };

fn Set(comptime T: type) type {
    return struct {
        inner: std.ArrayList(T),
        gpa: std.mem.Allocator,

        const Self = @This();

        fn contains(self: *Self, v: T) bool {
            if (self.inner.items.len == 0) {
                return false;
            }
            return std.mem.containsAtLeastScalar(T, self.inner.items, v, 1);
        }

        fn add(self: *Self, v: T) !void {
            if (!self.contains(v)) {
                try self.inner.append(self.gpa, v);
            }
        }

        fn init(gpa: std.mem.Allocator) Self {
            return .{ .inner = .empty, .gpa = gpa };
        }

        fn deinit(self: *Self) void {
            self.inner.deinit(self.gpa);
        }
    };
}

pub const Grid = struct {
    connections: std.AutoHashMap(u32, Set(u32)),
    alloc: std.mem.Allocator,

    const Self = @This();

    pub fn slurp(reader: *std.Io.Reader, alloc: std.mem.Allocator) !Self {
        var grid: Grid = .{ .alloc = alloc, .connections = .init(alloc) };

        while (try reader.takeDelimiter('\n')) |line| {
            var it = std.mem.splitScalar(u8, line, '-');
            const id = it.first();
            const int: u32 = try std.fmt.parseInt(u32, id, 10);
            const connections = it.next().?;

            var children = std.mem.splitScalar(u8, connections, ',');
            const gop = try grid.connections.getOrPut(int);

            if (!gop.found_existing) {
                const set: Set(u32) = .init(alloc);
                gop.value_ptr.* = set;
            }

            while (children.next()) |child_id| {
                const i: u32 = try std.fmt.parseInt(u32, child_id, 10);

                const parent = try grid.connections.getOrPut(i);
                if (!parent.found_existing) {
                    const set: Set(u32) = .init(alloc);
                    parent.value_ptr.* = set;
                }

                try parent.value_ptr.add(int);
                try grid.connections.getPtr(int).?.add(i);
            }
        }

        return grid;
    }

    pub fn getCornerIds(self: *Self) [4]u32 {
        var it = self.connections.iterator();
        var corners: [4]u32 = @splat(undefined);

        var i: usize = 0;

        while (it.next()) |entry| {
            // std.debug.print("{d} = {any}\n", .{ entry.key_ptr.*, entry.value_ptr.*.inner.items });
            if (entry.value_ptr.inner.items.len == 2) {
                corners[i] = entry.key_ptr.*;
                i += 1;
            }
        }

        return corners;
    }

    pub fn traverseMap(self: *Self, start: u32, map: *std.AutoHashMap(u32, u32)) !void {
        var q: std.Deque(struct { id: u32, steps: u32 }) = .empty;
        defer q.deinit(self.alloc);

        var visited: std.ArrayList(u32) = .empty;
        defer visited.deinit(self.alloc);
        try visited.append(self.alloc, start);

        try q.pushBack(self.alloc, .{
            .id = start,
            .steps = 0,
        });

        while (q.popFront()) |v| {
            const edges = self.connections.get(v.id).?;
            for (edges.inner.items) |edge_id| {
                if (!std.mem.containsAtLeastScalar(u32, visited.items, edge_id, 1)) {
                    try visited.append(self.alloc, edge_id);
                    const steps = v.steps + 1;
                    const gop = try map.getOrPut(edge_id);
                    gop.value_ptr.* = steps;
                    try q.pushBack(self.alloc, .{ .steps = steps, .id = edge_id });
                }
            }
        }
        // std.debug.print("no more edges\n", .{});
    }

    pub fn getCoords(self: *Self, nodeId: u32) !Coords {
        const cornerIds = self.getCornerIds();
        var corners: [2]std.AutoHashMap(u32, u32) = @splat(.init(self.alloc));

        for (cornerIds[0..2], 0..2) |id, i| {
            try self.traverseMap(id, &corners[i]);
        }

        const width = corners[0].get(cornerIds[1]).?;
        const cornerA = corners[0].get(nodeId) orelse 0;
        const cornerB = corners[1].get(nodeId) orelse 0;

        const x = (cornerA + width - cornerB) / 2;
        const y = (cornerA + cornerB - width) / 2;

        std.debug.print("cornerA id = {d}, dist = {d} cornerB id = {d} dist = {d} width = {d} |  x = {d} y = {d}\n", .{
            cornerIds[0], cornerA,
            cornerIds[1], cornerB,
            width,        x,
            y,
        });
        return .{ x, y };
    }

    pub fn getCenterNodeId(self: *Self) !u32 {
        const cornerIds = self.getCornerIds();
        var corners: [4]std.AutoHashMap(u32, u32) = @splat(.init(self.alloc));

        defer corners[0].deinit();
        defer corners[1].deinit();
        defer corners[2].deinit();
        defer corners[3].deinit();

        for (cornerIds, 0..) |id, i| {
            try self.traverseMap(id, &corners[i]);
        }

        var it = corners[0].iterator();
        while (it.next()) |entry| {
            const key = entry.key_ptr.*;
            const value = entry.value_ptr.*;

            const c2 = corners[1].get(key) orelse continue;
            const c3 = corners[2].get(key) orelse continue;
            const c4 = corners[3].get(key) orelse continue;

            if (value == c2 and value == c3 and value == c4) {
                return key;
            }
        }

        unreachable;
    }

    pub fn deinit(self: *Self) void {
        var it = self.connections.iterator();
        while (it.next()) |entry| {
            defer entry.value_ptr.deinit();
        }
        self.connections.deinit();
    }
};

test "corners" {
    const alloc = std.testing.allocator;
    const str =
        \\7-8
        \\6-9,8
        \\1-4,6
        \\5-7,6,2
        \\9-2,4
        \\3-1
        \\8-3
    ;
    var buf: [38]u8 = undefined;
    var reader: std.testing.Reader = .init(&buf, &.{
        .{ .buffer = str },
    });

    var g1: Grid = try .slurp(&reader.interface, alloc);
    defer g1.deinit();

    const cornerIds = g1.getCornerIds();
    try std.testing.expectEqualSlices(u32, &.{ 7, 2, 3, 4 }, &cornerIds);
    var corners: [4]std.AutoHashMap(u32, u32) = @splat(.init(alloc));

    for (cornerIds, 0..) |id, i| {
        try g1.traverseMap(id, &corners[i]);

        var it = corners[i].iterator();
        while (it.next()) |item| {
            std.debug.print("{d} = {d}\n", .{ item.key_ptr.*, item.value_ptr.* });
        }
    }

    try std.testing.expectEqual(2, corners[0].get(6));

    inline for (0..4) |i| {
        corners[i].deinit();
    }

    try std.testing.expectEqual(6, g1.getCenterNodeId());
    try std.testing.expectEqualDeep(.{ 1, 2 }, g1.getCoords(1));
    try std.testing.expectEqualDeep(.{ 2, 0 }, g1.getCoords(2));
    try std.testing.expectEqualDeep(.{ 21, 20 }, g1.getCoords(3));
}

test "gridSlurp" {
    const alloc = std.testing.allocator;
    const str =
        \\1-2
        \\2-3
        \\3-2,1
    ;
    var buf: [15]u8 = undefined;
    var reader: std.testing.Reader = .init(&buf, &.{
        .{ .buffer = str },
    });

    var g1: Grid = try .slurp(&reader.interface, alloc);
    defer g1.deinit();

    try std.testing.expect(g1.connections.contains(1));
    try std.testing.expectEqualSlices(u32, &.{ 2, 3 }, g1.connections.get(1).?.inner);
    try std.testing.expect(g1.connections.contains(2));
    try std.testing.expect(g1.connections.contains(3));
}
