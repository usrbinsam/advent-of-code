const std = @import("std");
const Io = std.Io;

const _05 = @import("_05");

pub fn main(init: std.process.Init) !void {
    const io = init.io;

    const cwd = std.Io.Dir.cwd();
    const dir = try cwd.openDir(io, ".", .{});
    defer dir.close(io);
    const fd = try dir.openFile(io, "./input.txt", .{});
    defer fd.close(io);

    var buf: [4096]u8 = undefined;
    var fr = fd.reader(io, &buf);
    const reader = &fr.interface;

    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var numbers: std.ArrayList(u32) = .empty;
    var sum: u32 = 0;

    while (try reader.takeDelimiter('\n')) |line| {
        var it = std.mem.splitScalar(u8, line, ' ');

        var m: _05.Microwave = .{ .val = 0 };
        std.debug.print("{s} = ", .{line});
        while (it.next()) |inst| {
            const parsed = try _05.parse(inst);
            try m.input(parsed.?);
        }
        std.debug.print("{d}\n", .{m.val});

        if (std.mem.findScalar(u32, numbers.items, m.val) != null) {
            continue;
        }
        try numbers.append(allocator, m.val);

        sum += m.val;
    }
    std.debug.print("{d}\n", .{sum});
}
