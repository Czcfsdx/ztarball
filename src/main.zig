const std = @import("std");
const String = @import("string").String;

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
    _, // Reserved for future standardization
};

pub const Header = struct {
    raw_bytes: [header_size]u8,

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

    pub fn fileMode(self: *const Header) u64 {
        // For historical reasons, a final NUL or space character should also be used.
        // 7 octal digits -> 0 - (2^21 - 1)
        var sum: u64 = 0;
        for (self.raw_bytes[100..107], 0..7) |b, i| {
            if (b >= '0' and b <= '9') {
                sum += (b - '0') * std.math.pow(u64, 8, (6 - i));
            }
        }
        return sum;
    }

    // Owner's numeric user ID (octal) 108..116
    pub fn ownerIdRaw(self: *const Header) *const [8]u8 {
        return self.raw_bytes[108..116];
    }

    pub fn ownerId(self: *const Header) u64 {
        // For historical reasons, a final NUL or space character should also be used.
        // 7 octal digits -> 0 - (2^21 - 1)
        var sum: u64 = 0;
        for (self.raw_bytes[108..115], 0..7) |b, i| {
            if (b >= '0' and b <= '9') {
                sum += (b - '0') * std.math.pow(u64, 8, (6 - i));
            }
        }
        return sum;
    }

    // Group's numeric user ID (octal) 116..124
    pub fn groupIdRaw(self: *const Header) *const [8]u8 {
        return self.raw_bytes[116..124];
    }

    pub fn groupId(self: *const Header) u64 {
        // For historical reasons, a final NUL or space character should also be used.
        // 7 octal digits -> 0 - (2^21 - 1)
        var sum: u64 = 0;
        for (self.raw_bytes[116..123], 0..7) |b, i| {
            if (b >= '0' and b <= '9') {
                sum += (b - '0') * std.math.pow(u64, 8, (6 - i));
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

    pub fn modificationTime(self: *const Header) std.time.epoch.EpochSeconds {
        // For historical reasons, a final NUL or space character should also be used.
        // 11 octal digits -> 0 - (2^33 - 1)
        var sum: u64 = 0;
        for (self.raw_bytes[136..147], 0..11) |b, i| {
            if (b >= '0' and b <= '9') {
                sum += (b - '0') * std.math.pow(u64, 8, (10 - i));
            }
        }

        return .{ .secs = sum };
    }

    // Checksum for header record 148..156
    pub fn checksum(self: *const Header) *const [8]u8 {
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
    pub fn ustarIndicator(self: *const Header) *const [6]u8 {
        return self.raw_bytes[257..263];
    }

    // UStar version, "00" 263..265
    pub fn ustarVersion(self: *const Header) *const [2]u8 {
        return self.raw_bytes[263..265];
    }

    // Owner user name 265..297
    pub fn ownerNameRaw(self: *const Header) *const [32]u8 {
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
    const path = "./example/foo.tar";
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

    listHeaders(headers, true);
}

fn printHeaderRaw(header: *const Header, index: usize) void {
    std.debug.print("Header[{}]: {{\n", .{index});
    std.debug.print("  File Path: {s}\n", .{header.filePathRaw()});
    std.debug.print("  File Mode: {s}\n", .{header.fileModeRaw()});
    std.debug.print("  Owner's ID: {s}\n", .{header.ownerIdRaw()});
    std.debug.print("  Group's ID: {s}\n", .{header.groupIdRaw()});
    std.debug.print("  File Size: {s}\n", .{header.fileSizeRaw()});
    std.debug.print("  Last Modification Time: {s}\n", .{header.modificationTimeRaw()});
    std.debug.print("  Checksum: {s}\n", .{header.checksum()});
    std.debug.print("  File Type: '{c}'\n", .{header.fileTypeRaw()});
    std.debug.print("  Linked File Name: {s}\n", .{header.linkedFileNameRaw()});
    std.debug.print("  UStar Indicator: {s}\n", .{header.ustarIndicator()});
    std.debug.print("  UStar Version: {s}\n", .{header.ustarVersion()});
    std.debug.print("  Owner Name: {s}\n", .{header.ownerNameRaw()});
    std.debug.print("  Owner Group Name: {s}\n", .{header.ownerGroupNameRaw()});
    std.debug.print("  Device Major Number: {s}\n", .{header.deviceMajor()});
    std.debug.print("  Device Minor Number: {s}\n", .{header.deviceMinor()});
    std.debug.print("  Filename Perfix: {s}\n", .{header.fileNamePrefix()});
    std.debug.print("}}\n", .{});
}

fn listHeaders(headers: []const Header, verbose: bool) void {
    var header_idx: usize = 0;
    const length = headers.len;
    while (header_idx < length) {
        const file_path = headers[header_idx].filePath();
        // filePath starts with 0, means the header is empty block
        if (file_path.len == 0) {
            header_idx += 1;
            continue;
        }

        const file_size = headers[header_idx].fileSize();
        const skip_headers_count = std.math.divCeil(u64, file_size, header_size) catch unreachable;

        if (!verbose) {
            std.debug.print("{s}\n", .{file_path});
        } else {
            const file_type: u8 = switch (headers[header_idx].fileType()) {
                .regular => '-',
                .regular_alt => '-',
                .hard_link => 'h',
                .sym_link => 'l',
                .char_special => 'c',
                .block_special => 'b',
                .directory => 'd',
                .fifo => 'p',
                else => ' ',
            };
            const file_mode = headers[header_idx].fileMode();
            var mode_string: [9]u8 = @splat('-');
            mode_string[0] = if (file_mode & 256 != 0) 'r' else '-';
            mode_string[1] = if (file_mode & 128 != 0) 'w' else '-';
            if (file_mode & 64 != 0) {
                mode_string[2] = if (file_mode & 2048 != 0) 's' else 'x';
            } else {
                mode_string[2] = if (file_mode & 2048 != 0) 'S' else '-';
            }
            mode_string[3] = if (file_mode & 32 != 0) 'r' else '-';
            mode_string[4] = if (file_mode & 16 != 0) 'w' else '-';
            if (file_mode & 8 != 0) {
                mode_string[5] = if (file_mode & 1024 != 0) 's' else 'x';
            } else {
                mode_string[5] = if (file_mode & 1024 != 0) 'S' else '-';
            }
            mode_string[6] = if (file_mode & 4 != 0) 'r' else '-';
            mode_string[7] = if (file_mode & 2 != 0) 'w' else '-';
            if (file_mode & 512 != 0) {
                mode_string[8] = if (file_mode & 1 != 0) 't' else 'T';
            } else {
                mode_string[8] = if (file_mode & 1 != 0) 'x' else '-';
            }

            const uid = headers[header_idx].ownerId();
            const gid = headers[header_idx].groupId();

            const uname = headers[header_idx].ownerName();
            const gname = headers[header_idx].ownerGroupName();

            // format unix timestamp to: %Y-%m-%d %H:%M
            // TODO: this is UTC time, use local timezone.
            const timestamp = headers[header_idx].modificationTime();
            const epoch_day = timestamp.getEpochDay();
            const year_and_day = epoch_day.calculateYearDay();
            const month_and_day = year_and_day.calculateMonthDay();
            const day_seconds = timestamp.getDaySeconds();
            const year = year_and_day.year;
            const month = month_and_day.month.numeric();
            const day = month_and_day.day_index + 1;
            const hour = day_seconds.getHoursIntoDay();
            const minute = day_seconds.getMinutesIntoHour();

            if (uname.len == 0 or gname.len == 0) {
                switch (headers[header_idx].fileType()) {
                    .hard_link =>
                        std.debug.print(
                            "{c}{s} {o}/{o} {:>11} {:>4}-{:0>2}-{:0>2} {:0>2}:{:0>2} {s} ==> {s}\n",
                            .{ file_type, mode_string, uid, gid, file_size, year, month, day,
                              hour, minute, file_path, headers[header_idx].linkedFileName() }
                    ),
                    .sym_link =>
                        std.debug.print(
                            "{c}{s} {o}/{o} {:>11} {:>4}-{:0>2}-{:0>2} {:0>2}:{:0>2} {s} --> {s}\n",
                            .{ file_type, mode_string, uid, gid, file_size, year, month, day,
                              hour, minute, file_path, headers[header_idx].linkedFileName() }
                    ),
                    else =>
                        std.debug.print(
                            "{c}{s} {o}/{o} {:>11} {:>4}-{:0>2}-{:0>2} {:0>2}:{:0>2} {s}\n",
                            .{ file_type, mode_string, uid, gid, file_size, year, month, day,
                              hour, minute, file_path }
                    ),
                }
            }
            else {
                switch (headers[header_idx].fileType()) {
                    .hard_link =>
                        std.debug.print(
                            "{c}{s} {s}/{s} {:>11} {:>4}-{:0>2}-{:0>2} {:0>2}:{:0>2} {s} ==> {s}\n",
                            .{ file_type, mode_string, uname, gname, file_size, year, month, day,
                              hour, minute, file_path, headers[header_idx].linkedFileName() }
                    ),
                    .sym_link =>
                        std.debug.print(
                            "{c}{s} {s}/{s} {:>11} {:>4}-{:0>2}-{:0>2} {:0>2}:{:0>2} {s} --> {s}\n",
                            .{ file_type, mode_string, uname, gname, file_size, year, month, day,
                              hour, minute, file_path, headers[header_idx].linkedFileName() }
                    ),
                    else =>
                        std.debug.print(
                            "{c}{s} {s}/{s} {:>11} {:>4}-{:0>2}-{:0>2} {:0>2}:{:0>2} {s}\n",
                            .{ file_type, mode_string, uname, gname, file_size, year, month, day,
                              hour, minute, file_path }
                    ),
                }
            }
        }

        header_idx += 1 + skip_headers_count;
    }
}
