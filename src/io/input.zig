const std = @import("std");
const globals = @import("../globals.zig");

pub const SourceFile = struct {
    path: []const u8,
    content: []const u8,
};

pub fn readSourceFile(
    allocator: std.mem.Allocator,
    args: []const [:0]const u8,
) !SourceFile {
    if (args.len < 2) {
        std.debug.print("Usage: {s} <source_file.sea>\n", .{args[0]});
        std.process.exit(1);
    }

    const file_path = args[1];
    const dir = std.Io.Dir.cwd();

    const absolute_path = dir.realPathFileAlloc(globals.io.?, file_path, allocator) catch |err| switch (err) {
        error.FileNotFound => {
            std.debug.print("Error: File not found: {s}\n", .{file_path});
            std.process.exit(1);
        },
        else => {
            std.debug.print("Error: Invalid path: {s} ({s})\n", .{ file_path, @errorName(err) });
            std.process.exit(1);
        },
    };
    defer allocator.free(absolute_path);

    const content = dir.readFileAlloc(
        globals.io.?,
        file_path,
        allocator,
        .limited(10 * 1024 * 1024),
    ) catch |err| switch (err) {
        error.FileNotFound => {
            std.debug.print("Error: File not found: {s}\n", .{file_path});
            std.process.exit(1);
        },
        error.AccessDenied => {
            std.debug.print("Error: Permission denied: {s}\n", .{file_path});
            std.process.exit(1);
        },
        else => {
            std.debug.print("Error: Cannot open file: {s} ({s})\n", .{ file_path, @errorName(err) });
            std.process.exit(1);
        },
    };

    return SourceFile{
        .path = file_path,
        .content = content,
    };
}
