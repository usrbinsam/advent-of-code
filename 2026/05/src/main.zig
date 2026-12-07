const std = @import("std");
const Io = std.Io;

const _05 = @import("_05");

pub fn main() !void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    // const button_list = "[9] [*9] [/2] [1->9] [oct] [bksp]";
    const button_list = "[5] [*7] [*6] [1->9] [oct] [bksp] [9] [/2] [0->8]";
    var instructions: [9]_05.Instruction = undefined;

    var it = std.mem.splitScalar(u8, button_list, ' ');
    var i: usize = 0;
    while (it.next()) |inst| {
        const btn = _05.parse(inst) catch unreachable;
        instructions[i] = btn.?;
        i += 1;
    }

    const result = try _05.buttonMash(&instructions, 0, allocator, 10_000);

    std.debug.print("result = {d}\n", .{result});
}
