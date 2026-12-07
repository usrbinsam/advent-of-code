const std = @import("std");
const Io = std.Io;

const _04 = @import("_04");
const Barcode = _04.Barcode;

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const cwd = std.Io.Dir.cwd();
    const dir = try cwd.openDir(io, ".", .{});
    defer dir.close(io);

    const f = try dir.openFile(io, "./input", .{});
    defer f.close(io);

    var file_buf: [4096]u8 = undefined; // naive buffer size, probably over-allocating here but Sam Altman won't mind
    var file_reader = f.reader(io, &file_buf);
    const reader = &file_reader.interface;

    var ttl: usize = 0;
    // part 1
    // while (try reader.takeDelimiter('\n')) |line| {
    //     var b: Barcode = .{ .barcode = line };
    //     std.debug.print("{s} = ", .{line});
    //     const count = b.getInstructionCount();
    //     std.debug.print("{d}\n", .{count});
    //     ttl += count;
    // }
    // std.debug.print("ttl = {d}\n", .{ttl});

    // part 2
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var huge_barcode: std.ArrayList(u8) = .empty;
    defer huge_barcode.deinit(allocator);

    while (try reader.takeDelimiter('\n')) |line| {
        try huge_barcode.appendSlice(allocator, line);
    }
    var b: Barcode = .{ .barcode = huge_barcode.items };
    std.debug.print("{s} = ", .{huge_barcode.items});
    const count = b.getInstructionCount();
    std.debug.print("{d}\n", .{count});
    ttl += count;
}
