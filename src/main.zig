const std = @import("std");

const ptool = @import("ptool.zig");

const Command = enum {
    check,
    kill,
};

const CommandError = error{
    InvalidCommand,
};

// TODO: make it work on linux/mac
pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena: std.mem.Allocator = init.arena.allocator();

    var stdout_writer = std.Io.File.stdout().writer(io, &.{});
    const stdout = &stdout_writer.interface;

    const args = try init.minimal.args.toSlice(arena);
    if (args.len < 2) {
        try stdout.print("Usage: portool <command>\n", .{});
        return;
    }

    const command = std.meta.stringToEnum(Command, args[1]) orelse {
        try stdout.print("Invalid command! TODO: Show command list\n", .{});
        return CommandError.InvalidCommand;
    };

    switch (command) {
        .check => {
            if (args.len != 3) {
                try stdout.print("Usage: portool check <port>\n", .{});
                return;
            }

            const port = args[2];
            checkPort(port, arena, io, stdout);
        },
        .kill => {
            if (args.len != 3) {
                try stdout.print("Usage: portool kill <pid>\n", .{});
                return;
            }

            const pid = try std.fmt.parseInt(u16, args[2], 10);
            killProgram(pid, arena, io, stdout);
        },
    }
}

fn checkPort(port: []const u8, arena: std.mem.Allocator, io: std.Io, stdout: *std.Io.Writer) void {
    const port_info = ptool.checkPort(arena, io, port) catch |err| {
        if (err == ptool.CheckPortError.NotFound) {
            stdout.print("Port {s}: Is currently free!\n", .{port}) catch return;
            return;
        }
        return;
    };

    const program_info = ptool.programInfo(arena, io, port_info.OwningProcess) catch |err| {
        if (err == ptool.ProgramInfoError.NotFound) {
            stdout.print("Program not found\n", .{}) catch return;
            return;
        }
        return;
    };
    stdout.print("Port {s}: Is currently being used\n", .{port}) catch return;
    stdout.print("Program ID (PID): {}\n", .{port_info.OwningProcess}) catch return;
    stdout.print("Program Name: {s}\n", .{program_info.ProcessName}) catch return;
}

fn killProgram(pid: u16, arena: std.mem.Allocator, io: std.Io, stdout: *std.Io.Writer) void {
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
