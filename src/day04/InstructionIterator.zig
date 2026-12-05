const std = @import("std");

const InstructionIterator = @This();

pattern: []u8,
index: usize,

pub fn init(allocator: std.mem.Allocator, line: []const u8, instr_len: usize) !InstructionIterator {
    std.debug.assert(instr_len <= line.len);

    const pattern = try allocator.alloc(u8, instr_len);
    @memcpy(pattern, line[0..instr_len]);

    return InstructionIterator{
        .pattern = pattern,
        .index = 0,
    };
}

pub fn deinit(self: *InstructionIterator, allocator: std.mem.Allocator) void {
    allocator.free(self.pattern);
}

pub fn next(self: *InstructionIterator) *u8 {
    const c = &self.pattern[self.index];
    self.index += 1;
    if (self.index == self.pattern.len) self.index = 0;
    return c;
}
