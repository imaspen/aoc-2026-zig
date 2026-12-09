const std = @import("std");

pub fn part1(input: []const u8) !void {
    const res = try calcPart1(input);
    std.log.info("Day 8, part 1 result: {s}", .{res});
}

fn calcPart1(input: []const u8) ![16:0]u8 {
    const params = try Params.fromInput(input);
    return params.password();
}

pub fn part2(input: []const u8) !void {
    const res = try calcPart2(input);
    std.log.info("Day 8, part 2 result: {s}", .{res});
}

fn calcPart2(input: []const u8) ![16:0]u8 {
    var params = try Params.fromInput(input);
    params.start += 100_000_000_000_000;
    return params.password();
}

const Params = struct {
    seed: []const u8,
    start: usize,
    length: usize,

    const Self = @This();

    fn lengthOfStep(self: *const Self, step_n: usize) usize {
        return self.seed.len + step_n * (step_n + 1) / 2;
    }

    /// char_n: the 1-INDEXED position of the character in the overall sequence
    fn stepOf(self: *const Self, char_n: usize) usize {
        if (char_n <= self.seed.len) return 0;
        const to_root: f32 = @floatFromInt(8 * (char_n - self.seed.len) + 1);
        return @ceil((@sqrt(to_root) - 1.0) / 2.0);
    }

    fn charAt(self: *const Self, char_n: usize) u8 {
        std.debug.assert(char_n > 0);
        const step = self.stepOf(char_n);
        if (step == 0) return self.seed[char_n - 1];

        const step_end = self.lengthOfStep(step);
        const step_pos = step_end - char_n;
        const prev_char_n = step + step_pos;
        return self.charAt(prev_char_n);
    }

    fn password(self: *const Self) [16:0]u8 {
        var output: [16:0]u8 = .{0} ** 16;
        for (0..self.length) |i| {
            output[i] = self.charAt(self.start + i);
        }
        return output;
    }

    fn fromInput(input: []const u8) !Self {
        const trimmed = std.mem.trim(u8, input, " \t\n\r");
        var lines_it = std.mem.splitScalar(u8, trimmed, '\n');

        const seed_line = lines_it.next().?;
        const seed_split = std.mem.find(u8, seed_line, ": ").?;
        const seed = seed_line[seed_split + 2 ..];

        const start_line = lines_it.next().?;
        const start_split = std.mem.find(u8, start_line, ": ").?;
        const start = try std.fmt.parseInt(usize, start_line[start_split + 2 ..], 10);

        const length_line = lines_it.next().?;
        const length_split = std.mem.find(u8, length_line, ": ").?;
        const length = try std.fmt.parseInt(usize, length_line[length_split + 2 ..], 10);

        return .{
            .seed = seed,
            .start = start,
            .length = length,
        };
    }
};

test "stepOf" {
    const TEST_INPUT =
        \\Seed: abcde
        \\Password start: 60
        \\Password length: 8
    ;
    const params = try Params.fromInput(TEST_INPUT);
    try std.testing.expectEqual(3, params.stepOf(9));
}

test "part 1" {
    const TEST_INPUT =
        \\Seed: abcde
        \\Password start: 60
        \\Password length: 8
    ;
    const res = try calcPart1(TEST_INPUT);
    const str = std.mem.trimEnd(u8, &res, "\x00");
    try std.testing.expectEqualStrings("dceacbed", str);
}

test "part 2" {
    const TEST_INPUT =
        \\Seed: abcde
        \\Password start: 60
        \\Password length: 8
    ;
    const res = try calcPart2(TEST_INPUT);
    const str = std.mem.trimEnd(u8, &res, "\x00");
    try std.testing.expectEqualStrings("edebcaac", str);
}
