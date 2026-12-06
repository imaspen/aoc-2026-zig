const std = @import("std");

pub const ParseError = error{
    // id should not be 0 or greater than MAX_ID
    IdNull,
    IdOutOfRange,

    // every light should have between 2-4 connections (2 on corners, 3 on edges, 4 in the middle)
    UnderConnected,
    ConnectionFull,

    // we should have exactly 4 corners (lights with 2 connections)
    TooFewCorners,
    TooManyCorners,
};

const Light = struct {
    const MAX_CONNECTIONS = 4;
    connection_buffer: [MAX_CONNECTIONS]usize,
    connections: []usize,

    const Self = @This();

    const disconnected: Self = .{
        .connection_buffer = [_]usize{0} ** MAX_CONNECTIONS,
        .connections = &.{},
    };

    fn connect(self: *Self, to: usize) ParseError!void {
        if (self.connections.len == MAX_CONNECTIONS) return error.ConnectionFull;
        const len = self.connections.len;
        self.connections = self.connection_buffer[0 .. len + 1];
        self.connections[len] = to;
    }
};

pub const Connections = struct {
    light_count: usize = 0,
    edge_length: usize = 0,
    lights: []Light,
    corners: [4]usize = [_]usize{0} ** 4,
    edge_buffer: ?[]usize = null,
    edges: [4][]usize = [_][]usize{&.{}} ** 4,

    // the max id in my data was 2026, given that's the current year,
    // I feel safe assuming that's everyone's max id.
    const MAX_ID = 2026;
    const Self = @This();

    pub fn init(allocator: std.mem.Allocator, input: []const u8) !Self {
        const lights = try allocator.alloc(Light, MAX_ID);
        errdefer allocator.free(lights);
        @memset(lights, Light.disconnected);

        var self: Self = .{ .lights = lights };

        const trimmed = std.mem.trim(u8, input, " \t\n\r");
        var lines_iter = std.mem.splitScalar(u8, trimmed, '\n');
        while (lines_iter.next()) |line| {
            var parts = std.mem.splitAny(u8, line, "-,");
            const from = try std.fmt.parseInt(usize, parts.first(), 10);
            if (parts.index == null) return ParseError.UnderConnected;
            while (parts.next()) |part| {
                const to = try std.fmt.parseInt(usize, part, 10);
                try self.init_connection(from, to);
            }
        }

        try self.init_corners();
        try self.init_edges(allocator);
        return self;
    }

    pub fn deinit(self: *Self, allocator: std.mem.Allocator) void {
        allocator.free(self.lights);
        if (self.edge_buffer) |buf| allocator.free(buf);
    }

    fn init_connection(self: *Self, a: usize, b: usize) ParseError!void {
        if (a == 0 or b == 0) return ParseError.IdNull;
        if (a > MAX_ID or b > MAX_ID) return ParseError.IdOutOfRange;

        if (self.lights[a - 1].connections.len == 0) self.light_count += 1;
        if (self.lights[b - 1].connections.len == 0) self.light_count += 1;

        try self.lights[a - 1].connect(b - 1);
        try self.lights[b - 1].connect(a - 1);
    }

    fn init_corners(self: *Self) ParseError!void {
        var corner_i: usize = 0;
        for (self.lights, 0..) |light, light_i| {
            switch (light.connections.len) {
                1 => return ParseError.UnderConnected,
                2 => {
                    if (corner_i >= 4) return ParseError.TooManyCorners;
                    self.corners[corner_i] = light_i;
                    corner_i += 1;
                },
                0, 3, 4 => {},
                else => return ParseError.ConnectionFull,
            }
        }
        if (corner_i < 4) return ParseError.TooFewCorners;
    }

    fn init_edges(self: *Self, allocator: std.mem.Allocator) !void {
        self.edge_length = std.math.sqrt(self.light_count);
        var edge_ends = [_]usize{0} ** 4;
        var edge_i: usize = 0;

        const edge_buffer = try allocator.alloc(usize, self.edge_length * 4);
        errdefer allocator.free(edge_buffer);

        self.edge_buffer = edge_buffer;
        for (0..4) |i| {
            self.edges[i] = edge_buffer[i * self.edge_length .. (i + 1) * self.edge_length];
        }

        for (self.corners) |corner| {
            const corner_light = &self.lights[corner];
            for (corner_light.connections) |start| {
                std.debug.assert(edge_i <= 3);
                if (std.mem.findScalar(usize, edge_ends[0..edge_i], start) != null) continue;

                const edge = self.edges[edge_i];
                edge[0] = corner;
                edge[1] = start;
                edge_ends[edge_i] = start;

                for (2..self.edge_length) |i| {
                    const prev_id = edge[i - 2];
                    const curr_id = edge[i - 1];
                    const curr_light = &self.lights[curr_id];
                    for (curr_light.connections) |next_id| {
                        // don't go back on ourselves
                        if (prev_id == next_id) continue;
                        // skip non-edge lights
                        if (self.lights[next_id].connections.len == 4) continue;

                        edge[i] = next_id;
                        edge_ends[edge_i] = next_id;
                        break;
                    } else unreachable;
                }

                edge_i += 1;
                if (edge_i == 4) return;
            }
        }
    }

    pub fn find_center(self: *Self, allocator: std.mem.Allocator) !usize {
        var arena: std.heap.ArenaAllocator = .init(allocator);
        defer arena.deinit();
        const alloc = arena.allocator();

        const Id = usize;
        const Distance = usize;
        const QueueItem = struct {
            id: Id,
            dist: Distance,
        };

        var at_dist = [_]std.ArrayList(usize){.empty} ** 4;

        const mid_point = (self.edge_length - 1) / 2;
        for (self.edges, 0..) |edge, i| {
            std.debug.assert(edge.len == self.edge_length);
            const mid_light_id = edge[mid_point];

            // BFS for nodes up to mid_point length away
            var seen: std.AutoHashMap(Id, void) = .init(alloc);
            try seen.put(mid_light_id, {});
            var queue: std.Deque(QueueItem) = try .initCapacity(alloc, 64);
            queue.pushBackAssumeCapacity(.{ .id = mid_light_id, .dist = 0 });
            at_dist[i] = try std.ArrayList(usize).initCapacity(alloc, 64);

            while (queue.popFront()) |item| {
                const id = item.id;
                const dist = item.dist + 1;
                const light = &self.lights[id];
                for (light.connections) |next_id| {
                    if (seen.get(next_id) != null) continue;
                    try seen.put(next_id, {});

                    if (self.lights[next_id].connections.len < 4) continue;

                    if (dist < mid_point) {
                        try queue.pushBack(alloc, .{ .id = next_id, .dist = dist });
                    } else {
                        try at_dist[i].append(alloc, next_id);
                    }
                }
            }
        }

        var next_overlap = try at_dist[0].clone(alloc);
        var overlap: std.ArrayList(usize) = try .initCapacity(alloc, next_overlap.items.len);

        for (1..4) |i| {
            overlap.clearRetainingCapacity();
            overlap.appendSliceAssumeCapacity(next_overlap.items);
            next_overlap.clearRetainingCapacity();

            var pos: usize = 0;
            while (std.mem.findAnyPos(usize, at_dist[i].items, pos, overlap.items)) |match| {
                next_overlap.appendAssumeCapacity(at_dist[i].items[match]);
                pos = match + 1;
            }

            std.debug.assert(next_overlap.items.len > 0);
            if (next_overlap.items.len == 1) {
                return next_overlap.items[0];
            }
        } else unreachable;
    }
};
