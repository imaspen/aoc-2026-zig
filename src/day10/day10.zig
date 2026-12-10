const std = @import("std");

const Map = @import("./Map.zig");

pub fn part1(allocator: std.mem.Allocator, io: std.Io, input: []const u8) !void {
    const res = try calcPart1(allocator, io, input);
    std.log.info("Day 10, part 1 result: {d}", .{res});
}

fn calcPart1(allocator: std.mem.Allocator, io: std.Io, input: []const u8) !usize {
    const maps = try Map.initAll(allocator, input);
    defer allocator.free(maps);
    defer for (maps) |*map| map.deinit(allocator);

    return try Map.solveAll(maps, allocator, io);
}

test "part 1" {
    const TEST_INPUT = @embedFile("./test-input.txt");
    const res = try calcPart1(std.testing.allocator, std.testing.io, TEST_INPUT);
    try std.testing.expectEqual(48384, res);
}
