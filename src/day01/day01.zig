const std = @import("std");

const Count = struct {
    id: usize,
    count: usize,
};

pub fn part_1(input: []const u8) !void {
    const res = try calc_part_1(input);
    std.log.info("Day 1, part 1 result: {d}", .{res});
}

fn calc_part_1(input: []const u8) !usize {
    const counts = try get_counts(input);

    var largest = [_]Count{.{ .id = 0, .count = 0 }} ** 3;
    for (0..counts.len) |id| {
        const count = counts[id];
        if (count > largest[0].count) {
            largest[2] = largest[1];
            largest[1] = largest[0];
            largest[0] = .{ .id = id, .count = count };
        } else if (count > largest[1].count) {
            largest[2] = largest[1];
            largest[1] = .{ .id = id, .count = count };
        } else if (count > largest[2].count) {
            largest[2] = .{ .id = id, .count = count };
        }
    }

    return largest[0].id * largest[1].id * largest[2].id;
}

pub fn part_2(input: []const u8) !void {
    const res = try calc_part_2(input);
    std.log.info("Day 1, part 2 result: {d}", .{res});
}

fn calc_part_2(input: []const u8) !usize {
    const counts = try get_counts(input);

    var smallest = [_]Count{.{ .id = 0, .count = std.math.maxInt(usize) }} ** 3;
    for (0..counts.len) |id| {
        const count = counts[id];
        if (count == 0) continue;
        if (count < smallest[0].count) {
            smallest[2] = smallest[1];
            smallest[1] = smallest[0];
            smallest[0] = .{ .id = id, .count = count };
        } else if (count < smallest[1].count) {
            smallest[2] = smallest[1];
            smallest[1] = .{ .id = id, .count = count };
        } else if (count < smallest[2].count) {
            smallest[2] = .{ .id = id, .count = count };
        }
    }

    return smallest[0].id * smallest[1].id * smallest[2].id;
}

fn get_counts(input: []const u8) ![1000]usize {
    const trimmed = std.mem.trim(u8, input, " \t\n\r");
    var line_iter = std.mem.splitSequence(u8, trimmed, "\n");

    var counts = [_]usize{0} ** 1000;
    while (line_iter.next()) |line| {
        const id = try std.fmt.parseInt(usize, line, 10);
        counts[id] += 1;
    }
    return counts;
}

const TEST_INPUT =
    \\57
    \\57
    \\55
    \\57
    \\76
    \\78
    \\57
    \\45
    \\43
    \\78
    \\43
    \\76
    \\43
    \\78
    \\57
    \\45
    \\57
    \\76
    \\43
    \\43
    \\76
;

test "part_1" {
    const res = try calc_part_1(TEST_INPUT);
    try std.testing.expectEqual(186276, res);
}

test "part_2" {
    const res = try calc_part_2(TEST_INPUT);
    try std.testing.expectEqual(193050, res);
}
