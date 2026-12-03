const std = @import("std");

const ptool = @import("../ptool.zig");

pub fn run(arena: std.mem.Allocator, io: std.Io, stdout: *std.Io.Writer, args: []const []const u8) !void {
    if (args.len != 3) {
        try stdout.print("Usage: portool kill <pid>\n", .{});
        return;
    }

    const pid = try std.fmt.parseInt(u16, args[2], 10);
    killProgram(arena, io, stdout, pid);
}

fn killProgram(arena: std.mem.Allocator, io: std.Io, stdout: *std.Io.Writer, pid: u16) void {
    const program_info = ptool.programInfo(arena, io, pid) catch return;
    ptool.killProgram(arena, io, pid) catch |err| switch (err) {
        ptool.KillProgramError.NotFound => stdout.print("Invalid PID\n", .{}) catch return,
        else => unreachable,
    };

    _ = ptool.programInfo(arena, io, pid) catch |err| switch (err) {
        ptool.ProgramInfoError.NotFound => stdout.print("{s} ({}) killed!", .{ program_info.ProcessName, pid }) catch return,
        else => unreachable,
    };
}
