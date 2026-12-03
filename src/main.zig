const std = @import("std");

const ptool = @import("ptool.zig");
const cli = @import("cli.zig");

// TODO: make it work on linux/mac
pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const arena: std.mem.Allocator = init.arena.allocator();

    var stdout_writer = std.Io.File.stdout().writer(io, &.{});
    const stdout = &stdout_writer.interface;

    const args = try init.minimal.args.toSlice(arena);
    try cli.run(arena, io, args, stdout);
}
