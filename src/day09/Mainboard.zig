const std = @import("std");

const Self = @This();

const Cell = enum(u8) {
    obstruction = '#',
    damaged = '.',
    vertical = '|',
    horizontal = '-',
    leftUp = 'J',
    rightUp = 'L',
    leftDown = '7',
    rightDown = 'F',
    _,

    fn down(self: Cell) ?bool {
        if (self == .damaged) return null;
        return self == .vertical or self == .leftDown or self == .rightDown;
    }
    fn up(self: Cell) ?bool {
        if (self == .damaged) return null;
        return self == .vertical or self == .leftUp or self == .rightUp;
    }
    fn left(self: Cell) ?bool {
        if (self == .damaged) return null;
        return self == .horizontal or self == .leftUp or self == .leftDown;
    }
    fn right(self: Cell) ?bool {
        if (self == .damaged) return null;
        return self == .horizontal or self == .rightUp or self == .rightDown;
    }

    fn basePrintTime(self: Cell) usize {
        return switch (self) {
            .damaged, .obstruction, _ => 0,
            .vertical => 2,
            .horizontal => 3,
            .rightDown => 5,
            .leftDown => 7,
            .rightUp => 11,
            .leftUp => 13,
        };
    }
};

edge_len: usize,
grid: []Cell,

pub fn initFromString(allocator: std.mem.Allocator, input: []const u8) !Self {
    const trimmed = std.mem.trim(u8, input, " \t\r\n");
    var lines_it = std.mem.splitScalar(u8, trimmed, '\n');
    const edge_len = lines_it.peek().?.len;
    var grid = try allocator.alloc(Cell, edge_len * edge_len);
    var y: usize = 0;
    while (lines_it.next()) |line| : (y += 1) {
        const grid_line = grid[y * edge_len .. (y + 1) * edge_len];
        const cells: []const Cell = @ptrCast(line);
        @memcpy(grid_line, cells);
    }
    std.debug.assert(y == edge_len);
    return .{
        .edge_len = edge_len,
        .grid = grid,
    };
}

pub fn deinit(self: *Self, allocator: std.mem.Allocator) void {
    allocator.free(self.grid);
}

pub fn resolveCells(self: *Self) void {
    while (true) {
        var changed = false;

        for (0..self.edge_len) |y| {
            for (0..self.edge_len) |x| {
                const cell = self.getCell(x, y).?;
                if (cell != .damaged) continue;
                if (self.connections(x, y).connection()) |conn| {
                    self.setCell(x, y, conn);
                    changed = true;
                }
            }
        }

        if (!changed) break;
    }
}

pub fn resolveCellsAdvanced(self: *Self) void {
    while (true) {
        var changed = false;

        for (0..self.edge_len) |y| {
            for (0..self.edge_len) |x| {
                const cell = self.getCell(x, y).?;
                if (cell != .damaged) continue;
                var conns = self.connections(x, y);
                if (conns.connection()) |conn| {
                    self.setCell(x, y, conn);
                    changed = true;
                } else {
                    const friend = if (conns.up == true)
                        followPath(self, x, y, .up)
                    else if (conns.down == true)
                        followPath(self, x, y, .down)
                    else if (conns.left == true)
                        followPath(self, x, y, .left)
                    else if (conns.right == true)
                        followPath(self, x, y, .right)
                    else
                        null;

                    if (friend) |f| {
                        const x2, const y2 = f;
                        if (y == y2) {
                            if (x + 1 == x2) conns.right = false;
                            if (x == x2 + 1) conns.left = false;
                        }
                        if (x == x2) {
                            if (y + 1 == y2) conns.down = false;
                            if (y == y2 + 1) conns.up = false;
                        }

                        if (conns.connection()) |conn| {
                            self.setCell(x, y, conn);
                            changed = true;
                        }
                    }
                }
            }
        }

        if (!changed) break;
    }
}

const Dir = enum {
    up,
    down,
    left,
    right,
};

