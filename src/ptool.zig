const std = @import("std");
const builtin = @import("builtin");
const types = @import("types.zig");

const backend = switch (builtin.os.tag) {
    .windows => @import("platform/windows.zig"),
    .macos => @import("platform/macos.zig"),
    else => @compileError("Unsupported OS"),
};

pub fn programInfo(allocator: std.mem.Allocator, io: std.Io, pid: []const u8) !types.ProgramInfo {
    return try backend.programInfo(allocator, io, pid);
}

pub fn checkPort(allocator: std.mem.Allocator, io: std.Io, port: []const u8) !types.PortInfo {
    return try backend.checkPort(allocator, io, port);
}

pub fn killProgram(allocator: std.mem.Allocator, io: std.Io, pid: []const u8) !void {
    try backend.killProgram(allocator, io, pid);
}
