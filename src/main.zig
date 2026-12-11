const std = @import("std");

const day_01 = @import("day01/day01.zig");
const day_02 = @import("day02/day02.zig");
const day_03 = @import("day03/day03.zig");
const day_04 = @import("day04/day04.zig");
const day_05 = @import("day05/day05.zig");
const day_06 = @import("day06/day06.zig");
const day_07 = @import("day07/day07.zig");
const day_08 = @import("day08/day08.zig");
const day_09 = @import("day09/day09.zig");
const day_10 = @import("day10/day10.zig");
const day_11 = @import("day11/day11.zig");

const DayPart = packed struct(u64) {
    day: u32,
    part: u32,
};

pub fn main(init: std.process.Init) !void {
    const day_part = try get_day_part(init);

    std.log.info("Running day {d}, part {d}", .{ day_part.day, day_part.part });

    const input = try get_input(init);

    switch (day_part) {
        .{ .day = 1, .part = 1 } => {
            try day_01.part_1(input);
        },
        .{ .day = 1, .part = 2 } => {
            try day_01.part_2(input);
        },
        .{ .day = 2, .part = 1 } => {
            try day_02.part_1(init.gpa, input);
        },
        .{ .day = 2, .part = 2 } => {
            try day_02.part_2(init.gpa, input);
        },
        .{ .day = 3, .part = 1 } => {
            try day_03.part_1(init.gpa, input);
        },
        .{ .day = 3, .part = 2 } => {
            try day_03.part_2(init.gpa, input);
        },
        .{ .day = 4, .part = 1 } => {
            try day_04.part_1(init.gpa, input);
        },
        .{ .day = 4, .part = 2 } => {
            try day_04.part_2(init.gpa, input);
        },
        .{ .day = 5, .part = 1 } => {
            try day_05.part_1(init.gpa, input);
        },
        .{ .day = 5, .part = 2 } => {
            try day_05.part_2(init.gpa, input);
        },
        .{ .day = 6, .part = 1 } => {
            try day_06.part_1(init.gpa, input);
        },
        .{ .day = 6, .part = 2 } => {
            try day_06.part_2(init.gpa, input);
        },
        .{ .day = 7, .part = 1 } => {
            try day_07.part1(init.gpa, input);
        },
        .{ .day = 7, .part = 2 } => {
            try day_07.part2(init.gpa, input);
        },
        .{ .day = 8, .part = 1 } => {
            try day_08.part1(input);
        },
        .{ .day = 8, .part = 2 } => {
            try day_08.part2(input);
        },
        .{ .day = 9, .part = 1 } => {
            try day_09.part1(init.gpa, input);
        },
        .{ .day = 9, .part = 2 } => {
            try day_09.part2(init.gpa, input);
        },
        .{ .day = 10, .part = 1 } => {
            try day_10.part1(init.gpa, init.io, input);
        },
        .{ .day = 10, .part = 2 } => {
            try day_10.part2(init.gpa, init.io, input);
        },
        .{ .day = 11, .part = 1 } => {
            try day_11.part1(init.gpa, input);
        },
        .{ .day = 11, .part = 2 } => {
            try day_11.part2(init.gpa, input);
        },
        else => {
            std.log.err("No solution for day {d}, part {d}\n", .{ day_part.day, day_part.part });
            std.process.exit(1);
        },
    }
}

fn get_day_part(init: std.process.Init) std.process.Args.ToSliceError!DayPart {
    const args = try init.minimal.args.toSlice(init.gpa);
    defer init.gpa.free(args);

    const day = std.fmt.parseInt(u32, args[1], 10) catch {
        std.log.err("Failed to parse day from argument 1: {s}\n", .{args[1]});
        std.process.exit(1);
    };

    const part = std.fmt.parseInt(u32, args[2], 10) catch {
        std.log.err("Failed to parse part from argument 2: {s}\n", .{args[2]});
        std.process.exit(1);
    };

    return DayPart{ .day = day, .part = part };
}

fn get_input(init: std.process.Init) ![]u8 {
    var buffer: [8 * 1024]u8 = undefined;
    var reader: std.Io.File.Reader = .init(.stdin(), init.io, &buffer);

    const INPUT_SIZE = 1024 * 1024;
    const input = try init.arena.allocator().alloc(u8, INPUT_SIZE);

    const read = try reader.interface.readSliceShort(input);
    if (read == 0) {
        std.log.err("No input provided\n", .{});
        std.process.exit(1);
    } else if (read == INPUT_SIZE) {
        std.log.err("Input too large\n", .{});
        std.process.exit(1);
    }
    return input[0..read];
}

test "simple test" {
    const gpa = std.testing.allocator;
    var list: std.ArrayList(i32) = .empty;
    defer list.deinit(gpa); // Try commenting this out and see if zig detects the memory leak!
    try list.append(gpa, 42);
    try std.testing.expectEqual(@as(i32, 42), list.pop());
}
