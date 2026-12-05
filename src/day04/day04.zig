const std = @import("std");

const InstructionIterator = @import("./InstructionIterator.zig");

pub fn part_1(allocator: std.mem.Allocator, input: []const u8) !void {
    const res = try calc_part_1(allocator, input);
    std.log.info("Day 4, part 1 result: {d}", .{res});
}

fn calc_part_1(allocator: std.mem.Allocator, input: []const u8) !usize {
    var lines_iter = parse_input_part_1(input);
    var total: usize = 0;
    while (lines_iter.next()) |line| {
        total += try find_shortest_instruction(allocator, line);
    }
    return total;
}

pub fn part_2(allocator: std.mem.Allocator, input: []const u8) !void {
    const res = try calc_part_2(allocator, input);
    std.log.info("Day 4, part 2 result: {d}", .{res});
}

fn calc_part_2(allocator: std.mem.Allocator, input: []const u8) !usize {
    const line_buffer = try allocator.alloc(u8, input.len);
    defer allocator.free(line_buffer);

    const line = parse_input_part_2(input, line_buffer);

    return try find_shortest_instruction(allocator, line);
}

fn find_shortest_instruction(allocator: std.mem.Allocator, line: []const u8) !usize {
    return for (1..line.len) |len| {
        var instruction_iter: InstructionIterator = try .init(allocator, line, len);
        defer instruction_iter.deinit(allocator);

        var patternChar: *u8 = undefined;
        for (line) |char| {
            patternChar = instruction_iter.next();
            if (char == '?') continue;
            if (patternChar.* == '?') {
                patternChar.* = char;
                continue;
            }
            if (patternChar.* != char) break;
        } else return len;
    } else line.len;
}

fn parse_input_part_1(input: []const u8) std.mem.SplitIterator(u8, .scalar) {
    const trimmed = std.mem.trim(u8, input, " \t\n\r");
    return std.mem.splitScalar(u8, trimmed, '\n');
}

fn parse_input_part_2(input: []const u8, line_buffer: []u8) []const u8 {
    var lines_iter = parse_input_part_1(input);

    var len: usize = 0;
    while (lines_iter.next()) |line| {
        const new_len = len + line.len;
        @memcpy(line_buffer[len..new_len], line);
        len = new_len;
    }
    return line_buffer[0..len];
}

test "finds the shortest instruction for a single repeated char" {
    try std.testing.expectEqual(1, try find_shortest_instruction(std.testing.allocator, "rrr"));
}

test "finds the shortest instruction for repeated wildcards" {
    try std.testing.expectEqual(1, try find_shortest_instruction(std.testing.allocator, "???"));
}

test "finds the shortest instruction for mixed chars and wildcards" {
    try std.testing.expectEqual(1, try find_shortest_instruction(std.testing.allocator, "r??"));
    try std.testing.expectEqual(1, try find_shortest_instruction(std.testing.allocator, "??r"));
}

test "finds a 2-length instruction when starting with a wildcard" {
    try std.testing.expectEqual(2, try find_shortest_instruction(std.testing.allocator, "?rv"));
}

test "finds a longer instruction with wildcards" {
    try std.testing.expectEqual(5, try find_shortest_instruction(std.testing.allocator, "o??v???y"));
}

test "part 1" {
    const allocator = std.testing.allocator;
    const input: []const u8 =
        \\rgbrgbrgbr
        \\?rv
        \\o??v???y
        \\??bg?v??
        \\??b?????
        \\???
    ;
    try std.testing.expectEqual(16, try calc_part_1(allocator, input));
}

test "part 2" {
    const allocator = std.testing.allocator;
    const input: []const u8 =
        \\rro??
        \\?g
        \\?g???
        \\??r?????
        \\??g?
        \\??
        \\yy?v?o
        \\???v
        \\b?g??
        \\?y??v?or
        \\????r?o
        \\??
        \\?????
        \\?r??v?r
    ;
    try std.testing.expectEqual(16, try calc_part_2(allocator, input));
}
