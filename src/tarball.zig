const std = @import("std");
const String = @import("string").String;

const tm = extern struct {
    tm_sec: c_int,
    tm_min: c_int,
    tm_hour: c_int,
    tm_mday: c_int,
    tm_mon: c_int,
    tm_year: c_int,
    tm_wday: c_int,
    tm_yday: c_int,
    tm_isdst: c_int,
};
extern "c" fn localtime(timer: *const std.c.time_t) *tm;

const header_size = 512;

const TypeFlag = enum(u8) {
    regular = '0',
    regular_alt = 0,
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
    _, // Reserved for future standardization
};

pub const Header = struct {
    raw_bytes: *[header_size]u8,

    // File path and name 0..100
    pub fn filePathRaw(self: *const Header) *const [100]u8 {
        return self.raw_bytes[0..100];
    }

    pub fn filePath(self: *const Header) []const u8 {
        var index: usize = 0;
        while (index < 100) : (index += 1) {
            if (self.raw_bytes[index] == 0) {
                break;
            }
        }
        return self.raw_bytes[0..index];
    }

    // File mode (octal) 100..108
    pub fn fileModeRaw(self: *const Header) *const [8]u8 {
        return self.raw_bytes[100..108];
    }

    pub fn fileMode(self: *const Header) u32 {
        // For historical reasons, a final NUL or space character should also be used.
        // 7 octal digits -> 0 - (2^21 - 1)
        var sum: u32 = 0;
        for (self.raw_bytes[100..107], 0..7) |b, i| {
            if (b >= '0' and b <= '9') {
                sum += (b - '0') * std.math.pow(u32, 8, @intCast(6 - i));
            }
        }
        return sum;
    }

    // Owner's numeric user ID (octal) 108..116
    pub fn ownerIdRaw(self: *const Header) *const [8]u8 {
        return self.raw_bytes[108..116];
    }

    pub fn ownerId(self: *const Header) std.c.uid_t {
        // For historical reasons, a final NUL or space character should also be used.
        // 7 octal digits -> 0 - (2^21 - 1)
        var sum: u32 = 0;
        for (self.raw_bytes[108..115], 0..7) |b, i| {
            if (b >= '0' and b <= '9') {
                sum += (b - '0') * std.math.pow(u32, 8, @intCast(6 - i));
            }
        }
        return sum;
    }

    // Group's numeric user ID (octal) 116..124
    pub fn groupIdRaw(self: *const Header) *const [8]u8 {
        return self.raw_bytes[116..124];
    }

    pub fn groupId(self: *const Header) std.c.gid_t {
        // For historical reasons, a final NUL or space character should also be used.
        // 7 octal digits -> 0 - (2^21 - 1)
        var sum: u32 = 0;
        for (self.raw_bytes[116..123], 0..7) |b, i| {
            if (b >= '0' and b <= '9') {
                sum += (b - '0') * std.math.pow(u32, 8, @intCast(6 - i));
            }
        }
        return sum;
    }

    // File size in bytes (octal) 124..136
    pub fn fileSizeRaw(self: *const Header) *const [12]u8 {
        return self.raw_bytes[124..136];
    }

    pub fn fileSize(self: *const Header) u64 {
        // For historical reasons, a final NUL or space character should also be used.
        // Thus although there are 12 bytes reserved for storing the file size, only 11 octal digits can be stored.
        // 11 octal digits -> 0 - (2^33 - 1)
        var sum: u64 = 0;
        for (self.raw_bytes[124..135], 0..11) |b, i| {
            if (b >= '0' and b <= '9') {
                sum += (b - '0') * std.math.pow(u64, 8, (10 - i));
            }
        }
        return sum;
    }

    // Last modification time in numeric Unix time format (octal)
    pub fn modificationTimeRaw(self: *const Header) *const [12]u8 {
        return self.raw_bytes[136..148];
    }

    pub fn modificationTime(self: *const Header) u64 {
        // For historical reasons, a final NUL or space character should also be used.
        // 11 octal digits -> 0 - (2^33 - 1)
        var sum: u64 = 0;
        for (self.raw_bytes[136..147], 0..11) |b, i| {
            if (b >= '0' and b <= '9') {
                sum += (b - '0') * std.math.pow(u64, 8, (10 - i));
            }
        }
        return sum;
    }

    // Checksum for header record 148..156
    pub fn checksumRaw(self: *const Header) *const [8]u8 {
        return self.raw_bytes[148..156];
    }

    // Type flag 156
    pub fn fileTypeRaw(self: *const Header) u8 {
        return self.raw_bytes[156];
    }

    pub fn fileType(self: *const Header) TypeFlag {
        return @enumFromInt(self.raw_bytes[156]);
    }

    // Name of linked file 157..257
    pub fn linkedFileNameRaw(self: *const Header) *const [100]u8 {
        return self.raw_bytes[157..257];
    }

    pub fn linkedFileName(self: *const Header) []const u8 {
        var index: usize = 157;
        while (index < 257) : (index += 1) {
            if (self.raw_bytes[index] == 0) {
                break;
            }
        }
        return self.raw_bytes[157..index];
    }

    // UStar indicator, "ustar", then NULL 257..263
    pub fn ustarIndicatorRaw(self: *const Header) *const [6]u8 {
        return self.raw_bytes[257..263];
    }

    // UStar version, "00" 263..265
    pub fn ustarVersionRaw(self: *const Header) *const [2]u8 {
        return self.raw_bytes[263..265];
    }

    // Owner user name 265..297
    pub fn ownerNameRawRaw(self: *const Header) *const [32]u8 {
        return self.raw_bytes[265..297];
    }

    pub fn ownerName(self: *const Header) []const u8 {
        var index: usize = 265;
        while (index < 297) : (index += 1) {
            if (self.raw_bytes[index] == 0) {
                break;
            }
        }
        return self.raw_bytes[265..index];
    }

    // Owner group name 297..329
    pub fn ownerGroupNameRaw(self: *const Header) *const [32]u8 {
        return self.raw_bytes[297..329];
    }

    pub fn ownerGroupName(self: *const Header) []const u8 {
        var index: usize = 297;
        while (index < 329) : (index += 1) {
            if (self.raw_bytes[index] == 0) {
                break;
            }
        }
        return self.raw_bytes[297..index];
    }

    // Device major number 329..337
    pub fn deviceMajorRaw(self: *const Header) *const [8]u8 {
        return self.raw_bytes[329..337];
    }

    // Device minor number 337..345
    pub fn deviceMinorRaw(self: *const Header) *const [8]u8 {
        return self.raw_bytes[337..345];
    }

    // Filename prefix 345..500
    pub fn fileNamePrefixRaw(self: *const Header) *const [155]u8 {
        return self.raw_bytes[345..500];
    }
};

