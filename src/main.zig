const std = @import("std");
const tar = @import("tarball");

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    const io = init.io;
    var args = init.minimal.args.iterate();
    _ = args.skip();
    const arg = args.next() orelse {
        usage();
        std.process.exit(1);
    };

    if (std.mem.startsWith(u8, arg, "-")) {
        if (std.mem.eql(u8, arg, "-h") or std.mem.eql(u8, arg, "--help")) {
            usage();
        } else {
            std.debug.print("Unknown option: {s}\n", .{arg});
            usage();
            std.process.exit(1);
        }
    } else {
        if (std.mem.eql(u8, arg, "list")) {
            try listParser(&args, io, gpa);
        } else if (std.mem.eql(u8, arg, "extract")) {
            try extractParser(&args, io);
        } else {
            std.debug.print("Unknown command: {s}\n", .{arg});
            usage();
            std.process.exit(1);
        }
    }
}

pub fn listParser(args: *std.process.Args.Iterator, io: std.Io, allocator: std.mem.Allocator) !void {
    var verbose = false;
    var tar_path: ?[]const u8 = null;
    while (args.next()) |arg| {
        if (std.mem.startsWith(u8, arg, "-")) {
            if (std.mem.eql(u8, arg, "-h") or std.mem.eql(u8, arg, "--help")) {
                listUsage();
                return;
            } else if (std.mem.eql(u8, arg, "-v") or std.mem.eql(u8, arg, "--verbose")) {
                verbose = true;
            } else {
                std.debug.print("Unknown option: {s}\n", .{arg});
                listUsage();
                std.process.exit(1);
            }
            continue;
        }

        if (tar_path == null) {
            tar_path = arg;
        }
    }

    if (tar_path) |path| {
        try tar.listContent(io, path, allocator, verbose);
    } else {
        std.debug.print("No tar file given\n", .{});
        listUsage();
        std.process.exit(1);
    }
}

pub fn extractParser(args: *std.process.Args.Iterator, io: std.Io) !void {
    var quiet = false;
    var tar_path: ?[]const u8 = null;
    var output_path: ?[]const u8 = null;
    while (args.next()) |arg| {
        if (std.mem.startsWith(u8, arg, "-")) {
            if (std.mem.eql(u8, arg, "-h") or std.mem.eql(u8, arg, "--help")) {
                extractUsage();
                return;
            } else if (std.mem.eql(u8, arg, "-q") or std.mem.eql(u8, arg, "--quiet")) {
                quiet = true;
            } else {
                std.debug.print("Unknown option: {s}\n", .{arg});
                listUsage();
                std.process.exit(1);
            }
            continue;
        }

        if (tar_path == null) {
            tar_path = arg;
        } else if (output_path == null) {
            output_path = arg;
        }
    }

    if (tar_path) |path| {
        if (output_path) |output| {
            try tar.extract(io, path, output, quiet);
        } else {
            try tar.extract(io, path, ".", quiet);
        }
    } else {
        std.debug.print("No tar file given\n", .{});
        listUsage();
        std.process.exit(1);
    }
}

pub fn usage() void {
    const print = std.debug.print;
    print("ztarball: show and extract a tar file\n\n", .{});
    print("USAGE: ztarball [OPTIONS] COMMAND\n\n", .{});
    print("Available Options:\n", .{});
    print("  -h, --help                Show this help text\n\n", .{});
    print("Available Commands:\n", .{});
    print("  list                      List the content of a tar file\n", .{});
    print("  extract                   Extract a tar file\n\n", .{});
    print("Use ztarball COMMAND -h to see more information.\n", .{});
}

pub fn listUsage() void {
    const print = std.debug.print;
    print("USAGE: ztarball list [OPTIONS] TARFILE\n\n", .{});
    print("Available Options:\n", .{});
    print("  -h, --help                Show this help text\n", .{});
    print("  -v, --verbose             List the content verbosely\n", .{});
}

pub fn extractUsage() void {
    const print = std.debug.print;
    print("USAGE: ztarball extract [OPTIONS] TARFILE [OUTPUT PATH]\n\n", .{});
    print("Available Options:\n", .{});
    print("  -h, --help                Show this help text\n", .{});
    print("  -q, --quiet               Extract the content quietly\n", .{});
}
