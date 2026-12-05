const std = @import("std");

pub const ButtonType = enum {
    push,
    mult,
    div,
    replace,
    oct,
    bksp,
};

pub const Button = union(ButtonType) {
    push: usize,
    mult: usize,
    div: usize,
    replace: [2]u8,
    oct: void,
    bksp: void,

    pub fn from_string(str: []const u8) Button {
        if (std.mem.eql(u8, str, "oct")) return .{ .oct = {} };
        if (std.mem.eql(u8, str, "bksp")) return .{ .bksp = {} };
        if (str.len == 1) return .{ .push = @intCast(str[0] - '0') };
        if (str.len == 2) {
            const val: usize = @intCast(str[1] - '0');
            if (str[0] == '*') return .{ .mult = val };
            if (str[0] == '/') return .{ .div = val };
        }
        const replace = [_]u8{ str[0], str[3] };
        return .{ .replace = replace };
    }

    pub fn apply(self: *const Button, to: usize, buffer: []u8) !usize {
        return switch (self.*) {
            .bksp => to / 10,
            .push => |val| (to * 10) + val,
            .mult => |val| to * val,
            .div => |val| to / val,
            .oct => {
                const oct = try std.fmt.bufPrint(buffer, "{o}", .{to});
                return try std.fmt.parseInt(usize, oct, 10);
            },
            .replace => |r| {
                const dec = try std.fmt.bufPrint(buffer, "{d}", .{to});
                std.mem.replaceScalar(u8, dec, r[0], r[1]);
                return try std.fmt.parseInt(usize, dec, 10);
            },
        };
    }
};
