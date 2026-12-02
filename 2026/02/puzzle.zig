const std = @import("std");
const print = std.debug.print;

const program = "ryoogvrrgrygvryorrvvyvrogrovvvvvooooggyoorvyrygvyyooggrroororyrorrryooyyvvrovgvyogyvvrvoyorvvrygoryorogoyoyvoogrrrrgyrrorogrovorvoorvoooyggoyrrorovgorgvyyrooyrovyvgggyyooggorrrooorryvyyororrryovrooyrorvooogvyvorygvryyyrrygyrvorogrogorooogvyvyoryvvvryyrvoovvoyrrgrryyyoorrooyoryovoogryvoyrrorgyvoyvoogovoyvroooyyrooyyrrooooryyyvoyryorrgrrrryrrroorgrorryyrovorvgroogogovvovoyogyoyvyvrovgyyovyoogorovovorrogyorrogrvryrvogvyyrgvgrrvgvggoyryrovyroovrroyorgooovroyvgggrrvvvrggorvygogovygrrgogroyygooooyvvggyovorgyovrryrgrrroooyrggovroroorrooyrororrvgogoogyrgoovyrorogroovovoogorgyyyrvooyrgrogooyrvgrvyvrvorogoroogyrroyvrovyoyvyoryorvooorgorvgroryoorvgogyvogrovvovoyovooyoovroyyorrorrrrororvrorrrvoooooyyrrrrvrvrrgrvroovgvrovgooyvoororoovgrvyrgrgryyyvvvrovyoooogroooyvoorrygryrvrrvgvvvryrgorgrooogoyoyoovvyrogygyrvrvrygorogroovovorvyoovgrvgogovryvoogoyogovvrogorroorvyrrvggggogyvvyvvoorrorrvooovyvogggggyyroorgoovrvrvorrryvoooyrrgorovyrvgyyooyrooyrvgvyyyrorvvoryroryrgooooororyyroooyoryryrroyoryyg";
const waypoints = "roygbv";

fn countDistance(path: []const u8) u32 {
    var pos: usize = 0;
    var travel: usize = 0;

    for (path) |waypoint| {
        const index: usize = std.mem.findScalar(u8, waypoints, waypoint).?;
        print("from '{c}' (idx {d}) to '{c}' (idx {d})\n", .{ waypoints[pos], pos, waypoint, index });

        if (index > pos) {
            const distance = index - pos;
            travel += distance;
            print("  {c} is {d} in front of us. ", .{ waypoint, distance });
        } else if (index <= pos) {
            const to_end = 6 - pos;
            const distance = to_end + index;
            print("  {c} is {d} behind us.", .{ waypoint, distance });
            travel += distance;
        }

        print("  travel = {d}\n", .{travel});
        pos = index;
    }

    return @intCast(travel);
}

test "roygbv" {
    try std.testing.expectEqual(11, countDistance("roygbv"));
}

test "vbgyor" {
    try std.testing.expectEqual(30, countDistance("vbgyor"));
}

test "vvvvvv" {
    try std.testing.expectEqual(35, countDistance("vvvvvv"));
}

pub fn main() !void {
    print("travel = {d}", .{countDistance(program)});
}
