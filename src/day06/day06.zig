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
