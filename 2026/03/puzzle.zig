const std = @import("std");
const print = std.debug.print;

const TREE = '#';
const GRND = '.';

/// read a map into a 2d array.
/// assumes the map in the reader is already well-formed, no validation at this point.
fn readMap(reader: *std.Io.Reader, alloc: std.mem.Allocator) !*Grid {
    const rows = std.ArrayList(u8);
    while (reader.takeDelimiter('\n')) |line| {
        const lcopy: []u8 = alloc.dupe(u8, line);
        rows.append(alloc, lcopy);
    }

    return &Grid{ .rows = rows };
}

//
// Corner 1 --> # . . #  <-- Corner 2
//              . . . .
//              . . . .
// Corner 3 --> # . . # <-- Corner 4
//

const Row = struct {
    cells: std.ArrayList(u8),
};

const Grid = struct {
    rows: std.ArrayList(Row),
};

fn countSquares(map: *Grid) usize {
    var squares: u32 = 0;
    r: for (map.rows, 0..) |row, row_num| {
        for (row.cells, 0..) |col, col_num| {
            // check 3 corners out corners
            if (col == TREE) {
                // const corner2col = col_num;
                const corner2row = std.mem.findScalar(u8, row.items[col_num..], TREE) orelse continue :r;
                const dist = col_num - corner2row;

                const corner3col = col_num;
                const corner3row = row_num + dist;

                if (corner3row > map.len) {
                    continue :r;
                }

                if (map.rows.items[corner3row][corner3col] != TREE) {
                    continue :r;
                }

                const corner4row = row_num + dist;
                const corner4col = col_num + dist;

                if (corner4row > map.items.len) {
                    continue :r;
                }

                if (corner4col > map.items[corner4row].len) {
                    continue :r;
                }

                if (map.items[corner4col][corner4row] != TREE) {
                    continue :r;
                }

                squares += 1;
            }
        }
    }
}

test "map-one" {
    const io = std.testing.io;
    const cwd = std.Io.Dir.cwd();

    const dir = try cwd.openDir(io, ".", .{});
    defer dir.close(io);

    const f = try dir.openFile(io, "./input", .{});
    defer f.close(io);

    var file_buf: [4096]u8 = undefined; // naive buffer size, probably over-allocating here but Sam Altman won't mind
    var file_reader = f.reader(io, &file_buf);
    const reader = &file_reader.interface;

    var map_buf: [5][5]u8 = undefined;
    // allocator for the hash map used later, probably should be gpa but whatever
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();
    const map = try readMap(reader, &map_buf, allocator);

    try std.testing.expectEqual(1, countSquares(map));
}