pub fn isValidTar(io: std.Io, file_path: []const u8) !bool {
    const file = try std.Io.Dir.cwd().openFile(io, file_path, .{ .mode = .read_only });
    defer file.close(io);

    var buffer: [header_size]u8 = undefined;
    var reader = file.reader(io, &buffer);

    const bytes = reader.interface.peekArray(header_size) catch |err| switch (err) {
        error.EndOfStream => return false,
        else => return err,
     };
    const header = Header{ .raw_bytes = bytes };
    const indicator = header.ustarIndicatorRaw();
    return std.mem.eql(u8, indicator[0..5], "ustar") and (indicator[5] == 0 or indicator[5] == ' ');
}

pub fn listContent(io: std.Io, tar_path: []const u8, allocator: std.mem.Allocator, verbose: bool) !void {
    if (!try isValidTar(io, tar_path)) {
        std.log.err("{s} may not be a valid tar file", .{ tar_path });
        return;
    }
    const file = try std.Io.Dir.cwd().openFile(io, tar_path, .{ .mode = .read_only });
    defer file.close(io);

    var stdout_buffer: [1024]u8 = undefined;
    var stdout_writer = std.Io.File.stdout().writer(io, &stdout_buffer);

    var buffer: [header_size]u8 = undefined;
    var reader = file.reader(io, &buffer);
    var headerStr = String.init(allocator);
    defer headerStr.deinit();
    var skip_headers_count: u64 = 0; // skip the header which is file contents

    while (true) {
        // The file size of a tar file should be a multiple of header_size (512)
        const bytes = reader.interface.takeArray(header_size) catch |err| switch(err) {
            error.EndOfStream => break, // reach the end of the file
            else => return err,
        };
        if (skip_headers_count > 0) {
            skip_headers_count -= 1;
            continue;
        }
        const header = Header{ .raw_bytes = bytes };

        const file_path = header.filePath();
        // filePath starts with 0, means the header is zero-padding header
        if (file_path.len == 0) continue;

        const file_size = header.fileSize();
        skip_headers_count = std.math.divCeil(u64, file_size, header_size) catch unreachable;

        if (!verbose) {
            try headerStr.appendFmt("{s}\n", .{file_path});
        } else  {
            var type_mode_str: [10]u8 = @splat('-');
            type_mode_str[0] = switch (header.fileType()) {
                .regular, .regular_alt => '-',
                .hard_link => 'h',
                .sym_link => 'l',
                .char_special => 'c',
                .block_special => 'b',
                .directory => 'd',
                .fifo => 'p',
                else => ' ',
            };

            const file_mode = header.fileMode();
            type_mode_str[1] = if (file_mode & 256 != 0) 'r' else '-';
            type_mode_str[2] = if (file_mode & 128 != 0) 'w' else '-';
            if (file_mode & 64 != 0) {
                type_mode_str[3] = if (file_mode & 2048 != 0) 's' else 'x';
            } else {
                type_mode_str[3] = if (file_mode & 2048 != 0) 'S' else '-';
            }
            type_mode_str[4] = if (file_mode & 32 != 0) 'r' else '-';
            type_mode_str[5] = if (file_mode & 16 != 0) 'w' else '-';
            if (file_mode & 8 != 0) {
                type_mode_str[6] = if (file_mode & 1024 != 0) 's' else 'x';
            } else {
                type_mode_str[6] = if (file_mode & 1024 != 0) 'S' else '-';
            }
            type_mode_str[7] = if (file_mode & 4 != 0) 'r' else '-';
            type_mode_str[8] = if (file_mode & 2 != 0) 'w' else '-';
            if (file_mode & 512 != 0) {
                type_mode_str[9] = if (file_mode & 1 != 0) 't' else 'T';
            } else {
                type_mode_str[9] = if (file_mode & 1 != 0) 'x' else '-';
            }

            try headerStr.append(type_mode_str[0..type_mode_str.len]);

            const uname = header.ownerName();
            const gname = header.ownerGroupName();
            if (uname.len == 0 or gname.len == 0) {
                const uid = header.ownerId();
                const gid = header.groupId();
                try headerStr.appendFmt(" {o}/{o}", .{ uid, gid });
            } else {
                try headerStr.appendFmt(" {s}/{s}", .{ uname, gname });
            }

            try headerStr.appendFmt(" {:>11}", .{ file_size });

            // format unix timestamp to: %Y-%m-%d %H:%M
            const timer: std.c.time_t = @intCast(header.modificationTime());
            const local_tm = localtime(&timer);
            const year: usize = @intCast(local_tm.tm_year + 1900);
            const month: usize = @intCast(local_tm.tm_mon + 1);
            const day: usize = @intCast(local_tm.tm_mday);
            const hour: usize = @intCast(local_tm.tm_hour);
            const min: usize = @intCast(local_tm.tm_min);
            try headerStr.appendFmt(
                " {d:0>4}-{:0>2}-{:0>2} {:0>2}:{:0>2}",
                .{ year, month, day, hour, min }
            );

            switch (header.fileType()) {
                .hard_link => try headerStr.appendFmt(" {s} ==> {s}\n", .{ file_path, header.linkedFileName() }),
                .sym_link => try headerStr.appendFmt(" {s} --> {s}\n", .{ file_path, header.linkedFileName() }),
                else => try headerStr.appendFmt(" {s}\n", .{ file_path }),
            }
        }
        try stdout_writer.interface.writeAll(headerStr.toStr());
        try stdout_writer.flush();
        headerStr.clear();
    }
}

