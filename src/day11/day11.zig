const std = @import("std");

const Instruction = @import("./Instruction.zig");

pub fn part1(allocator: std.mem.Allocator, input: []const u8) !void {
    const res = try calcPart1(allocator, input);
    std.log.info("Day 11, part 1 result: {d}", .{res});
}

fn calcPart1(allocator: std.mem.Allocator, input: []const u8) !i64 {
    const instructions = try Instruction.initAll(allocator, input);
    defer allocator.free(instructions);

    var acc: i64 = 2026;
    for (instructions) |inst| {
        acc = inst.execute(acc);
    }
    return acc;
}

test "part 1" {
    const TEST_INPUT = @embedFile("./test-input.txt");
    const res = try calcPart1(std.testing.allocator, TEST_INPUT);
    try std.testing.expectEqual(3545, res);
}
