const std = @import("std");

const instructions = @import("./instructions.zig");
const Coord = instructions.Coord;
const Locations = instructions.Locations;
const Instruction = instructions.Instruction;

pub fn part1(allocator: std.mem.Allocator, input: []const u8) !void {
    const res = try calcPart1(allocator, input);
    std.log.info("Day 7, part 1 result: {d},{d}", .{ res[0], res[1] });
}

fn calcPart1(allocator: std.mem.Allocator, input: []const u8) !Coord {
    var locations: Locations = try Instruction.parseInput(allocator, input);
    defer locations.deinit();

    return locations.getPtr(instructions.parseLabel("SHOVEL")).?.getCoord(&locations);
}

pub fn part2(allocator: std.mem.Allocator, input: []const u8) !void {
    const res = try calcPart2(allocator, input);
    std.log.info("Day 7, part 2 result: {d},{d}", .{ res[0], res[1] });
}

fn calcPart2(allocator: std.mem.Allocator, input: []const u8) ![2]i64 {
    var locations: Locations = try Instruction.parseInput(allocator, input);
    defer locations.deinit();

    return try instructions.solve(allocator, &locations);
}

test "part 1" {
    const TEST_INPUT =
        \\A is at 10606,13707
        \\B is +17,-161 from A
        \\C is -91,+60 from D
        \\E is at 10379,13888
        \\G is +0,-0 from H
        \\SHOVEL is between F and C
        \\F is at 9960,13817
        \\D is between E and B
    ;
    const res = try calcPart1(std.testing.allocator, TEST_INPUT);
    try std.testing.expectEqual(Coord{ 10185, 13797 }, res);
}
