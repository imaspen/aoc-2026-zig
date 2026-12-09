const std = @import("std");

const Mainboard = @import("./Mainboard.zig");

pub fn part1(allocator: std.mem.Allocator, input: []const u8) !void {
    const res = try calcPart1(allocator, input);
    std.log.info("Day 9, part 1 result: {d}", .{res});
}

fn calcPart1(allocator: std.mem.Allocator, input: []const u8) !usize {
    var mainboard: Mainboard = try Mainboard.initFromString(allocator, input);
    defer mainboard.deinit(allocator);
    mainboard.resolveCells();
    return mainboard.printBoard();
}

test "part 1" {
    const TEST_INPUT =
        \\..........
        \\.|.F..|...
        \\..|....-..
        \\...L.F-..J
        \\L...#...-.
        \\.....-...|
        \\..7#L..|..
        \\|.........
        \\..||..-.-.
        \\..........
    ;
    const res = try calcPart1(std.testing.allocator, TEST_INPUT);
    try std.testing.expectEqual(1853455, res);
}
