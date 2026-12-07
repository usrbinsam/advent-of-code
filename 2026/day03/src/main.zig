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

    fn checkRotatedSquare(self: *Grid, x: usize, y: usize, xoffset: usize, yoffset: usize) bool {
        print("checking for square from x={d},y={d} at xoff={d} yoff={d}\n", .{ x, y, xoffset, yoffset });

        const tlX = x;
        const tlY = y;

        const trX = x + xoffset;
        const trY = y + yoffset;

        if (tlX < yoffset) {
            return false;
        }
        const blX = tlX - yoffset;
        const blY = y + xoffset;

        const brX = trX - yoffset;
        const brY = xoffset + yoffset + y;

        print("top_left={d},{d}  top_right={d},{d}  bottom_left={d},{d}  bottom_right={d},{d}  xoff={d} yoff={d} = ", .{
            tlX,     tlY,
            trX,     trY,
            blX,     blY,
            brX,     brY,
            xoffset, yoffset,
        });
        const tl = self.get(tlX, tlY) orelse return false;
        const tr = self.get(trX, trY) orelse return false;
        const bl = self.get(blX, blY) orelse return false;
        const br = self.get(brX, brY) orelse return false;

        print("top_left={d},{d} ({c}) top_right={d},{d} ({c}) bottom_left={d},{d} ({c}) bottom_right={d},{d} ({c}) xoff={d} yoff={d} = ", .{
            x,       y,       tl,
            trX,     trY,     tr,
            blX,     blY,     bl,
            brX,     brY,     br,
            xoffset, yoffset,
        });

        const is_square = tl == TREE and tr == TREE and bl == TREE and br == TREE;

        print("{}\n", .{is_square});

        return is_square;
    }

    fn checkSquare(self: *Grid, x: usize, y: usize, distance: usize) bool {
        const top_right_x = x + distance;
        const top_right_y = y;

        const bottom_left_x = x;
        const bottom_left_y = y + distance;

        const bottom_right_x = x + distance;
        const bottom_right_y = y + distance;

        const top_left = self.get(x, y) orelse return false;
        const top_right = self.get(top_right_x, top_right_y) orelse return false;
        const bottom_left = self.get(bottom_left_x, bottom_left_y) orelse return false;
        const bottom_right = self.get(bottom_right_x, bottom_left_y) orelse return false;

        print("top_left={d},{d} ({c}) top_right={d},{d} ({c}) bottom_left={d},{d} ({c}) bottom_right={d},{d} ({c}) = ", .{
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
        if (x > self.width() - 1 or y > self.height() - 1)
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

    // TL: 4,0
    // TR: 6,4   +2,+4
    // BR: 4,6
    // BL: 6,2

    fn countSquaresRotated(self: *Grid) u32 {
        var squares: u32 = 0;

        for (self.rows.items, 0..) |row, row_num| {
            for (row.cells.items, 0..) |column, col_num| {

                // found a tree in this row
                // compare this tree with every tree after it
                if (column == TREE) {
                    print("TOP LEFT @ {d},{d}\n", .{ col_num, row_num });
                    var next_col = col_num + 1;

                    for (row_num..self.height()) |r| {
                        r: for (next_col..self.width()) |c| {
                            if (self.rows.items[r].cells.items[c] == TREE) {
                                if (c >= col_num and r >= row_num) {
                                    print("found possible TOP RIGHT @ c={d},r={d} -- checking {d} - {d}, {d} - {d}\n", .{ c, r, c, col_num, r, row_num });
                                    const c_i32: i32 = @intCast(c);
                                    const col_num_i32: i32 = @intCast(col_num);

                                    const xoff: u32 = @abs(c_i32 - col_num_i32);
                                    const yoff: i32 = @intCast(@abs(r - row_num));

                                    if (xoff == 0 or yoff == 0) {
                                        // not a rotated square
                                        continue :r;
                                    }

                                    if (self.checkRotatedSquare(col_num, row_num, @intCast(xoff), @intCast(yoff))) {
                                        squares += 1;
                                    }
                                }
                            }
                        }

                        next_col = 0;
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

test "5sq-1rot" {
    const io = std.testing.io;
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var m1: Grid = try .init(io, "6sq.txt", allocator);
    const rotated = m1.countSquaresRotated();
    const squares = m1.countSquares();
    try std.testing.expectEqual(6, rotated + squares);
}

test "6rot" {
    const io = std.testing.io;
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var m1: Grid = try .init(io, "6sq-rot.txt", allocator);
    const rotated = m1.countSquaresRotated();
    const squares = m1.countSquares();
    try std.testing.expectEqual(6, rotated + squares);
}

test "mixed" {
    const io = std.testing.io;
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var m1: Grid = try .init(io, "6sq.txt", allocator);

    const squares = m1.countSquares();
    print("--- rotated ---\n", .{});
    const rotated = m1.countSquaresRotated();

    print("squares={d} rotated={d}\n", .{ squares, rotated });
    try std.testing.expectEqual(6, squares + rotated);

    var m2: Grid = try .init(io, "5sq-mixed.txt", allocator);
    try std.testing.expectEqual(5, m2.countSquaresRotated());
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();
    var map: Grid = try .init(io, "input.txt", allocator);

    print("width: {d}\n", .{map.width()});
    print("height: {d}\n", .{map.height()});
    const squares = map.countSquares();
    const rotated = map.countSquaresRotated();
    print("squares={d} rotated={d} total={d}\n", .{ squares, rotated, squares + rotated });
}