pub fn extract(io: std.Io, tar_path: []const u8, target_dir: []const u8, quiet: bool) !void {
    const dir = try std.Io.Dir.cwd().openDir(io, target_dir, .{});
    defer dir.close(io);

    if (!try isValidTar(io, tar_path)) {
        std.log.err("{s} may not be a valid tar file", .{ tar_path });
        return;
    }
    const tar_file = try std.Io.Dir.cwd().openFile(io, tar_path, .{ .mode = .read_only });
    defer tar_file.close(io);

    var buffer: [header_size]u8 = undefined;
    var reader = tar_file.reader(io, &buffer);

    while (true) {
        // The file size of a tar file should be a multiple of header_size (512)
        const bytes = reader.interface.takeArray(header_size) catch |err| switch(err) {
            error.EndOfStream => break, // reach the end of the tar file
            else => return err,
        };
        const header = Header{ .raw_bytes = bytes };

        // filePath starts with 0, means the header is zero-padding header
        const file_path = header.filePath();
        if (file_path.len == 0) continue;
        if (!quiet) std.log.info("Extracting : {s}", .{ file_path });

        switch (header.fileType()) {
            .regular, .regular_alt => {
                const permissions: std.Io.File.Permissions = @enumFromInt(header.fileMode());
                var file = try dir.createFile(io, file_path, .{ .permissions = permissions });
                defer file.close(io);

                try tarSetFileOwner(dir, io, file_path, @intCast(header.ownerId()), @intCast(header.groupId()));
                try tarSetFileMtime(dir, io, file_path, header.modificationTime());

                var write_buffer: [header_size]u8 = undefined;
                var writer = file.writer(io, &write_buffer);

                var file_size = header.fileSize();
                while (file_size >= header_size) {
                    const contents = try reader.interface.takeArray(header_size);
                    try writer.interface.writeAll(contents);
                    try writer.interface.flush();
                    file_size -= header_size;
                }
                if (file_size > 0) {
                    const contents = try reader.interface.takeArray(header_size);
                    try writer.interface.writeAll(contents[0..file_size]);
                    try writer.interface.flush();
                }
            },

            .directory => {
                const permissions: std.Io.File.Permissions = @enumFromInt(header.fileMode());
                try dir.createDir(io, file_path, permissions);
                try tarSetFileOwner(dir, io, file_path, @intCast(header.ownerId()), @intCast(header.groupId()));
                try tarSetFileMtime(dir, io, file_path, header.modificationTime());
            },

            .sym_link => {
                try dir.symLink(io, header.linkedFileName(), file_path, .{});
                try tarSetFileOwner(dir, io, file_path, @intCast(header.ownerId()), @intCast(header.groupId()));
                try tarSetFileMtime(dir, io, file_path, header.modificationTime());
            },

            .hard_link => {
                const linked_path = header.linkedFileName();
                const linkd_basename = std.fs.path.basename(linked_path);
                const linkd_dirname = std.fs.path.dirname(linked_path) orelse continue;
                const linkd_dir = try dir.createDirPathOpen(io, linkd_dirname, .{});
                try linkd_dir.hardLink(linkd_basename, dir, file_path, io, .{});
                try tarSetFileOwner(dir, io, file_path, @intCast(header.ownerId()), @intCast(header.groupId()));
                try tarSetFileMtime(dir, io, file_path, header.modificationTime());
            },

            else => {
                std.log.warn("the file type of {s} is {}, which is not support yet.", .{file_path, header.fileType()});
            },
        }
    }
}

