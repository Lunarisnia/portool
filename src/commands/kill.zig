const std = @import("std");

const ptool = @import("../ptool.zig");
const types = @import("../types.zig");

pub fn run(arena: std.mem.Allocator, io: std.Io, stdout: *std.Io.Writer, args: []const []const u8) !void {
    if (args.len != 3) {
        try stdout.print("Usage: portool kill <pid>\n", .{});
        return;
    }

    const pid = args[2];
    killProgram(arena, io, stdout, pid);
}

fn killProgram(arena: std.mem.Allocator, io: std.Io, stdout: *std.Io.Writer, pid: []const u8) void {
    const program_info = ptool.programInfo(arena, io, pid) catch |err| switch (err) {
        types.ProgramInfoError.NotFound => {
            stdout.print("PID Not found!", .{}) catch {};
            return;
        },
        else => unreachable,
    };

    ptool.killProgram(arena, io, pid) catch |err| switch (err) {
        types.KillProgramError.NotFound => stdout.print("Invalid PID\n", .{}) catch return,
        else => unreachable,
    };

    _ = ptool.programInfo(arena, io, pid) catch |err| switch (err) {
        types.ProgramInfoError.NotFound => stdout.print("{s} ({s}) killed!", .{ program_info.ProcessName, pid }) catch return,
        else => unreachable,
    };
}
