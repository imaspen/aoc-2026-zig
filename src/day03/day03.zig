const std = @import("std");

pub fn part_1(allocator: std.mem.Allocator, input: []const u8) !void {
    const res = try calc_part_1(allocator, input);
    std.log.info("Day 3, part 1 result: {d}", .{res});
}

fn calc_part_1(allocator: std.mem.Allocator, input: []const u8) !usize {
    var grid = try Grid.init(allocator, input);
    defer grid.deinit(allocator);
    return try grid.get_squares();
}

const Point = struct {
    x: usize,
    y: usize,

    fn init(x: usize, y: usize) @This() {
        return .{
            .x = x,
            .y = y,
        };
    }

    fn add(self: *const Point, other: *const Point) Point {
        return .{
            .x = self.x + other.x,
            .y = self.y + other.y,
        };
    }
};

const Grid = struct {
    data: []const bool,
    trees: std.ArrayList(Point),
    width: usize,
    height: usize,

    fn init(allocator: std.mem.Allocator, input: []const u8) !@This() {
        const trimmed = std.mem.trim(u8, input, " \t\n\r");
        var lines = std.mem.splitScalar(u8, trimmed, '\n');

        const width = (lines.peek() orelse return error.EmptyInput).len;
        const height = (trimmed.len + 1) / (width + 1);

        const data = try allocator.alloc(bool, width * height);
        errdefer allocator.free(data);
        var trees: std.ArrayList(Point) = try .initCapacity(allocator, data.len);
        errdefer trees.deinit(allocator);

        var y: usize = 0;
        while (lines.next()) |line| {
            std.debug.assert(y < height);
            for (0..line.len) |x| {
                std.debug.assert(x < width);
                const c = line[x];
                const idx = y * width + x;
                if (c == '#') {
                    data[idx] = true;
                    trees.appendAssumeCapacity(.init(x, y));
                } else if (c == '.') {
                    data[idx] = false;
                } else {
                    return error.InvalidCharacter;
                }
            }
            y += 1;
        }
        std.debug.assert(y == height);

        return .{
            .data = data,
            .trees = trees,
            .width = width,
            .height = (trimmed.len + 1) / (width + 1),
        };
    }

    fn deinit(self: *Grid, allocator: std.mem.Allocator) void {
        allocator.free(self.data);
        self.trees.deinit(allocator);
    }

    fn at_point(self: *const Grid, point: Point) !bool {
        if (point.x >= self.width or point.y >= self.height) {
            return error.OutOfBounds;
        }
        return self.data[point.y * self.width + point.x];
    }

    fn get_squares(self: *const Grid) !usize {
        var count: usize = 0;
        for (self.trees.items) |tree| {
            const x = tree.x;
            const y = tree.y;
            for (x + 1..self.width) |x2| {
                if (!try self.at_point(.init(x2, y))) {
                    continue;
                }
                const width = x2 - x;
                if (self.at_point(.init(x, y + width)) catch false and self.at_point(.init(x2, y + width)) catch false) {
                    count += 1;
                }
            }
        }
        return count;
    }
};

const TestCase = struct {
    input: []const u8,
    expected: usize,
};

const test_cases = [_]TestCase{
    TestCase{
        .input =
        \\#...#
        \\.....
        \\.....
        \\.....
        \\#...#
        ,
        .expected = 1,
    },
    TestCase{
        .input =
        \\.#..#
        \\.....
        \\.....
        \\.#..#
        \\.....
        ,
        .expected = 1,
    },
    TestCase{
        .input =
        \\.....
        \\.....
        \\.##..
        \\.##..
        \\.....
        ,
        .expected = 1,
    },
    TestCase{
        .input =
        \\#.###
        \\.##.#
        \\##.##
        \\.#.#.
        \\.##.#
        ,
        .expected = 1,
    },
    TestCase{
        .input =
        \\#..#
        \\.##.
        \\.##.
        \\#..#
        ,
        .expected = 2,
    },
    TestCase{
        .input =
        \\#...#
        \\.....
        \\..#.#
        \\.....
        \\#.#.#
        ,
        .expected = 2,
    },
    TestCase{
        .input =
        \\#...#..
        \\.......
        \\..#...#
        \\.......
        \\#...#..
        \\.......
        \\..#...#
        ,
        .expected = 2,
    },
    TestCase{
        .input =
        \\ .##..
        \\.##.#
        \\.....
        \\#.##.
        \\..##.
        ,
        .expected = 2,
    },
    TestCase{
        .input =
        \\#.#.#
        \\.....
        \\#.#.#
        \\.....
        \\#.#.#
        ,
        .expected = 5,
    },
    TestCase{
        .input =
        \\#####
        \\#####
        \\#####
        \\#####
        \\#####
        ,
        .expected = 30,
    },
};

test "part 1" {
    const allocator = std.testing.allocator;
    for (test_cases) |tc| {
        const res = try calc_part_1(allocator, tc.input);
        try std.testing.expectEqual(tc.expected, res);
    }
}
