const std = @import("std");

const Pair = struct { *[]const u8, *u32 };

fn lessThanFn(_: void, lhs: Pair, rhs: Pair) bool {
    return lhs[1].* > rhs[1].*;
}

fn countUniqueLines(r: *std.Io.Reader, map: *std.StringHashMap(u32)) !void {
    while (try r.takeDelimiter('\n')) |line| {
        var cnt = 1;

        if (map.get(line)) |v| {
            cnt = v + 1;
        }

        try map.put(line, cnt);
    }
}

test "countUniqueLines" {
    const io = std.testing.io;

    const cwd = std.Io.Dir.cwd();
    const dir = try cwd.openDir(std.testing.io, ".", .{});
    defer dir.close(std.testing.io);

    const f = try dir.openFile(io, "./ok", .{});
    defer f.close(io);

    var buf: [4096]u8 = undefined;
    var file_reader = f.reader(io, &buf);
    const reader = &file_reader.interface;
    try countUniqueLines(reader);
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;

    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const cwd = std.Io.Dir.cwd();

    const dir = try cwd.openDir(io, ".", .{});
    defer dir.close(io);

    const f = try dir.openFile(io, "./input", .{});
    defer f.close(io);

    var file_buf: [4096]u8 = undefined;
    var file_reader = f.reader(io, &file_buf);
    var reader = &file_reader.interface;
    const buf: []u8 = try allocator.alloc(u8, 100);

    _ = try reader.readSliceShort(buf);
    var map = std.StringHashMap(u32).init(std.heap.page_allocator);

    while (true) {
        const line = (reader.takeDelimiter('\n') catch |err| switch (err) {
            error.StreamTooLong => {
                const skipped = try reader.discardDelimiterInclusive('\n');
                std.debug.print("skipped {d} bytes\n", .{skipped});
                continue;
            },
            else => |e| {
                std.debug.print("!!! UNHANDLED ERROR\n", .{});
                return e;
            },
        }) orelse break;
        std.debug.print("{s}", .{line});
    }

    {
        var it = std.mem.tokenizeAny(u8, buf, "\n");
        while (it.next()) |item| {
            std.debug.print("item = {s}\n", .{item});
            var v: u32 = 1;
            if (map.get(item)) |x| {
                v = x + 1;
            }
            try map.put(item, v);
        }
    }

    var it = map.iterator();
    var pairs: []Pair = try allocator.alloc(Pair, buf.len);

    var i: usize = 0;
    while (it.next()) |item| {
        pairs[i] = .{ item.key_ptr, item.value_ptr };
        i += 1;
    }

    for (pairs) |p| {
        std.debug.print("pair: {any}\n", .{p});
    }

    std.mem.sort(Pair, pairs, {}, lessThanFn);
    std.debug.print("top3: \n", .{});
    for (0..3) |n| {
        const key = pairs[n][0];
        // const val = pairs[n][1];
        std.debug.print("n = {d}, key = {s}\n", .{ n, key.* });
    }
}
