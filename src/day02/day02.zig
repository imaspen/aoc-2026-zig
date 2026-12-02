const std = @import("std");

pub fn part_1(allocator: std.mem.Allocator, input: []const u8) !void {
    const res = try calc_part_1(allocator, input);
    std.log.info("Day 2, part 1 result: {d}", .{res});
}

fn calc_part_1(allocator: std.mem.Allocator, input: []const u8) !usize {
    const instructions = try parse_input(allocator, input);
    defer allocator.free(instructions);
    return calc_distance(instructions);
}

pub fn part_2(allocator: std.mem.Allocator, input: []const u8) !void {
    const res = try calc_part_2(allocator, input);
    std.log.info("Day 2, part 2 result: {d}", .{res});
}

fn calc_part_2(allocator: std.mem.Allocator, input: []const u8) !usize {
    const instructions = try parse_input(allocator, input);
    defer allocator.free(instructions);
    std.mem.sortUnstable(i8, instructions, {}, instruction_less_than);
    return calc_distance(instructions);
}

fn instruction_less_than(_: void, a: i8, b: i8) bool {
    const INSTRUCTION_ORDER = comptime [_]i8{ 0, 5, 4, 3, 2, 1 };
    return INSTRUCTION_ORDER[@intCast(a)] < INSTRUCTION_ORDER[@intCast(b)];
}

fn calc_distance(instructions: []const i8) usize {
    var pos: i8 = 0;
    var steps: usize = 0;

    for (instructions) |instruction| {
        if (pos >= instruction) {
            pos -= 6;
        }
        steps += @intCast(instruction - pos);
        pos = instruction;
    }

    return steps;
}

const Day02ParseError = error{
    UnexpectedChar,
};

fn parse_input(allocator: std.mem.Allocator, input: []const u8) ![]i8 {
    const trimmed = std.mem.trim(u8, input, " \t\n\r");
    const output: []i8 = try allocator.alloc(i8, trimmed.len);
    errdefer allocator.free(output);

    for (0..trimmed.len) |i| {
        output[i] = switch (trimmed[i]) {
            'r' => 0,
            'o' => 1,
            'y' => 2,
            'g' => 3,
            'b' => 4,
            'v' => 5,
            else => return Day02ParseError.UnexpectedChar,
        };
    }

    return output;
}

test "part 1" {
    const allocator = std.testing.allocator;
    try std.testing.expectEqual(16, calc_part_1(allocator, "obbvb"));
    try std.testing.expectEqual(11, calc_part_1(allocator, "roygbv"));
    try std.testing.expectEqual(30, calc_part_1(allocator, "vbgyor"));
    try std.testing.expectEqual(35, calc_part_1(allocator, "vvvvvv"));
}

test "part 2" {
    const allocator = std.testing.allocator;
    try std.testing.expectEqual(32, calc_part_2(allocator, "rybryb"));
    try std.testing.expectEqual(33, calc_part_2(allocator, "vrvbvg"));
    try std.testing.expectEqual(55, calc_part_2(allocator, "groovyyoyo"));
    try std.testing.expectEqual(103, calc_part_2(allocator, "roygbvroygbvroygbv"));
}
