const std = @import("std");
const print = std.debug.print;

const TREE = '#';
const GRND = '.';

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
