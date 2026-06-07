const std = @import("std");
const tar = @import("tarball");

pub fn main(init: std.process.Init) !void {
    const path = "./example/foo.tar";
    const cwd = std.Io.Dir.cwd();

    // use arena allocator
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    try tar.list(cwd, init.io, path, allocator, true);
}
