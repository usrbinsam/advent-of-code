//! By convention, root.zig is the root source file when making a package.
const std = @import("std");
const Io = std.Io;

// [5] [*7] [*6] [1->9] [oct] [bksp] [9] [/2] [0->8]

const Instruction = union(enum) {
    Append: u8,
    Multiply: u32,
    Divide: u32,
    Replace: struct { from: u8, to: u8 },
    Octal,
    Backspace,
};

pub fn parse(s: []const u8) !?Instruction {
    const bracket_open = std.mem.findScalar(u8, s, '[').?;
    const bracket_close = std.mem.findScalar(u8, s, ']').?;

    return switch (s[bracket_open + 1]) {
        '*' => .{ .Multiply = try std.fmt.parseInt(u32, s[bracket_open + 2 .. bracket_close], 10) },
        '/' => .{ .Divide = try std.fmt.parseInt(u32, s[bracket_open + 2 .. bracket_close], 10) },
        'o' => .{ .Octal = undefined },
        'b' => .{ .Backspace = undefined },
        else => {
            if (std.mem.find(u8, s, "->")) |pos| {
                const from = s[bracket_open + 1];
                const to = s[pos + 2];
                return .{ .Replace = .{ .from = from, .to = to } };
            }

            return .{ .Append = s[bracket_open + 1] };
        },
    };
}

test "parse" {
    try std.testing.expectEqual(Instruction{ .Append = '9' }, parse("[9]"));
    try std.testing.expectEqual(Instruction{ .Multiply = 9 }, parse("[*9]"));
    try std.testing.expectEqual(Instruction{ .Divide = 9 }, parse("[/9]"));
    try std.testing.expectEqual(Instruction{ .Octal = undefined }, parse("[oct]"));
    try std.testing.expectEqual(Instruction{ .Backspace = undefined }, parse("[bksp]"));
    try std.testing.expectEqual(Instruction{ .Replace = .{ .from = '9', .to = '1' } }, parse("[9->1]"));
}

fn toOctal(out: []u8, dec: u32) ![]u8 {
    const len = std.fmt.printInt(out, dec, 8, .lower, .{});
    return out[0..len];
}

pub const Microwave = struct {
    val: u32,

    fn getDisplay(self: *Microwave, buf: []u8) usize {
        return std.fmt.printInt(buf, self.val, 10, .lower, .{});
    }

    pub fn input(self: *Microwave, btn: Instruction) !void {
        switch (btn) {
            .Append => self.val = self.val * 10 + (btn.Append - '0'),
            .Multiply => self.val *= btn.Multiply,
            .Divide => {
                if (self.val > 0) {
                    self.val /= btn.Divide;
                }
            },
            .Replace => {
                var b: [3]u8 = undefined;
                const l = self.getDisplay(&b);
                std.mem.replaceScalar(u8, &b, btn.Replace.from, btn.Replace.to);
                self.val = try std.fmt.parseInt(u32, b[0..l], 10);
            },
            .Octal => {
                // convert the u32 decimal value to octal then to a string,
                // then convert the string value back to u32.

                var b: [3]u8 = undefined;
                const oct = try toOctal(&b, self.val);

                self.val = try std.fmt.parseInt(u32, oct, 10);
            },
            .Backspace => {
                // convert u32 to its string representation,
                // delete the last character, convert back to u32
                if (self.val <= 0) {
                    return;
                }

                if (self.val < 10) {
                    self.val = 0;
                    return;
                }

                var b: [3]u8 = undefined;
                const l = self.getDisplay(&b);
                std.debug.print("display: {s}, backspaced = {s}\n", .{ b[0..l], b[0 .. l - 1] });
                self.val = try std.fmt.parseInt(u32, b[0 .. l - 1], 10);
            },
        }
    }
};

test "microwave" {
    const TestCase = struct {
        instructions: []const Instruction,
        expected: u32,
    };

    const test_cases = [_]TestCase{
        .{
            .instructions = &.{
                .{ .Append = '9' },
                .{ .Divide = 2 },
            },
            .expected = 4,
        },
        .{
            .instructions = &.{
                .{ .Append = '9' },
                .{ .Multiply = 9 },
                .{
                    .Replace = .{
                        .from = '1',
                        .to = '9',
                    },
                },
            },
            .expected = 89,
        },
        .{
            .instructions = &.{
                .{ .Append = '9' },
                .{ .Octal = undefined },
                .{ .Divide = 2 },
            },
            .expected = 5,
        },
        .{
            .instructions = &.{
                .{ .Append = '9' },
                .{ .Octal = undefined },
                .{ .Backspace = undefined },
            },
            .expected = 1,
        },
    };

    inline for (test_cases) |tc| {
        const buttons = tc.instructions;
        const expected = tc.expected;

        var tm: Microwave = .{ .val = 0 };
        inline for (buttons) |btn| {
            try tm.input(btn);
        }
        try std.testing.expectEqual(expected, tm.val);
    }
}
