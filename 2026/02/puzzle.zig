const std = @import("std");
const print = std.debug.print;

const program = "ryoogvrrgrygvryorrvvyvrogrovvvvvooooggyoorvyrygvyyooggrroororyrorrryooyyvvrovgvyogyvvrvoyorvvrygoryorogoyoyvoogrrrrgyrrorogrovorvoorvoooyggoyrrorovgorgvyyrooyrovyvgggyyooggorrrooorryvyyororrryovrooyrorvooogvyvorygvryyyrrygyrvorogrogorooogvyvyoryvvvryyrvoovvoyrrgrryyyoorrooyoryovoogryvoyrrorgyvoyvoogovoyvroooyyrooyyrrooooryyyvoyryorrgrrrryrrroorgrorryyrovorvgroogogovvovoyogyoyvyvrovgyyovyoogorovovorrogyorrogrvryrvogvyyrgvgrrvgvggoyryrovyroovrroyorgooovroyvgggrrvvvrggorvygogovygrrgogroyygooooyvvggyovorgyovrryrgrrroooyrggovroroorrooyrororrvgogoogyrgoovyrorogroovovoogorgyyyrvooyrgrogooyrvgrvyvrvorogoroogyrroyvrovyoyvyoryorvooorgorvgroryoorvgogyvogrovvovoyovooyoovroyyorrorrrrororvrorrrvoooooyyrrrrvrvrrgrvroovgvrovgooyvoororoovgrvyrgrgryyyvvvrovyoooogroooyvoorrygryrvrrvgvvvryrgorgrooogoyoyoovvyrogygyrvrvrygorogroovovorvyoovgrvgogovryvoogoyogovvrogorroorvyrrvggggogyvvyvvoorrorrvooovyvogggggyyroorgoovrvrvorrryvoooyrrgorovyrvgyyooyrooyrvgvyyyrorvvoryroryrgooooororyyroooyoryryrroyoryyg";
const waypoints = "roygbv";

fn getDistance(from: u8, to: u8) usize {
    const from_idx = std.mem.findScalar(u8, waypoints, from).?;
    const to_idx = std.mem.findScalar(u8, waypoints, to).?;

    if (to_idx > from_idx) {
        return to_idx - from_idx;
    } else {
        const to_end = waypoints.len - from_idx;
        return to_end + to_idx;
    }
}

test "distance" {
    try std.testing.expectEqual(6, getDistance('r', 'r'));
    try std.testing.expectEqual(1, getDistance('r', 'o'));
    try std.testing.expectEqual(1, getDistance('v', 'r'));
}

fn countDistance(path: []const u8) u32 {
    var pos: u8 = 'r';
    var travel: usize = 0;

    for (path) |waypoint| {
        // const index: usize = std.mem.findScalar(u8, waypoints, waypoint).?;
        // print("from '{c}' (idx {d}) to '{c}' (idx {d})\n", .{ waypoints[pos], pos, waypoint, index });
        const distance = getDistance(pos, waypoint);
        travel += distance;
        // if (index > pos) {
        //     const distance = index - pos;
        //     travel += distance;
        //     print("  {c} is {d} in front of us. ", .{ waypoint, distance });
        // } else if (index <= pos) {
        //     const to_end = 6 - pos;
        //     const distance = to_end + index;
        //     print("  {c} is {d} behind us.", .{ waypoint, distance });
        //     travel += distance;
        // }
        // print("  travel = {d}\n", .{travel});
        pos = waypoint;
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

fn rearrangeLongest(path: []const u8, allocator: std.mem.Allocator) ![]u8 {
    // starting at red, pick from `path` the next furthest item.
    var available: []u8 = try allocator.dupe(u8, path);
    var new_path: []u8 = try allocator.alloc(u8, path.len);
    var pos: u8 = 'r';

    for (0..path.len) |i| {
        var furthest_distance: usize = 0;
        var used: usize = undefined;

        scan: for (available, 0..) |p, n| {
            if (p == 0) {
                continue :scan;
            }

            const distance = getDistance(pos, p);
            if (distance > furthest_distance) {
                furthest_distance = distance;
                used = n;
            }
        }

        const furthest = available[used];
        new_path[i] = furthest;
        available[used] = 0;
        pos = furthest;
    }

    return new_path;
}

test "rearrange01" {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const alloc = arena.allocator();

    const v1 = try rearrangeLongest("vrvbvg", alloc);
    try std.testing.expectEqualStrings("rvvvbg", v1);

    const v2 = try rearrangeLongest("groovyyoyo", alloc);
    try std.testing.expectEqual(55, countDistance(v2));

    const v3 = try rearrangeLongest("roygbvroygbvroygbv", alloc);
    try std.testing.expectEqual(103, countDistance(v3));
}

pub fn main() !void {
    // part 1
    print("travel = {d}\n", .{countDistance(program)});

    // part 2
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const alloc = arena.allocator();

    const longest = try rearrangeLongest(program, alloc);
    print("longest = {d}\n", .{countDistance(longest)});
}
