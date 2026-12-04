const std = @import("std");
const print = std.debug.print;

const TREE = '#';
const GRND = '.';

/// read a map into a 2d array.
/// assumes the map in the reader is already well-formed, no validation at this point.
fn readMap(reader: *std.Io.Reader, alloc: std.mem.Allocator) !Grid {
    var rows: std.ArrayList(Row) = .empty;

    while (try reader.takeDelimiter('\n')) |line| {
        const lcopy: []u8 = try alloc.dupe(u8, line);
        var cells: std.ArrayList(u8) = .empty;
        try cells.appendSlice(alloc, lcopy);
        try rows.append(alloc, .{ .cells = cells });
    }

    return Grid{ .rows = rows };
}

//
// Corner 1 --> # . . #  <-- Corner 2
//              . . . .
//              . . . .
// Corner 3 --> # . . # <-- Corner 4
//

const Row = struct {
    cells: std.ArrayList(u8),

    fn len(self: *Row) usize {
        return self.cells.items.len;
    }
};

const Grid = struct {
    rows: std.ArrayList(Row),

    fn init(io: std.Io, filename: []const u8, alloc: std.mem.Allocator) !Grid {
        const cwd = std.Io.Dir.cwd();
        const dir = try cwd.openDir(io, "maps", .{});
        defer dir.close(io);
        const f = try dir.openFile(io, filename, .{});
        defer f.close(io);

        var file_buf: [4096]u8 = undefined; // naive buffer size, probably over-allocating here but Sam Altman won't mind
        var file_reader = f.reader(io, &file_buf);
        const reader = &file_reader.interface;

        return readMap(reader, alloc);
    }

    fn height(self: *Grid) usize {
        return self.rows.items.len;
    }

    fn width(self: *Grid) usize {
        return self.rows.items[0].len();
    }

    fn findTree(self: *Grid, row: usize, from: usize) ?usize {
        if (row > self.height()) {
            return null;
        }

        return std.mem.findScalarPos(u8, self.rows.items[row].cells.items, from, TREE);
    }

    fn checkSquare(self: *Grid, x: usize, y: usize, distance: usize) bool {
        const top_right_x = x + distance;
        const top_right_y = y;

        const bottom_left_x = x;
        const bottom_left_y = y + distance;

        const bottom_right_x = x + distance;
        const bottom_right_y = y + distance;

        if (top_right_x > self.width() or
            bottom_left_y > self.height() or
            bottom_right_y > self.height())
            return false;

        const top_left = self.get(x, y) orelse return false;
        const top_right = self.get(top_right_x, top_right_y) orelse return false;
        const bottom_left = self.get(bottom_left_x, bottom_left_y) orelse return false;
        const bottom_right = self.get(bottom_right_x, bottom_left_y) orelse return false;

        print("top_left={d},{d} ({c}) top_right={d},{d} ({c})  bottom_left={d},{d} ({c})  bottom_right={d},{d} ({c}) = ", .{
            x,              y,              top_left,
            top_right_x,    top_right_y,    top_right,
            bottom_left_x,  bottom_left_y,  bottom_left,

            bottom_right_x, bottom_right_y, bottom_right,
        });

        const is_square = top_left == TREE and
            top_right == TREE and
            bottom_left == TREE and
            bottom_right == TREE;

        print("{}\n", .{is_square});
        return is_square;
    }

    fn get(self: *Grid, x: usize, y: usize) ?u8 {
        if (x > self.width() or y > self.height() - 1)
            return null;

        print("get: x={} y={}\n", .{ x, y });
        return self.rows.items[y].cells.items[x];
    }

    fn countSquares(self: *Grid) u32 {
        var squares: u32 = 0;
        for (self.rows.items, 0..) |row, row_num| {
            for (row.cells.items, 0..) |column, col_num| {

                // found a tree in this row
                // compare this tree with every tree after it
                if (column == TREE) {
                    print("anchor = {d},{d}\n", .{ row_num, col_num });
                    const next_col = col_num + 1;
                    for (next_col..self.width()) |c| {
                        if (row.cells.items[c] == TREE) {
                            print("possible corner at {d},{d}\n", .{ row_num, c });
                            const distance = c - col_num;
                            print("distance = {d}\n", .{distance});
                            if (self.checkSquare(col_num, row_num, distance)) {
                                squares += 1;
                            }
                        }
                    }
                }
            }
        }

        return squares;
    }
};

