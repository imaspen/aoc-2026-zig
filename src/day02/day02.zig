const std = @import("std");

pub fn part_1(allocator: std.mem.Allocator, input: []const u8) !void {
    const res = try calc_part_1(allocator, input);
    std.log.info("Day 2, part 1 result: {d}", .{res});
}

fn calc_part_1(allocator: std.mem.Allocator, input: []const u8) !usize {
    const instructions = try parse_input(allocator, input);
    defer allocator.free(instructions);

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

test "part_1" {
    const allocator = std.testing.allocator;
    try std.testing.expectEqual(16, calc_part_1(allocator, "obbvb"));
    try std.testing.expectEqual(11, calc_part_1(allocator, "roygbv"));
    try std.testing.expectEqual(30, calc_part_1(allocator, "vbgyor"));
    try std.testing.expectEqual(35, calc_part_1(allocator, "vvvvvv"));
}
