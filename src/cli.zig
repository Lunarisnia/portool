const std = @import("std");

const check = @import("commands/check.zig");
const kill = @import("commands/kill.zig");

const Command = enum {
    check,
    kill,
};

const CommandError = error{
    InvalidCommand,
};

pub fn run(arena: std.mem.Allocator, io: std.Io, args: []const []const u8, stdout: *std.Io.Writer) !void {
    if (args.len < 2) {
        try stdout.print("Usage: portool <command>\n", .{});
        return;
    }

    const command = std.meta.stringToEnum(Command, args[1]) orelse {
        try stdout.print("Invalid command! TODO: Show command list\n", .{});
        return CommandError.InvalidCommand;
    };

    switch (command) {
        .check => try check.run(arena, io, stdout, args),
        .kill => try kill.run(arena, io, stdout, args),
    }
}
