const std = @import("std");
const types = @import("../types.zig");

const ProgramInfo = types.ProgramInfo;
const ProgramInfoError = types.ProgramInfoError;
const PortInfo = types.PortInfo;
const CheckPortError = types.CheckPortError;
const KillProgramError = types.KillProgramError;

pub fn programInfo(allocator: std.mem.Allocator, io: std.Io, pid: []const u8) !ProgramInfo {
    const command = try std.fmt.allocPrint(allocator, "ps -p {s} -o comm= | xargs basename", .{pid});
    defer allocator.free(command);

    const options = std.process.RunOptions{
        .argv = &.{
            "/bin/zsh",
            "-c",
            command,
        },
    };
    const result = try std.process.run(allocator, io, options);
    defer allocator.free(result.stdout);
    defer allocator.free(result.stderr);

    if (result.stderr.len > 0) {
        return ProgramInfoError.NotFound;
    }

    const program_info: ProgramInfo = .{ .ProcessName = allocator.dupe(u8, result.stdout) catch "" };
    return program_info;
}

pub fn checkPort(allocator: std.mem.Allocator, io: std.Io, port: []const u8) !PortInfo {
    const port_flag = try std.fmt.allocPrint(allocator, "-iTCP:{s}", .{port});
    defer allocator.free(port_flag);

    const options = std.process.RunOptions{
        .argv = &.{
            "lsof",
            "-nP",
            port_flag,
            "-sTCP:LISTEN",
            "-Fn",
        },
    };
    const result = try std.process.run(allocator, io, options);
    defer allocator.free(result.stdout);
    defer allocator.free(result.stderr);
    if (result.stderr.len > 0) {
        return CheckPortError.NotFound;
    }

    const port_info: PortInfo = parsePortInfo(result.stdout);
    if (port_info.LocalPort == 0) {
        return CheckPortError.NotFound;
    }
    return port_info;
}

fn parsePortInfo(stdout: []const u8) PortInfo {
    var port_info = PortInfo{ .LocalAddress = "", .LocalPort = 0, .OwningProcess = 0 };
    var tokens = std.mem.tokenizeAny(u8, stdout, "\n");

    while (tokens.next()) |token| {
        const prefix = token[0];
        switch (prefix) {
            'p' => port_info.OwningProcess = std.fmt.parseInt(u16, token[1..token.len], 10) catch 0,
            'n' => {
                var tokenized_address = std.mem.tokenizeAny(u8, token[1..token.len], ":");
                const address = tokenized_address.next() orelse "";
                const port = tokenized_address.next() orelse "";

                port_info.LocalAddress = address; // NOTE: I got a feeling this will be garbage
                // port_info.LocalAddress = allocator.dupe(u8, address) orelse "";
                port_info.LocalPort = std.fmt.parseInt(u16, port, 10) catch 0;
            },
            else => {},
        }
    }

    return port_info;
}

pub fn killProgram(allocator: std.mem.Allocator, io: std.Io, pid: []const u8) !void {
    const options = std.process.RunOptions{
        .argv = &.{
            "kill",
            pid,
        },
    };
    const result = try std.process.run(allocator, io, options);
    defer allocator.free(result.stdout);
    defer allocator.free(result.stderr);

    if (result.stderr.len > 0) {
        return KillProgramError.NotFound;
    }
}