fn countSquares(map: *Grid) usize {
    var squares: u32 = 0;

    print("map width = {d}\n", .{map.width()});
    print("map height = {d}\n", .{map.height()});

    r: for (map.rows.items, 0..) |row, row_num| {
        for (row.cells.items, 0..) |col, col_num| {
            //print("col = {d} ({c})\n", .{ col_num, col });
            // check 3 corners out corners
            var tree_in_row: usize = col_num;
            var col_stride: usize = 0;
            switch (col) {
                TREE => {
                    inrow: while (true) {
                        print("tree at {d}, {d}\n", .{ row_num, tree_in_row });
                        // const corner2col = col_num;
                        const corner2col = std.mem.findScalar(u8, row.cells.items[tree_in_row + col_stride + 1 ..], TREE) orelse continue :r; // no more trees in this row, go to the next row

                        const dist = corner2col + 1;
                        print("dist = {d}\n", .{dist});

                        const corner3col = tree_in_row;
                        const corner3row = row_num + dist;

                        if (corner3row > (map.height() - 1)) {
                            tree_in_row = corner2col + tree_in_row + 1;
                            continue :inrow;
                        }

                        if (corner3col > (map.width() - 1)) {
                            tree_in_row = corner2col + tree_in_row + 1;
                            continue :inrow;
                        }

                        print("checking corner3 {d},{d} = ", .{ corner3row, corner3col });
                        if (map.rows.items[corner3row].cells.items[corner3col] != TREE) {
                            tree_in_row = corner2col + tree_in_row + 1;
                            print("ground\n", .{});
                            continue :inrow;
                        }
                        print("hit\n", .{});

                        const corner4row = row_num + dist;
                        const corner4col = tree_in_row + dist;

                        if (corner4row > (map.height() - 1)) {
                            tree_in_row = corner2col + tree_in_row + 1;
                            continue :inrow;
                        }

                        if (corner4col > map.rows.items[corner4row].cells.items.len) {
                            tree_in_row = corner2col + tree_in_row + 1;
                            continue :inrow;
                        }

                        if (map.rows.items[corner4row].cells.items[corner4col] != TREE) {
                            tree_in_row = corner2col + tree_in_row + 1;
                            continue :inrow;
                        }

                        squares += 1;

                        print("square at {d},{d} {d},{d} {d},{d} {d},{d}\n", .{
                            row_num,    tree_in_row,
                            row_num,    corner2col,

                            corner3row, corner3col,
                            corner4row, corner4col,
                        });

                        col_stride = corner2col + tree_in_row;
                    }
                },
                else => {},
            }
        }
    }

    return squares;
}

// test "map-one" {
//     const io = std.testing.io;
//     const cwd = std.Io.Dir.cwd();
//
//     const dir = try cwd.openDir(io, ".", .{});
//     defer dir.close(io);
//
//     const f = try dir.openFile(io, "./maps/5sq.txt", .{});
//     defer f.close(io);
//
//     var file_buf: [4096]u8 = undefined; // naive buffer size, probably over-allocating here but Sam Altman won't mind
//     var file_reader = f.reader(io, &file_buf);
//     const reader = &file_reader.interface;
//
//     // allocator for the hash map used later, probably should be gpa but whatever
//     var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
//     defer arena.deinit();
//     const allocator = arena.allocator();
//     var map = try readMap(reader, allocator);
//
//     try std.testing.expectEqual(5, map.height());
//     try std.testing.expectEqual(5, map.width());
//
//     try std.testing.expectEqual(1, map.countSquares());
// }

test "map" {
    const io = std.testing.io;
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var m1: Grid = try .init(io, "one.txt", allocator);
    try std.testing.expectEqual(1, m1.countSquares());

    var m2: Grid = try .init(io, "two.txt", allocator);
    try std.testing.expectEqual(1, m2.countSquares());

    var m3: Grid = try .init(io, "two.txt", allocator);
    try std.testing.expectEqual(1, m3.countSquares());

    var m4: Grid = try .init(io, "5sq.txt", allocator);
    try std.testing.expectEqual(5, m4.countSquares());

    var m5: Grid = try .init(io, "30sq.txt", allocator);
    try std.testing.expectEqual(30, m5.countSquares());
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();
    var map: Grid = try .init(io, "input.txt", allocator);

    print("width: {d}\n", .{map.width()});
    print("height: {d}\n", .{map.height()});
    print("squares: {d}\n", .{map.countSquares()});
}
