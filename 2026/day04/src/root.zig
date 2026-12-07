const std = @import("std");
const print = std.debug.print;

const InstructionSet = struct {
    distinct: [6]u8,
    size: usize,
};

const MAXBARCODE = 4096 * 8;

pub const Barcode = struct {
    // broken barcode
    barcode: []const u8,

    fn distinctInstructions(self: *Barcode) InstructionSet {
        var distinct: [6:0]u8 = @splat(0);
        var p: usize = 0;

        for (self.barcode) |c| {
            if (c == '?')
                continue;
            if (std.mem.countScalar(u8, &distinct, c) == 0) {
                distinct[p] = c;
                p += 1;
            }
        }

        if (distinct.len == 0) {
            distinct[0] = 'r';
        }

        return InstructionSet{ .distinct = distinct, .size = p };
    }
    fn len(self: *Barcode) usize {
        return self.barcode.len;
    }

    pub fn checkWidth(self: *Barcode, w: usize) bool {
        var it = std.mem.window(u8, self.barcode, w, w);
        const first = it.next() orelse return false;
        print("-- width {d} --\n", .{w});
        print("first={s}\n", .{first});

        var buf: [MAXBARCODE]u8 = @splat(0);

        while (it.next()) |chunk| {
            print("chunk={s}\n", .{chunk});
            for (first, 0..) |chr, i| {
                print("i={d} chr={c} \n", .{ i, chr });
                if (i >= chunk.len) {
                    print("skipped\n", .{});
                    continue;
                }

                if (chr == '?' and chunk[i] != '?' and buf[i] == 0) {
                    print("stored {c} in buf\n", .{chunk[i]});
                    buf[i] = chunk[i];
                }

                if (chr != chunk[i] and buf[i] != chunk[i] and chunk[i] != '?') {
                    print("chunk mismatched at {d}\n", .{i});
                    return false;
                }
            }
        }

        return true;
    }

    pub fn getInstructionCount(self: *Barcode) usize {
        const unique = self.distinctInstructions();
        var size = unique.size;

        // 0 or 1 unique instrutions is 1
        if (size <= 1)
            return 1;

        while (!self.checkWidth(size)) {
            size += 1;
        }

        return size;
    }
};

test "barcodeInstructionCount" {
    const test_cases = .{
        .{ "?rv", 2 },
        .{ "rgbrgbrgbr", 3 },
        .{ "??bg?v??", 4 },
        .{ "o??v???y", 5 },
        .{ "??b?????", 1 },
        .{ "???", 1 },
    };
    inline for (test_cases) |tc| {
        var b: Barcode = .{ .barcode = tc[0] };
        print("{s} = {d}\n", .{ tc[0], tc[1] });
        try std.testing.expectEqual(tc[1], b.getInstructionCount());
    }
}

fn printBarcode(s: []const u8, buf: []u8) void {
    var cursor: usize = 0;

    for (0..buf.len) |i| {
        if (cursor == s.len) {
            cursor = 0;
        }

        buf[i] = s[cursor];
        cursor += 1;
    }
}

// there are at most 6 distinct instructions.
fn distinctInstructions(s: []const u8) InstructionSet {
    var distinct: [6:0]u8 = @splat(0);
    var p: usize = 0;

    for (s) |c| {
        if (c == '?')
            continue;

        if (std.mem.countScalar(u8, &distinct, c) == 0) {
            distinct[p] = c;
            p += 1;
        }
    }

    if (distinct.len == 0) {
        distinct[0] = 'r';
    }

    return InstructionSet{ .distinct = distinct, .size = p };
}

test "distinctInstructions" {
    const v1 = distinctInstructions("o??v???y");
    try std.testing.expectEqual(3, v1.size);
}

fn reconstructBarcode(broken: []const u8, alloc: std.mem.Allocator) ![]const u8 {
    const set = distinctInstructions(broken);
    const half = broken.len / 2;

    const lhs = broken[0..half];
    const rhs = broken[half..];

    var out: std.ArrayList(u8) = .empty;
    defer out.deinit(alloc);

    var last_instruction: u8 = undefined;

    print("LEFT={s} RIGHT={s}\n", .{ lhs, rhs });

    for (lhs, 0..) |leftchar, i| {
        std.debug.print("i={d} lhs={c} rhs={c} last={c} ", .{ i, leftchar, rhs[i], last_instruction });
        if (leftchar == '?') {
            if (rhs[i] == '?') {
                if (last_instruction == set.distinct[0]) {
                    print(" SKIP \n", .{});
                    continue;
                }
                last_instruction = set.distinct[0];
                try out.append(alloc, last_instruction);
            } else {
                if (last_instruction == rhs[i]) {
                    print(" SKIP \n", .{});
                    continue;
                }
                last_instruction = rhs[i];
                try out.append(alloc, last_instruction);
            }
        } else {
            if (last_instruction == leftchar) {
                print(" SKIP \n", .{});
                continue;
            }

            last_instruction = leftchar;
            try out.append(alloc, last_instruction);
        }

        print(" inst={c}\n", .{last_instruction});
    }

    const rv: []const u8 = try alloc.dupe(u8, out.items);
    return rv;
}

test "reconstructBarcode" {
    // const alloc = std.testing.allocator;
    //
    // const cases = .{
    //     // .{ "??bg?v??", "bvbg" },
    //     // .{ "??b?????", "b" },
    //     .{ "o??v???y", "ovyvo" },
    // };
    //
    // inline for (cases) |tc| {
    //     const c1 = try reconstructBarcode(tc[0], alloc);
    //     defer alloc.free(c1);
    //     try std.testing.expectEqualStrings(tc[1], c1);
    // }
    //
    var out: [8]u8 = undefined;
    printBarcode("ooyvo", &out);
    try std.testing.expectEqualStrings("o", &out);
}

// test "countInstructions" {
//     try std.testing.expectEqual(5, reconstructBarcode("o??v???y")); // ovyvo
//     try std.testing.expectEqual(4, reconstructBarcode("??bg?v??")); // bvbg
//     try std.testing.expectEqual(1, reconstructBarcode("??b?????")); // b
//     try std.testing.expectEqual(1, reconstructBarcode("???")); // r
// }
//
// // ovyvoovyvo