fn tarSetFileOwner(dir: std.Io.Dir, io: std.Io, sub_path: []const u8, owner: std.c.uid_t, group: std.c.gid_t) !void {
    // zig 0.17.0-dev.690+c5a61e899 hasn't implement `dirSetFileOwner`
    // So we use `std.c.fchownat` to do it.
    const ev: *std.Io.Evented = @ptrCast(@alignCast(io.userdata));
    _ = ev;

    var path_buffer: [std.c.PATH_MAX]u8 = undefined;
    const sub_path_posix = try std.Io.Threaded.pathToPosix(sub_path, &path_buffer);

    // TODO: may we can pass some option for flags
    const flags: u32 = 0;

    const errnoBug = std.Io.Threaded.errnoBug;
    while (true) switch (std.c.errno(std.c.fchownat(dir.handle, sub_path_posix, owner, group, flags))) {
        .SUCCESS => return,
        .INTR => {},
        .BADF => |err| return errnoBug(err), // always a race condition
        .FAULT => |err| return errnoBug(err),
        .INVAL => |err| return errnoBug(err),
        .ACCES => return error.AccessDenied,
        .PERM => return error.PermissionDenied,
        .ROFS => return error.ReadOnlyFileSystem,
        else => |err| return std.posix.unexpectedErrno(err),
    };
}

fn tarSetFileMtime(dir: std.Io.Dir, io: std.Io, sub_path: []const u8, mtime_s: u64) !void {
    // TODO: Some file can't set correctly, but others file can. Why?
    const mtime_ns = @as(i96, mtime_s) * std.time.ns_per_s;
    const timestamp = std.Io.File.SetTimestamp.init(.{.nanoseconds = mtime_ns});
    try dir.setTimestamps(io, sub_path, .{.access_timestamp = .now, .modify_timestamp = timestamp});
}
