const std = @import("std");

const Button = @import("./button.zig").Button;

pub fn part_1(allocator: std.mem.Allocator, input: []const u8) !void {
    const res = try calc_part_1(allocator, input);
    std.log.info("Day 5, part 1 result: {d}", .{res});
}

fn calc_part_1(allocator: std.mem.Allocator, input: []const u8) !usize {
    var buttons = try parse_input(allocator, input);
    defer buttons.deinit(allocator);

    var total: usize = 0;
    var seen: std.AutoHashMap(usize, void) = .init(allocator);
    defer seen.deinit();
    const buffer = try allocator.alloc(u8, 128);
    defer allocator.free(buffer);

    for (buttons.items) |b1| {
        const v1 = try b1.apply(0, buffer);
        if (seen.get(v1) == null) {
            total += v1;
            try seen.put(v1, {});
        }

        for (buttons.items) |b2| {
            const v2 = try b2.apply(v1, buffer);
            if (seen.get(v2) == null) {
                total += v2;
                try seen.put(v2, {});
            }

            for (buttons.items) |b3| {
                const v3 = try b3.apply(v2, buffer);
                if (seen.get(v3) == null) {
                    total += v3;
                    try seen.put(v3, {});
                }
            }
        }
    }

    return total;
}

pub fn part_2(allocator: std.mem.Allocator, input: []const u8) !void {
    const res = try calc_part_2(allocator, input);
    std.log.info("Day 5, part 2 result: {d}", .{res});
}

fn calc_part_2(allocator: std.mem.Allocator, input: []const u8) !usize {
    var buttons = try parse_input(allocator, input);
    defer buttons.deinit(allocator);

    var seen = try allocator.alloc(bool, 10_000);
    defer allocator.free(seen);
    @memset(seen, false);
    seen[0] = true;

    var to_visit: std.ArrayList(usize) = try .initCapacity(allocator, 10_000);
    defer to_visit.deinit(allocator);
    to_visit.appendAssumeCapacity(0);

    const buffer = try allocator.alloc(u8, 5);
    defer allocator.free(buffer);

    while (to_visit.pop()) |curr| {
        for (buttons.items) |b| {
            const next = try b.apply(curr, buffer);
            if (next >= 10_000) continue;
            if (seen[next]) continue;
            seen[next] = true;
            to_visit.appendAssumeCapacity(next);
        }
    }

    var total: usize = 0;
    for (seen, 0..) |v, i| {
        if (v) total += i;
    }
    return total;
}

fn parse_input(allocator: std.mem.Allocator, input: []const u8) !std.ArrayList(Button) {
    const trimmed = std.mem.trim(u8, input, " \t\n\r");
    // Min chars for a button is '[N]', plus a space between each.
    // Thus max buttons = (trimmed length + 1) / 4, +1 to act as a space after the last button.
    var buttons: std.ArrayList(Button) = try .initCapacity(allocator, (trimmed.len + 1) / 4);
    var tokens = std.mem.tokenizeAny(u8, trimmed, "[] ");
    while (tokens.next()) |token| {
        const button = Button.from_string(token);
        buttons.appendAssumeCapacity(button);
    }
    return buttons;
}

test "part_1" {
    try std.testing.expectEqual(4268, try calc_part_1(std.testing.allocator, "[9] [*9] [/2] [1->9] [oct] [bksp]"));
}

test "part_2" {
    try std.testing.expectEqual(35332647, try calc_part_2(std.testing.allocator, "[9] [*9] [/2] [1->9] [oct] [bksp]"));
}
