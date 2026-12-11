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

pub fn part2(allocator: std.mem.Allocator, input: []const u8) !void {
    const res = try calcPart2(allocator, input);
    std.log.info("Day 11, part 2 result: {d}", .{res});
}

fn calcPart2(allocator: std.mem.Allocator, input: []const u8) !i64 {
    const instructions = try Instruction.initAll(allocator, input);
    defer allocator.free(instructions);

    var ranges = Instruction.Ranges.init(allocator);
    defer ranges.deinit();
    try ranges.append(.{ .min = 2026, .max = 2026 });

    var new_ranges = Instruction.Ranges.init(allocator);
    defer new_ranges.deinit();

    var inst_it = std.mem.reverseIterator(instructions);
    while (inst_it.next()) |inst| {
        try inst.reverse(&ranges, &new_ranges);
        std.mem.swap(Instruction.Ranges, &ranges, &new_ranges);
        ranges.reduce();
        new_ranges.entries.clearRetainingCapacity();
    }

    return ranges.len();
}

test "part 1" {
    const TEST_INPUT = @embedFile("./test-input.txt");
    const res = try calcPart1(std.testing.allocator, TEST_INPUT);
    try std.testing.expectEqual(3545, res);
}

test "part 2" {
    const TEST_INPUT = @embedFile("./test-input.txt");
    const res = try calcPart2(std.testing.allocator, TEST_INPUT);
    try std.testing.expectEqual(40, res);
}
