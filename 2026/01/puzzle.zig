const std = @import("std");

const Pair = struct { *[]const u8, *u32 };

fn lessThanFn(_: void, lhs: Pair, rhs: Pair) bool {
    return lhs[1].* > rhs[1].*;
}

fn countUniqueLines(r: *std.Io.Reader, map: *std.StringHashMap(u32)) !void {
    while (try r.takeDelimiter('\n')) |line| {
        if (std.ascii.eqlIgnoreCase(line, "")) {
            continue;
        }

        const gop = try map.getOrPut(line);
        if (!gop.found_existing) {
            gop.key_ptr.* = try map.allocator.dupe(u8, line);
            gop.value_ptr.* = 0;
        }

        gop.value_ptr.* += 1;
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

    // allocator for the hash map used later, probably should be gpa but whatever
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    // FIXME: read filename from cmd line when I figure out how to do that
    const cwd = std.Io.Dir.cwd();
    const dir = try cwd.openDir(io, ".", .{});
    defer dir.close(io);

    const f = try dir.openFile(io, "./input", .{});
    defer f.close(io);

    var file_buf: [4096]u8 = undefined; // naive buffer size, probably over-allocating here but Sam Altman won't mind
    var file_reader = f.reader(io, &file_buf);
    const reader = &file_reader.interface;

    var map = std.StringHashMap(u32).init(arena.allocator());
    defer map.deinit();

    try countUniqueLines(reader, &map);

    var it = map.iterator();
    var pairs: []Pair = try allocator.alloc(Pair, map.count());

    var i: usize = 0;
    while (it.next()) |item| {
        pairs[i] = .{ item.key_ptr, item.value_ptr };
        i += 1;
    }

    std.mem.sort(Pair, pairs, {}, lessThanFn);
    std.debug.print("top3: \n", .{});
    var top3: [3]u32 = undefined;

    for (0..3) |n| {
        const key = pairs[n][0];
        const val = pairs[n][1];
        std.debug.print("{s} occurs {d} times\n", .{ key.*, val.* });
        top3[n] = try std.fmt.parseInt(u32, key.*, 10);
    }
    std.debug.print("product of top 3 = {d}\n", .{mul(&top3)});

    std.debug.print("last3: \n", .{});
    var low3: [3]u32 = undefined;
    for (pairs.len - 3..pairs.len, 0..3) |n, x| {
        const key = pairs[n][0];
        const val = pairs[n][1];
        std.debug.print("{s} occurs {d} times\n", .{ key.*, val.* });

        low3[x] = try std.fmt.parseInt(u32, key.*, 10);
    }

    std.debug.print("product of low 3 = {d}\n", .{mul(&low3)});
}

fn mul(facts: []u32) u32 {
    var product: u32 = facts[0];
    for (facts[1..]) |f| {
        product *= f;
    }

    return product;
}
