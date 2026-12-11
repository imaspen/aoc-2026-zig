const std = @import("std");

const Self = @This();

op: Operation,
cond: ?Condition,

pub fn execute(self: Self, acc: i64) i64 {
    if (self.cond) |cond| switch (cond.cond) {
        .lt => if (acc >= cond.val) return acc,
        .gt => if (acc <= cond.val) return acc,
    };

    switch (self.op.op) {
        .add => return acc + self.op.val,
        .sub => return self.op.val - acc,
    }
}

pub fn initAll(allocator: std.mem.Allocator, input: []const u8) ![]Self {
    const trimmed = std.mem.trim(u8, input, " \t\r\n");
    var lines_it = std.mem.splitScalar(u8, trimmed, '\n');
    var instructions: std.ArrayList(Self) = .empty;
    errdefer instructions.deinit(allocator);

    while (lines_it.next()) |line| {
        const inst = try parse(line);
        try instructions.append(allocator, inst);
    }

    return instructions.toOwnedSlice(allocator);
}

pub fn parse(line: []const u8) !Self {
    var part_it = std.mem.splitSequence(u8, line, " if ");
    const main_part = part_it.first();
    const cond_part = part_it.next();

    const op = try Operation.parse(main_part);
    const cond = try Condition.parse(cond_part);
    return .{ .op = op, .cond = cond };
}

const Conditional = enum {
    lt,
    gt,

    fn parse(input: []const u8) !Conditional {
        if (std.mem.startsWith(u8, input, "acc < ")) {
            return .lt;
        } else if (std.mem.startsWith(u8, input, "acc > ")) {
            return .gt;
        } else return error.InvalidCondition;
    }
};

const Condition = struct {
    cond: Conditional,
    val: i64,

    fn parse(maybe_input: ?[]const u8) !?Condition {
        const input = maybe_input orelse return null;
        const cond: Conditional = try .parse(input);
        const val = try std.fmt.parseInt(i64, input[6..], 10);
        return .{ .cond = cond, .val = val };
    }
};

const Operator = enum {
    add,
    sub,
};

const Operation = struct {
    op: Operator,
    val: i64,

    fn parse(input: []const u8) !Operation {
        if (std.mem.startsWith(u8, input, "acc = acc + ")) {
            const val = try std.fmt.parseInt(i64, input[12..], 10);
            return .{ .op = .add, .val = val };
        } else if (std.mem.find(u8, input, " - ")) |end_index| {
            const val = try std.fmt.parseInt(i64, input[6..end_index], 10);
            return .{ .op = .sub, .val = val };
        } else return error.InvalidOperation;
    }
};

pub fn format(self: Self, writer: *std.Io.Writer) !void {
    try writer.writeAll("acc = ");
    if (self.op.op == .add) {
        try writer.print("acc + {d}", .{self.op.val});
    } else {
        try writer.print("{d} - acc", .{self.op.val});
    }
    if (self.cond) |cond| {
        const op: u8 = switch (cond.cond) {
            .lt => '<',
            .gt => '>',
        };
        try writer.print(" if acc {c} {d}", .{ op, cond.val });
    }
    try writer.writeByte('\n');
}
