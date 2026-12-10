const std = @import("std");

const Self = @This();

const Coord = @Vector(2, usize);
const ICoord = @Vector(2, isize);

const Dir = enum {
    up,
    down,
    left,
    right,

    fn dist(self: Dir) Coord {
        return switch (self) {
            .up => .{ 0, std.math.maxInt(usize) },
            .down => .{ 0, 1 },
            .left => .{ std.math.maxInt(usize), 0 },
            .right => .{ 1, 0 },
        };
    }

    fn move(self: Dir, coord: Coord) Coord {
        return coord +% self.dist();
    }
};

const Cell = enum(u8) {
    path = '.',
    wall = '#',
    robot = '@',
    shelter = 'S',
    _,
};

const MAX_ROBOTS = 16;

// The map is represented as a 2D grid of boolean values, where `true` indicates a path and `false` indicates a wall.
map: []const bool,
width: usize,
height: usize,
robots: []const Coord,
shelters: []const Coord,

pub fn solveAll(maps: []const Self, allocator: std.mem.Allocator, io: std.Io) !usize {
    var total: usize = 1;
    var mutex: std.Io.Mutex = .init;
    var group: std.Io.Group = .init;

    for (maps) |*map| {
        group.async(io, solve, .{ map, allocator, io, &mutex, &total });
    }
    try group.await(io);

    try mutex.lock(io);
    defer mutex.unlock(io);
    return total;
}

fn solve(self: *const Self, allocator: std.mem.Allocator, io: std.Io, output_mutex: *std.Io.Mutex, output_total: *usize) void {
    var total: usize = 0;
    var mutex: std.Io.Mutex = .init;
    var group: std.Io.Group = .init;

    for (0..self.robots.len) |n| {
        group.async(io, solveN, .{ self, allocator, io, &mutex, &total, n });
    }

    group.await(io) catch return;

    output_mutex.lock(io) catch return;
    defer output_mutex.unlock(io);
    output_total.* *= total;
}

fn solveN(self: *const Self, allocator: std.mem.Allocator, io: std.Io, mutex: *std.Io.Mutex, total: *usize, n: usize) void {
    const path_len = self.solveNSync(allocator, n) catch std.debug.panic("Failed to solve robot {d}", .{n});

    mutex.lock(io) catch return;
    defer mutex.unlock(io);
    total.* += path_len;
}

const PqEntry = struct {
    coord: Coord,
    came_from: Coord,
    g_score: usize,
    f_score: usize,
};

const DEFAULT_F = std.math.maxInt(usize);
const DEFAULT_G = std.math.maxInt(usize);

const Pq = std.PriorityQueue(PqEntry, void, compareCoords);

fn solveNSync(self: *const Self, allocator: std.mem.Allocator, n: usize) !usize {
    const start = self.robots[n];
    const goal = self.shelters[n];

    var pq: Pq = .initContext({});
    defer pq.deinit(allocator);

    try pq.push(allocator, .{ .coord = start, .came_from = start, .g_score = 0, .f_score = distance(start, goal) });

    while (pq.pop()) |current| {
        if (@reduce(.And, current.coord == goal)) {
            return current.g_score;
        }

        for ([4]Dir{ .up, .down, .left, .right }) |dir| {
            const neighbor_coord = dir.move(current.coord);
            if (!isWalkable(self, neighbor_coord)) continue;

            const tentative_g_score = current.g_score + 1;
            const neighbor: ?PqEntry = for (pq.items) |entry| {
                if (@reduce(.And, entry.coord == neighbor_coord)) break entry;
            } else null;

            const next_entry: PqEntry = .{
                .coord = neighbor_coord,
                .came_from = current.coord,
                .g_score = tentative_g_score,
                .f_score = tentative_g_score + distance(neighbor_coord, goal),
            };

            if (neighbor) |nb| {
                if (tentative_g_score < (nb.g_score)) {
                    try pq.update(nb, next_entry);
                }
            } else {
                try pq.push(allocator, next_entry);
            }
        }
    }

    return 1;
}

