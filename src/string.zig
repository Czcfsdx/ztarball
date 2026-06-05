const std = @import("std");

pub const String = struct {
    /// internal buffer
    buffer: ?[]u8,
    /// size of the string in the internal buffer
    size: usize,
    /// allocator to manage the buffer
    allocator: std.mem.Allocator,

    /// Errors that may occur when using String
    pub const Error = error{
        OutOfMemory,
    };

    /// Private functions

    /// Ensure the capacity of the buffer is greater than (need + self.size)
    fn ensureCapacity(self: *String, need: usize) Error!void {
        if (self.buffer) |buffer| {
            const capacity = buffer.len;
            if (self.size + need <= capacity) return;
            var new_capacity = capacity  * 2;
            if (new_capacity < self.size + need) new_capacity = self.size + need;
            self.buffer = self.allocator.realloc(buffer, new_capacity) catch return Error.OutOfMemory;
        } else {
            self.buffer = self.allocator.alloc(u8, need) catch return Error.OutOfMemory;
        }
    }

    /// Public API

    /// Creates a String with given allocator
    pub fn init(allocator: std.mem.Allocator) String {
        return .{
            .buffer = null,
            .size = 0,
            .allocator = allocator,
        };
    }

    /// Creates a String with given allocator and given capacity
    pub fn initWithCapacity(allocator: std.mem.Allocator, capacity: usize) Error!String {
        const buffer = allocator.alloc(u8, capacity) catch return Error.OutOfMemory;
        return .{
            .buffer = buffer,
            .size = 0,
            .allocator = allocator,
        };
    }

    /// Creates a String with given allocator and given content
    pub fn initWithContent(allocator: std.mem.Allocator, content: []const u8) Error!String {
        var string = initWithCapacity(allocator, content.len);
        try string.append(content);
        return string;
    }


    /// Deallocates the internal buffer
    pub fn deinit(self: *String) void {
        if (self.buffer) |buffer| self.allocator.free(buffer);
    }

    /// Shrink the capacity of String to fit it's size
    pub fn shrinkToFit(self: *String) Error!void {
        if (self.buffer) |buffer| {
            if (buffer.len <= self.size) {
                self.size = buffer.len;
                return;
            }
            self.buffer = self.allocator.realloc(buffer, self.size) catch return Error.OutOfMemory;
        }
    }

    /// Appends a string array into the end of the String buffer
    pub fn append(self: *String, str: []const u8) Error!void {
        try self.ensureCapacity(str.len);
        const buffer = self.buffer.?;
        for (0..str.len) |i| {
            buffer[self.size+i] = str[i];
        }
        self.size += str.len;
    }

    /// Appends another String's buffer into the end of this String buffer
    pub fn appendString(self: *String, other: *const String) Error!void {
        if (other.size == 0) return;
        if (other.buffer) |buffer| {
            try self.ensureCapacity(other.size);
            for (0..other.size) |i| {
                buffer[self.size+i] = other.buffer[i];
            }
            self.size += other.size;
        } else return;
    }

    /// Appends format string into the end of this String buffer
    pub fn appendFmt(self: *String, comptime fmt: []const u8, args: anytype) Error!void {
        const new_content = std.fmt.allocPrint(self.allocator, fmt, args) catch return Error.OutOfMemory;
        defer self.allocator.free(new_content);
        try self.append(new_content);
    }

    /// Returns the slice of the String buffer
    pub fn toStr(self: *String) []const u8 {
        if (self.buffer) |buffer| return buffer[0..self.size];
        return "";
    }

    /// Clears the contents of the String but leaves the capacity
    pub fn clear(self: *String) void {
        self.size = 0;
        if (self.buffer) |buffer| buffer[self.size] = 0;
    }

    /// Reserves enough capacity in the String
    pub fn reserve(self: *String, capacity: usize) Error!void {
        if (self.buffer) |buffer| {
            if (capacity <= buffer.len) return;
            self.buffer = self.allocator.realloc(buffer, capacity) catch return Error.OutOfMemory;
        } else {
            self.buffer = self.allocator.alloc(u8, capacity) catch return Error.OutOfMemory;
        }
    }

};
