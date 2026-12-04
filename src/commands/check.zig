const std = @import("std");

const ptool = @import("../ptool.zig");
const types = @import("../types.zig");

pub fn run(arena: std.mem.Allocator, io: std.Io, stdout: *std.Io.Writer, args: []const []const u8) !void {
    if (args.len != 3) {
        try stdout.print("usage: portool check <port>", .{});
        return;
    }

    const port = args[2];
    check(arena, io, stdout, port);
}

fn check(arena: std.mem.Allocator, io: std.Io, stdout: *std.Io.Writer, port: []const u8) void {
    const port_info = ptool.checkPort(arena, io, port) catch |err| {
        if (err == types.CheckPortError.NotFound) {
            stdout.print("Port {s}: Is currently free!\n", .{port}) catch return;
            return;
        }
        return;
    };

    const pid = std.fmt.allocPrint(arena, "{}", .{port_info.OwningProcess}) catch {
        _ = stdout.print("Failed parsing PID\n", .{}) catch {};
        return;
    };
    const program_info = ptool.programInfo(arena, io, pid) catch |err| {
        if (err == types.ProgramInfoError.NotFound) {
            stdout.print("Program not found\n", .{}) catch return;
            return;
        }
        return;
    };
    stdout.print("Port {s}: Is currently being used\n", .{port}) catch return;
    stdout.print("Program ID (PID): {}\n", .{port_info.OwningProcess}) catch return;
    stdout.print("Program Name: {s}\n", .{program_info.ProcessName}) catch return;
}
