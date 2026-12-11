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

pub fn reverse(self: Self, ranges: *const Self.Ranges, new_ranges: *Self.Ranges) !void {
    for (ranges.entries.items) |range| {
        const a = self.op.reverse(range.min);
        const b = self.op.reverse(range.max);

        var min_reversed = @min(a, b);
        var max_reversed = @max(a, b);

        if (self.cond) |cond| {
            var min_skip = range.min;
            var max_skip = range.max;

            switch (cond.cond) {
                .lt => {
                    min_skip = @max(min_skip, cond.val);
                    max_reversed = @min(max_reversed, cond.val - 1);
                },
                .gt => {
                    max_skip = @min(max_skip, cond.val);
                    min_reversed = @max(min_reversed, cond.val + 1);
                },
            }

            if (min_skip <= max_skip) {
                try new_ranges.append(.{ .min = min_skip, .max = max_skip });
            }
        }

        if (min_reversed <= max_reversed) {
            try new_ranges.append(.{ .min = min_reversed, .max = max_reversed });
        }
    }
}

pub const Ranges = struct {
    allocator: std.mem.Allocator,
    entries: std.ArrayList(RangeEntry),

    pub fn init(allocator: std.mem.Allocator) @This() {
        return .{ .allocator = allocator, .entries = .empty };
    }

    pub fn deinit(self: *@This()) void {
        self.entries.deinit(self.allocator);
    }

    pub fn append(self: *@This(), entry: RangeEntry) !void {
        try self.entries.append(self.allocator, entry);
    }

    pub fn reduce(self: *@This()) void {
        std.mem.sortUnstable(RangeEntry, self.entries.items, {}, RangeEntry.lessThan);
        var i: usize = self.entries.items.len;
        while (i > 1) {
            i -= 1;
            const current = self.entries.items[i];
            const prev = &self.entries.items[i - 1];
            if (current.min - 1 <= prev.max) {
                prev.max = @max(prev.max, current.max);
                const tail = self.entries.items[i + 1 ..];
                if (tail.len > 0) {
                    const replace = self.entries.items[i..];
                    @memmove(replace[0..tail.len], tail);
                }
                self.entries.items[self.entries.items.len - 1] = undefined;
                self.entries.items.len -= 1;
            }
        }
    }

    pub fn len(self: *@This()) i64 {
        var total: i64 = 0;
        for (self.entries.items) |entry| {
            total += entry.len();
        }
        return total;
    }
};

const RangeEntry = struct {
    min: i64,
    max: i64,

    fn lessThan(_: void, a: @This(), b: @This()) bool {
        return a.min < b.min;
    }

    fn len(self: @This()) i64 {
        return 1 + self.max - self.min;
    }
};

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

    fn reverse(self: @This(), acc: i64) i64 {
        return switch (self.op) {
            .add => acc - self.val,
            .sub => self.val - acc,
        };
    }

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
