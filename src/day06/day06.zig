const std = @import("std");

const light = @import("./light.zig");
const Connections = light.Connections;

pub fn part_1(allocator: std.mem.Allocator, input: []const u8) !void {
    const res = try calc_part_1(allocator, input);
    std.log.info("Day 6, part 1 result: {d}", .{res});
}

fn calc_part_1(allocator: std.mem.Allocator, input: []const u8) !usize {
    var connections: Connections = try .init(allocator, input);
    defer connections.deinit(allocator);

    return try connections.find_center(allocator) + 1;
}

pub fn part_2(allocator: std.mem.Allocator, input: []const u8) !void {
    const res = try calc_part_2(allocator, input, .{ .{ 47, 30 }, .{ 29, 59 }, .{ 56, 35 } }, 2026);
    std.log.info("Day 6, part 2 result: {d},{d}", .{ res[0], res[1] });
}

const Coord = [2]isize;

fn calc_part_2(allocator: std.mem.Allocator, input: []const u8, targets: [3]Coord, coord_of: usize) !Coord {
    var connections: Connections = try .init(allocator, input);
    defer connections.deinit(allocator);

    var grid = try connections.make_grid(allocator);
    defer grid.deinit(allocator);

    // this is crap but i'm sleepy so sod it
    const offset: Coord = rotate: for (0..16) |r| {
        grid.rotation = @intCast(r);
        const target_actual = grid.find_point(0).?;
        const actual_x: isize = @intCast(target_actual[0]);
        const actual_y: isize = @intCast(target_actual[1]);
        const offset_x: isize = targets[0][0] - actual_x;
        const offset_y: isize = targets[0][1] - actual_y;
        for (targets[1..3], 1..) |other, j| {
            const other_actual = grid.find_point(j).?;
            const other_x: isize = @intCast(other_actual[0]);
            const other_y: isize = @intCast(other_actual[1]);
            if (other_x + offset_x != other[0]) continue :rotate;
            if (other_y + offset_y != other[1]) continue :rotate;
        }
        break .{ offset_x, offset_y };
    } else unreachable;

    const found = grid.find_point(coord_of - 1) orelse unreachable;
    const found_x: isize = @intCast(found[0]);
    const found_y: isize = @intCast(found[1]);
    const final_x = found_x + offset[0];
    const final_y = found_y + offset[1];

    return .{ final_x, final_y };
}

test "part_1" {
    const test_input =
        \\7-8
        \\6-9,8
        \\1-4,6
        \\5-7,6,2
        \\9-2,4
        \\3-1
        \\8-3
    ;
    try std.testing.expectEqual(6, try calc_part_1(std.testing.allocator, test_input));
}

test "part_2" {
    const test_input =
        \\7-8
        \\6-9,8
        \\1-4,6
        \\5-7,6,2
        \\9-2,4
        \\3-1
        \\8-3
    ;
    try std.testing.expectEqual(.{ 12, 22 }, try calc_part_2(std.testing.allocator, test_input, .{ .{ 11, 20 }, .{ 10, 22 }, .{ 12, 20 } }, 7));
}
