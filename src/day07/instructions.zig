const std = @import("std");

const z3 = @cImport({
    @cInclude("z3.h");
});

pub const Coord = @Vector(2, i32);
pub const Label = [15:0]u8;

pub const Locations = std.AutoHashMap(Label, Point);

pub const Point = struct {
    instructions: [8]Instruction = [_]Instruction{undefined} ** 8,
    instruction_count: u8 = 0,
    coord: ?Coord = null,

    const Self = @This();

    pub fn addInstruction(self: *Point, instr: Instruction) void {
        self.instructions[self.instruction_count] = instr;
        self.instruction_count += 1;
    }

    pub fn getCoord(self: *Point, locations: *Locations) Coord {
        return self.coord orelse {
            for (self.instructions[0..self.instruction_count]) |instr| {
                const coord = switch (instr) {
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
            } else unreachable;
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

        const entry = try locations.getOrPut(label);
        if (!entry.found_existing) entry.value_ptr.* = .{};
        entry.value_ptr.addInstruction(instruction);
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
    std.debug.assert(input.len > 0 and input.len <= 15);
    var label = [_:0]u8{0} ** 15;
    @memcpy(label[0..input.len], input);
    return label;
}

fn formatLabel(input: Label, writer: *std.Io.Writer) !void {
    for (input) |c| {
        if (c == 0) return;
        try writer.writeByte(c);
    }
}

fn labelSlice(input: *const Label) []const u8 {
    var len: usize = 0;
    while (len < 15 and input[len] != 0) : (len += 1) {}
    return input[0..len];
}

pub fn solve(allocator: std.mem.Allocator, locations: *const Locations) ![2]i64 {
    var arena = std.heap.ArenaAllocator.init(allocator);
    defer arena.deinit();

    const cfg = z3.Z3_mk_config();
    defer z3.Z3_del_config(cfg);

    const ctx = z3.Z3_mk_context(cfg);
    defer z3.Z3_del_context(ctx);

    const solver = z3.Z3_mk_solver(ctx);
    z3.Z3_solver_inc_ref(ctx, solver);
    defer z3.Z3_solver_dec_ref(ctx, solver);

    const Z3Point = struct {
        x_sym: z3.Z3_symbol,
        x: z3.Z3_ast,
        y_sym: z3.Z3_symbol,
        y: z3.Z3_ast,

        fn init(alloc: std.mem.Allocator, context: z3.Z3_context, sort: z3.Z3_sort, label: Label) !@This() {
            var x_name: [:0]u8 = try alloc.allocSentinel(u8, 15, 0);
            errdefer alloc.free(x_name);
            @memset(x_name, 0);
            x_name[0] = 'x';
            @memcpy(x_name[1..], label[0..14]);
            var y_name: [:0]u8 = try alloc.allocSentinel(u8, 15, 0);
            errdefer alloc.free(y_name);
            @memset(y_name, 0);
            y_name[0] = 'y';
            @memcpy(y_name[1..], label[0..14]);

            const x_sym = z3.Z3_mk_string_symbol(context, x_name.ptr);
            const x = z3.Z3_mk_const(context, x_sym, sort);
            const y_sym = z3.Z3_mk_string_symbol(context, y_name.ptr);
            const y = z3.Z3_mk_const(context, y_sym, sort);
            return .{
                .x_sym = x_sym,
                .x = x,
                .y_sym = y_sym,
                .y = y,
            };
        }
    };

    const real_sort = z3.Z3_mk_real_sort(ctx);
    var vars: std.AutoHashMap(Label, Z3Point) = .init(allocator);
    defer vars.deinit();

    const two = z3.Z3_mk_real_int64(ctx, 2, 1);

    var it = locations.iterator();
    while (it.next()) |entry| {
        const point_res = try vars.getOrPut(entry.key_ptr.*);
        if (!point_res.found_existing) {
            point_res.value_ptr.* = try Z3Point.init(arena.allocator(), ctx, real_sort, entry.key_ptr.*);
        }
        for (entry.value_ptr.instructions[0..entry.value_ptr.instruction_count]) |instr| {
            switch (instr) {
                .at => |at_instr| {
                    const point = vars.get(entry.key_ptr.*).?;
                    const x = z3.Z3_mk_real_int64(
                        ctx,
                        at_instr.point[0],
                        1,
                    );
                    const y = z3.Z3_mk_real_int64(
                        ctx,
                        at_instr.point[1],
                        1,
                    );
                    const eq_x = z3.Z3_mk_eq(ctx, x, point.x);
                    const eq_y = z3.Z3_mk_eq(ctx, y, point.y);
                    z3.Z3_solver_assert(ctx, solver, eq_x);
                    z3.Z3_solver_assert(ctx, solver, eq_y);
                },
                .from => |from_instr| {
                    const from = try vars.getOrPut(from_instr.from);
                    if (!from.found_existing) {
                        from.value_ptr.* = try Z3Point.init(arena.allocator(), ctx, real_sort, from_instr.from);
                    }

                    const x_offset = z3.Z3_mk_real_int64(
                        ctx,
                        from_instr.offset[0],
                        1,
                    );
                    const y_offset = z3.Z3_mk_real_int64(
                        ctx,
                        from_instr.offset[1],
                        1,
                    );
                    const x = z3.Z3_mk_add(ctx, 2, &[_]z3.Z3_ast{ from.value_ptr.x, x_offset });
                    const y = z3.Z3_mk_add(ctx, 2, &[_]z3.Z3_ast{ from.value_ptr.y, y_offset });
                    const point = vars.get(entry.key_ptr.*).?;
                    const eq_x = z3.Z3_mk_eq(ctx, x, point.x);
                    const eq_y = z3.Z3_mk_eq(ctx, y, point.y);
                    z3.Z3_solver_assert(ctx, solver, eq_x);
                    z3.Z3_solver_assert(ctx, solver, eq_y);
                },
                .between => |between_instr| {
                    const a_res = try vars.getOrPut(between_instr.a);
                    if (!a_res.found_existing) {
                        a_res.value_ptr.* = try Z3Point.init(arena.allocator(), ctx, real_sort, between_instr.a);
                    }
                    const b_res = try vars.getOrPut(between_instr.b);
                    if (!b_res.found_existing) {
                        b_res.value_ptr.* = try Z3Point.init(arena.allocator(), ctx, real_sort, between_instr.b);
                    }

                    const a = vars.get(between_instr.a).?;
                    const b = vars.get(between_instr.b).?;

                    const x_sum = z3.Z3_mk_add(ctx, 2, &[_]z3.Z3_ast{ a.x, b.x });
                    const y_sum = z3.Z3_mk_add(ctx, 2, &[_]z3.Z3_ast{ a.y, b.y });
                    const point = vars.get(entry.key_ptr.*).?;
                    const x_mul = z3.Z3_mk_mul(ctx, 2, &[_]z3.Z3_ast{ point.x, two });
                    const y_mul = z3.Z3_mk_mul(ctx, 2, &[_]z3.Z3_ast{ point.y, two });
                    const eq_x = z3.Z3_mk_eq(ctx, x_mul, x_sum);
                    const eq_y = z3.Z3_mk_eq(ctx, y_mul, y_sum);
                    z3.Z3_solver_assert(ctx, solver, eq_x);
                    z3.Z3_solver_assert(ctx, solver, eq_y);
                },
            }
        }
    }

    const point = vars.get(parseLabel("X")).?;

    const result = z3.Z3_solver_check(ctx, solver);
    std.debug.assert(result == z3.Z3_L_TRUE);

    const model = z3.Z3_solver_get_model(ctx, solver);
    z3.Z3_model_inc_ref(ctx, model);
    defer z3.Z3_model_dec_ref(ctx, model);

    const x_value = try getModelInt64(ctx, model, point.x);
    const y_value = try getModelInt64(ctx, model, point.y);
    return .{
        x_value,
        y_value,
    };
}

fn getModelInt64(ctx: z3.Z3_context, model: z3.Z3_model, ast_const: z3.Z3_ast) !i64 {
    const app = z3.Z3_to_app(ctx, ast_const);
    const decl = z3.Z3_get_app_decl(ctx, app);
    const val_ast = z3.Z3_model_get_const_interp(ctx, model, decl).?;
    var out: i64 = 0;
    if (!z3.Z3_get_numeral_int64(ctx, val_ast, &out)) {
        return error.NumeralOverflowOrNotInt;
    }
    return out;
}