fn compareCoords(_: void, a: PqEntry, b: PqEntry) std.math.Order {
    if (a.f_score < b.f_score) return .lt;
    if (a.f_score > b.f_score) return .gt;
    if (a.coord[1] < b.coord[1]) return .lt;
    if (a.coord[1] > b.coord[1]) return .gt;
    if (a.coord[0] < b.coord[0]) return .lt;
    if (a.coord[0] > b.coord[0]) return .gt;
    return .eq;
}

fn distance(from: Coord, to: Coord) usize {
    const diff: ICoord = @bitCast(to -% from);
    const abs_diff = @abs(diff);
    return @reduce(.Add, abs_diff);
}

fn isWalkable(self: *const Self, coord: Coord) bool {
    std.debug.assert(coord[0] < self.width and coord[1] < self.height);
    return self.map[coord[1] * self.width + coord[0]];
}

fn isShelter(self: *const Self, coord: Coord) bool {
    return for (self.shelters) |shelter| {
        if (@reduce(.And, shelter == coord)) break true;
    } else false;
}

fn init(allocator: std.mem.Allocator, input: []const u8) !Self {
    var line_it = std.mem.splitScalar(u8, input, '\n');
    const width = line_it.peek().?.len;
    // +1 on the numerator for the final \n, which isn't in input.
    // +1 on the denominator for the \n ending each line, which isn't in width.
    const height = (input.len + 1) / (width + 1);

    var map = try allocator.alloc(bool, width * height);
    errdefer allocator.free(map);
    var robots: std.ArrayList(Coord) = try .initCapacity(allocator, MAX_ROBOTS);
    errdefer robots.deinit(allocator);
    var shelters: std.ArrayList(Coord) = try .initCapacity(allocator, MAX_ROBOTS);
    errdefer shelters.deinit(allocator);

    var i: usize = 0;
    var y: usize = 0;
    while (line_it.next()) |line| {
        defer y += 1;
        var x: usize = 0;
        for (line) |c| {
            defer x += 1;
            defer i += 1;
            const cell: Cell = @enumFromInt(c);
            const is_path = is_path: switch (cell) {
                .wall => false,
                .path => true,
                .robot => {
                    robots.appendAssumeCapacity(.{ x, y });
                    break :is_path true;
                },
                .shelter => {
                    shelters.appendAssumeCapacity(.{ x, y });
                    break :is_path true;
                },
                else => std.debug.panic("Unexpected cell: {c}", .{c}),
            };
            map[i] = is_path;
        }
    }

    const robot_slice = try robots.toOwnedSlice(allocator);
    errdefer allocator.free(robot_slice);
    const shelter_slice = try shelters.toOwnedSlice(allocator);
    errdefer allocator.free(shelter_slice);

    std.debug.assert(robot_slice.len == shelter_slice.len);

    return .{ .map = map, .width = width, .height = height, .robots = robot_slice, .shelters = shelter_slice };
}

pub fn deinit(self: *const Self, allocator: std.mem.Allocator) void {
    allocator.free(self.map);
    allocator.free(self.robots);
    allocator.free(self.shelters);
}

pub fn initAll(allocator: std.mem.Allocator, input: []const u8) ![]Self {
    const trimmed = std.mem.trim(u8, input, " \t\n\r");
    var map_it = std.mem.splitSequence(u8, trimmed, "\n\n");
    var result: std.ArrayList(Self) = try .initCapacity(allocator, 32);
    errdefer for (result.items) |*item| item.deinit(allocator);
    errdefer result.deinit(allocator);

    while (map_it.next()) |map_input| {
        const map = try init(allocator, map_input);
        result.appendAssumeCapacity(map);
    }

    return try result.toOwnedSlice(allocator);
}

pub fn format(self: Self, writer: *std.Io.Writer) !void {
    for (0..self.height) |y| {
        for (0..self.width) |x| {
            const coord = Coord{ x, y };
            const c: u8 = if (!self.map[y * self.width + x]) '#' else for (self.robots) |robot| {
                if (@reduce(.And, robot == coord)) break '@';
            } else for (self.shelters) |shelter| {
                if (@reduce(.And, shelter == coord)) break 'S';
            } else '.';
            try writer.writeByte(c);
        }
        try writer.writeByte('\n');
    }
}
