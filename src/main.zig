const std = @import("std");

pub fn main(init: std.process.Init) !void {
    // const allocator = std.heap.page_allocator;
    const io = init.io;
    // This is appropriate for anything that lives as long as the process.
    const arena: std.mem.Allocator = init.arena.allocator();

    try checkPort(arena, io, "3425");
}

const PortInfo = struct {
    LocalAddress: []const u8,
    LocalPort: u16,
    OwningProcess: u16,
};

// TODO: Handle bad input by also writing its test
// TODO: check OS
fn checkPort(allocator: std.mem.Allocator, io: std.Io, port: []const u8) !void {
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
    const parsed = try std.json.parseFromSlice(PortInfo, allocator, result.stdout, .{});
    defer parsed.deinit();
    const portInfo = parsed.value;

    std.debug.print("Result: {} {any}\n", .{ portInfo.OwningProcess, port });
}
