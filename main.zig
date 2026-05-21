const std = @import("std");

const header_size = 512;

const TypeFlag = enum(u8) {
    regular = '0',
    regular_alt = '\x00',
    hard_link = '1',
    sym_link = '2',
    char_special = '3',
    block_special = '4',
    directory = '5',
    fifo = '6',
    // Contiguous file is formally marked as reserved in the POSIX standard, but was meant to indicate files which ought to be contiguously allocated on disk. Few operating systems support creating such files explicitly, and hence most tar programs do not support them, and will treat type 7 files as if they were regular file (type 0)
    contiguous = '7',
    pax_global = 'g', // Global extended header with meta data (POSIX.1-2001)
    pax_extend = 'x', // Extended header with metadata for the next file in the archive (POSIX.1-2001)
    _ // Reserved for future standardization
};

pub const Header = struct {
    raw_bytes: [header_size]u8,

    // File path and name 0..100
    pub fn filePath(self: *const Header) *const [100]u8 {
        return self.raw_bytes[0..100];
    }

    // File mode (octal) 100..108
    pub fn fileMode(self: *const Header) *const [8]u8 {
        return self.raw_bytes[100..108];
    }

    // Owner's numeric user ID (octal) 108..116
    pub fn ownerId(self: *const Header) *const [8]u8 {
        return self.raw_bytes[108..116];
    }

    // Group's numeric user ID (octal) 116..124
    pub fn groupId(self: *const Header) *const [8]u8 {
        return self.raw_bytes[116..124];
    }

    // File size in bytes (octal) 124..136
    pub fn fileSize(self: *const Header) *const [12]u8 {
        return self.raw_bytes[124..136];
    }

    // Last modification time in numeric Unix time format (octal)
    pub fn modificationTime(self: *const Header) *const [12]u8 {
        return self.raw_bytes[136..148];
    }

    // Checksum for header record 148..156
    pub fn checksum(self: *const Header) *const [8]u8 {
        return self.raw_bytes[148..156];
    }

    // Type flag 156
    // TODO: use TypeFlag
    pub fn fileType(self: *const Header) u8 {
        return self.raw_bytes[156];
    }

    // Name of linked file 157..257
    pub fn linkedFileName(self: *const Header) *const [100]u8 {
        return self.raw_bytes[157..257];
    }

    // UStar indicator, "ustar", then NULL 257..263
    pub fn ustarIndicator(self: *const Header) *const [6]u8 {
        return self.raw_bytes[257..263];
    }

    // UStar version, "00" 263..265
    pub fn ustarVersion(self: *const Header) *const [2]u8 {
        return self.raw_bytes[263..265];
    }

    // Owner user name 265..297
    pub fn ownerName(self: *const Header) *const [32]u8 {
        return self.raw_bytes[265..297];
    }

    // Owner group name 297..329
    pub fn ownerGroupName(self: *const Header) *const [32]u8 {
        return self.raw_bytes[297..329];
    }

    // Device major number 329..337
    pub fn deviceMajor(self: *const Header) *const [8]u8 {
        return self.raw_bytes[329..337];
    }

    // Device minor number 337..345
    pub fn deviceMinor(self: *const Header) *const [8]u8 {
        return self.raw_bytes[337..345];
    }

    // Filename prefix 345..500
    pub fn fileNamePrefix(self: *const Header) *const [155]u8 {
        return self.raw_bytes[345..500];
    }
};

pub fn main(init: std.process.Init) !void {
    const path = "./foo.tar";
    const cwd = std.Io.Dir.cwd();
    // use arena allocator
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();
    const raw = try std.Io.Dir.readFileAlloc(cwd, init.io, path, allocator, std.Io.Limit.unlimited);

    // the number of the bytes in the tar file should be a multiple of header_size(512)
    std.debug.assert(raw.len % header_size == 0);
    const count_headers = raw.len / header_size;

    var headers = try allocator.alloc(Header, count_headers);
    for (0..count_headers) |i| {
        headers[i] = .{ .raw_bytes = (raw[i * header_size ..])[0..header_size].* };
    }

    for (0..count_headers) |i| {
        printHeader(&headers[i], i);
    }

}

fn printHeader(header: *const Header, index: usize) void {
    std.debug.print("Header[{}]: {{\n", .{index});
    std.debug.print("  File Path: {s}\n", .{header.filePath()});
    std.debug.print("  File Mode: {s}\n", .{header.fileMode()});
    std.debug.print("  Owner's ID: {s}\n", .{header.ownerId()});
    std.debug.print("  Group's ID: {s}\n", .{header.groupId()});
    std.debug.print("  File Size: {s}\n", .{header.fileSize()});
    std.debug.print("  Last Modification Time: {s}\n", .{header.modificationTime()});
    std.debug.print("  Checksum: {s}\n", .{header.checksum()});
    std.debug.print("  File Type: '{c}'\n", .{header.fileType()});
    std.debug.print("  Linked File Name: {s}\n", .{header.linkedFileName()});
    std.debug.print("  UStar Indicator: {s}\n", .{header.ustarIndicator()});
    std.debug.print("  UStar Version: {s}\n", .{header.ustarVersion()});
    std.debug.print("  Owner Name: {s}\n", .{header.ownerName()});
    std.debug.print("  Owner Group Name: {s}\n", .{header.ownerGroupName()});
    std.debug.print("  Device Major Number: {s}\n", .{header.deviceMajor()});
    std.debug.print("  Device Minor Number: {s}\n", .{header.deviceMinor()});
    std.debug.print("  Filename Perfix: {s}\n", .{header.fileNamePrefix()});
    std.debug.print("}}\n", .{});
}
