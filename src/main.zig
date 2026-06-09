const std = @import("std");
const tar = @import("tarball");

pub fn main(init: std.process.Init) !void {
    const path = "./example/foo.tar";

    // use arena allocator
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    try tar.listContent(init.io, path, allocator, true);
}