fn followPath(self: *const Self, start_x: usize, start_y: usize, start_dir: Dir) [2]usize {
    var dir = start_dir;
    var x = start_x;
    var y = start_y;

    while (true) {
        switch (dir) {
            .up => y -= 1,
            .down => y += 1,
            .left => x -= 1,
            .right => x += 1,
        }
        const cell = self.getCell(x, y).?;
        dir = switch (cell) {
            .obstruction => @panic("invalid entry into obstruction cell"),
            .damaged => return .{ x, y },
            .vertical, .horizontal => dir,
            .leftDown => switch (dir) {
                .up => .left,
                .right => .down,
                else => @panic("Invalid entry direction for leftDown cell"),
            },
            .rightDown => switch (dir) {
                .up => .right,
                .left => .down,
                else => @panic("Invalid entry direction for rightDown cell"),
            },
            .leftUp => switch (dir) {
                .down => .left,
                .right => .up,
                else => @panic("Invalid entry direction for leftUp cell"),
            },
            .rightUp => switch (dir) {
                .down => .right,
                .left => .up,
                else => @panic("Invalid entry direction for rightUp cell"),
            },
            _ => unreachable,
        };
    }
}

pub fn printBoard(self: *const Self) usize {
    var total: usize = 0;
    for (0..self.edge_len) |y| {
        for (0..self.edge_len) |x| {
            const cell = self.getCell(x, y).?;
            const print_time = cell.basePrintTime() * (1 + y + (x * 1000));
            total += print_time;
        }
    }
    return total;
}

pub fn format(self: Self, writer: *std.Io.Writer) !void {
    for (0..self.edge_len) |y| {
        const line: []const u8 = @ptrCast(self.grid[y * self.edge_len .. (y + 1) * self.edge_len]);
        try writer.writeAll(line);
        try writer.writeAll(";\n");
    }
}

fn getCell(self: *const Self, x: usize, y: usize) ?Cell {
    if (x >= self.edge_len or y >= self.edge_len) return null;
    return self.grid[y * self.edge_len + x];
}

fn setCell(self: *Self, x: usize, y: usize, value: Cell) void {
    if (x >= self.edge_len or y >= self.edge_len) return;
    self.grid[y * self.edge_len + x] = value;
}

fn connections(self: *const Self, x: usize, y: usize) Connections {
    const up = if (y > 0) self.getCell(x, y - 1) else null;
    const left = if (x > 0) self.getCell(x - 1, y) else null;
    const down = self.getCell(x, y + 1);
    const right = self.getCell(x + 1, y);
    return .{
        .up = if (up) |u| u.down() else false,
        .left = if (left) |l| l.right() else false,
        .down = if (down) |d| d.up() else false,
        .right = if (right) |r| r.left() else false,
    };
}

const Connections = struct {
    up: ?bool = null,
    down: ?bool = null,
    left: ?bool = null,
    right: ?bool = null,

    fn connection(self: Connections) ?Cell {
        if (self.up == true and self.down == true) return .vertical;
        if (self.left == true and self.right == true) return .horizontal;
        if (self.up == true and self.right == true) return .rightUp;
        if (self.up == true and self.left == true) return .leftUp;
        if (self.down == true and self.right == true) return .rightDown;
        if (self.down == true and self.left == true) return .leftDown;

        if (self.up != false and self.down != false and self.left == false and self.right == false) return .vertical;
        if (self.left != false and self.right != false and self.up == false and self.down == false) return .horizontal;
        if (self.up != false and self.right != false and self.down == false and self.left == false) return .rightUp;
        if (self.up != false and self.left != false and self.down == false and self.right == false) return .leftUp;
        if (self.down != false and self.right != false and self.up == false and self.left == false) return .rightDown;
        if (self.down != false and self.left != false and self.up == false and self.right == false) return .leftDown;

        return null;
    }
};

test "resolve cells" {
    const TEST_INPUT =
        \\...#..
        \\......
        \\F...F.
        \\L..7..
        \\......
        \\...#..
    ;
    var board = try initFromString(std.testing.allocator, TEST_INPUT);
    defer board.deinit(std.testing.allocator);
    board.resolveCells();

    const EXPECTED_INPUT =
        \\F-7#F7
        \\L.....
        \\F..JF.
        \\L..7..
        \\F.....
        \\L-J#LJ
    ;
    var expected_board = try initFromString(std.testing.allocator, EXPECTED_INPUT);
    defer expected_board.deinit(std.testing.allocator);

    try std.testing.expectEqualSlices(Cell, expected_board.grid, board.grid);
}

test "print time" {
    const TEST_INPUT =
        \\F-7
        \\|#|
        \\L-J
    ;
    var board = try initFromString(std.testing.allocator, TEST_INPUT);
    defer board.deinit(std.testing.allocator);
    const time = board.printBoard();
    try std.testing.expectEqual(50104, time);
}
