const std = @import("std");

pub const Coord = @Vector(2, i32);
pub const Label = [6]u8;

pub const Locations = std.AutoHashMap(Label, Point);

pub const Point = struct {
    instruction: Instruction,
    coord: ?Coord = null,

    pub fn getCoord(self: *Point, locations: *Locations) Coord {
        return self.coord orelse {
            const coord = switch (self.instruction) {
                .at => |at_instr| at_instr.point,
                .from => |from_instr| {
                    const from_point: *Point = locations.getPtr(from_instr.from).?;
                    return from_point.getCoord(locations) + from_instr.offset;
                },
                .between => |between_instr| {
                    const a_point: *Point = locations.getPtr(between_instr.a).?;
                    const b_point: *Point = locations.getPtr(between_instr.b).?;
                    const DIVISOR: Coord = comptime @splat(2);
                    return (a_point.getCoord(locations) + b_point.getCoord(locations)) / DIVISOR;
                },
            };
            self.coord = coord;
            return coord;
        };
    }
};

const AtInstruction = struct {
    point: Coord,

    fn maybeParse(instr: []const u8) !?AtInstruction {
        if (!std.mem.eql(u8, "at ", instr[0..3])) return null;

        return AtInstruction{ .point = try parseCoord(instr[3..]) };
    }
};

const FromInstruction = struct {
    from: Label,
    offset: Coord,

    fn maybeParse(instr: []const u8) !?FromInstruction {
        if (instr[0] != '+' and instr[0] != '-') return null;

        var iter = std.mem.splitSequence(u8, instr, " from ");
        const offset_str = iter.first();
        std.debug.assert(offset_str.len >= 5); // offset coord should be in the form [+-]x,[+-]y
        const from_str = iter.rest();

        const offset = try parseCoord(offset_str);
        const from = parseLabel(from_str);

        return FromInstruction{ .from = from, .offset = offset };
    }
};

const BetweenInstruction = struct {
    a: Label,
    b: Label,

    fn maybeParse(instr: []const u8) !?BetweenInstruction {
        if (!std.mem.eql(u8, "between ", instr[0..8])) return null;

        var iter = std.mem.splitSequence(u8, instr[8..], " and ");
        const a = parseLabel(iter.first());
        const b = parseLabel(iter.rest());

        return BetweenInstruction{ .a = a, .b = b };
    }
};

const InstructionTag = enum {
    at,
    from,
    between,
};

pub const Instruction = union(InstructionTag) {
    at: AtInstruction,
    from: FromInstruction,
    between: BetweenInstruction,

    const Self = @This();

    pub fn format(
        self: Self,
        writer: *std.Io.Writer,
    ) !void {
        try writer.writeAll("Instruction{ ");
        switch (self) {
            .at => |at_instr| {
                try writer.writeAll("at ");
                try formatCoord(at_instr.point, writer);
            },
            .from => |from_instr| {
                try writer.writeAll("offset ");
                try formatCoord(from_instr.offset, writer);
                try writer.writeAll(" from ");
                try formatLabel(from_instr.from, writer);
            },
            .between => |between_instr| {
                try writer.writeAll("between ");
                try formatLabel(between_instr.a, writer);
                try writer.writeAll(" and ");
                try formatLabel(between_instr.b, writer);
            },
        }
        try writer.writeAll(" }");
    }

    fn parseOne(line: []const u8, locations: *Locations) !void {
        var parts = std.mem.splitSequence(u8, line, " is ");
        const label = parseLabel(parts.first());
        const rest = parts.rest();
        std.debug.assert(rest.len > 3);

        const instruction: Self = if (try AtInstruction.maybeParse(rest)) |at_instr|
            .{ .at = at_instr }
        else if (try FromInstruction.maybeParse(rest)) |from_instr|
            .{ .from = from_instr }
        else if (try BetweenInstruction.maybeParse(rest)) |between_instr|
            .{ .between = between_instr }
        else
            unreachable;

        try locations.put(label, .{ .instruction = instruction });
    }

    pub fn parseInput(allocator: std.mem.Allocator, input: []const u8) !Locations {
        const trimmed = std.mem.trim(u8, input, " \t\n\r");
        var lines = std.mem.splitScalar(u8, trimmed, '\n');
        var locations: Locations = .init(allocator);
        errdefer locations.deinit();

        while (lines.next()) |line| {
            try parseOne(line, &locations);
        }

        return locations;
    }
};

fn parseCoord(input: []const u8) !Coord {
    var split = std.mem.splitScalar(u8, input, ',');
    const x_str = split.first();
    const y_str = split.rest();
    const x = try std.fmt.parseInt(i32, x_str, 10);
    const y = try std.fmt.parseInt(i32, y_str, 10);
    return Coord{ x, y };
}

fn formatCoord(input: Coord, writer: *std.Io.Writer) !void {
    try writer.print("{d},{d}", .{ input[0], input[1] });
}

pub fn parseLabel(input: []const u8) Label {
    std.debug.assert(input.len > 0 and input.len <= 6);
    var label = [_]u8{0} ** 6;
    @memcpy(label[0..input.len], input);
    return label;
}

fn formatLabel(input: Label, writer: *std.Io.Writer) !void {
    for (input) |c| {
        if (c == 0) return;
        try writer.writeByte(c);
    }
}
