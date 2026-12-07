const std = @import("std");
const Io = std.Io;

const day06 = @import("day06");

pub fn main(init: std.process.Init) !void {
    const io = init.io;

    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    var cwd = std.Io.Dir.cwd();
    var dir = try cwd.openDir(init.io, ".", .{});
    defer dir.close(io);
    const f = try dir.openFile(io, "input.txt", .{});
    defer f.close(io);

    var buf: [4096 * 8]u8 = undefined;
    var file_reader = f.reader(init.io, &buf);
    const reader = &file_reader.interface;

    var grid: day06.Grid = try .slurp(reader, allocator);
    const center = try grid.getCenterNodeId();

    std.debug.print("center = {d}\n", .{center});
}
