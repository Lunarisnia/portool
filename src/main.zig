const std = @import("std");

// TODO: add capability to kill what is listening on that port
// TODO: make it work on linux/mac
pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena: std.mem.Allocator = init.arena.allocator();

    var stdout_writer = std.Io.File.stdout().writer(io, &.{});
    const stdout = &stdout_writer.interface;

    const args = try init.minimal.args.toSlice(arena);
    if (args.len != 2) {
        try stdout.print("Usage: portool <port>\n", .{});
        return;
    }

    const port = args[1];
    const port_info = checkPort(arena, io, port) catch |err| {
        if (err == CheckPortError.NotFound) {
            try stdout.print("Port {s}: Is currently free!\n", .{port});
            return;
        }
        return err;
    };

    const program_info = try programInfo(arena, io, port_info.OwningProcess);
    try stdout.print("Port {s}: Is currently being used\n", .{port});
    try stdout.print("Program Name: {s}\n", .{program_info.ProcessName});
}

const ProgramInfo = struct {
    ProcessName: []u8,
};

fn programInfo(allocator: std.mem.Allocator, io: std.Io, pid: u16) !ProgramInfo {
    const pid_str = try std.fmt.allocPrint(allocator, "{d}", .{pid});
    defer allocator.free(pid_str);
    const options = std.process.RunOptions{
        .argv = &.{
            "powershell.exe",
            "Get-Process",
            "-Id",
            pid_str,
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

    const parsed = try std.json.parseFromSlice(ProgramInfo, allocator, result.stdout, .{});
    defer parsed.deinit();

    var program_info = parsed.value;
    program_info.ProcessName = try allocator.dupe(u8, program_info.ProcessName);

    return program_info;
}

const PortInfo = struct {
    LocalAddress: []const u8,
    LocalPort: u16,
    OwningProcess: u16,
};

const CheckPortError = error{
    NotFound,
};

// TODO: check OS
fn checkPort(allocator: std.mem.Allocator, io: std.Io, port: []const u8) !PortInfo {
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

    const portInfo = try checkPort(gpa, io, input);
    defer gpa.free(portInfo.LocalAddress);

    try std.testing.expectEqualStrings("127.0.0.1", portInfo.LocalAddress);
    try std.testing.expectEqual(3425, portInfo.LocalPort);
}

test "port not found (I hope)" {
    const input = "49322";
    const io = std.testing.io;
    const gpa = std.testing.allocator;

    try std.testing.expectError(CheckPortError.NotFound, checkPort(gpa, io, input));
}
