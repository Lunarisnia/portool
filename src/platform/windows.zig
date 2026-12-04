const std = @import("std");
const types = @import("../types.zig");

const ProgramInfo = types.ProgramInfo;
const ProgramInfoError = types.ProgramInfoError;
const PortInfo = types.PortInfo;
const CheckPortError = types.CheckPortError;
const KillProgramError = types.KillProgramError;

pub fn programInfo(allocator: std.mem.Allocator, io: std.Io, pid: []const u8) !ProgramInfo {
    const options = std.process.RunOptions{
        .argv = &.{
            "powershell.exe",
            "Get-Process",
            "-Id",
            pid,
            "|",
            "Select-Object",
            "ProcessName",
            "|",
            "ConvertTo-Json",
            "-Compress",
        },
    };
    const result = try std.process.run(allocator, io, options);
    defer allocator.free(result.stderr);
    defer allocator.free(result.stdout);
    if (result.stderr.len > 0) {
        return ProgramInfoError.NotFound;
    }

    const parsed = try std.json.parseFromSlice(ProgramInfo, allocator, result.stdout, .{});
    defer parsed.deinit();

    var program_info = parsed.value;
    program_info.ProcessName = try allocator.dupe(u8, program_info.ProcessName);

    return program_info;
}

test "program not found" {
    const pid = 6767;
    const io = std.testing.io;
    const gpa = std.testing.allocator;

    try std.testing.expectError(ProgramInfoError.NotFound, programInfo(gpa, io, pid));
}

pub fn checkPort(allocator: std.mem.Allocator, io: std.Io, port: []const u8) !PortInfo {
    const options: std.process.RunOptions = std.process.RunOptions{
        .argv = &.{
            "powershell.exe",
            "Get-NetTCPConnection",
            "-LocalPort",
            port,
            "-State",
            "Listen",
            "|",
            "Select-Object",
            "LocalAddress,",
            "LocalPort,",
            "OwningProcess",
            "|",
            "ConvertTo-Json",
            "-Compress",
        },
    };

    const result = try std.process.run(allocator, io, options);
    defer allocator.free(result.stderr);
    defer allocator.free(result.stdout);
    if (result.stderr.len > 0) {
        return CheckPortError.NotFound;
    }

    const parsed = try std.json.parseFromSlice(PortInfo, allocator, result.stdout, .{});
    defer parsed.deinit();

    var port_info = parsed.value;
    port_info.LocalAddress = try allocator.dupe(u8, port_info.LocalAddress);

    return port_info;
}

test "check port 3425" {
    const input = "3425";
    const io = std.testing.io;
    const gpa = std.testing.allocator;

    const port_info = try checkPort(gpa, io, input);
    defer gpa.free(port_info.LocalAddress);

    try std.testing.expectEqualStrings("127.0.0.1", port_info.LocalAddress);
    try std.testing.expectEqual(3425, port_info.LocalPort);
}

test "port not found (I hope)" {
    const input = "49322";
    const io = std.testing.io;
    const gpa = std.testing.allocator;

    try std.testing.expectError(CheckPortError.NotFound, checkPort(gpa, io, input));
}

pub fn killProgram(allocator: std.mem.Allocator, io: std.Io, pid: []const u8) !void {
    const options = std.process.RunOptions{
        .argv = &.{
            "powershell.exe",
            "taskkill",
            "/F /PID",
            pid,
        },
    };
    const result = try std.process.run(allocator, io, options);
    defer allocator.free(result.stderr);
    defer allocator.free(result.stdout);
    if (result.stderr.len > 0) {
        return KillProgramError.NotFound;
    }
}
