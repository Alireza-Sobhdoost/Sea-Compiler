const std = @import("std");

pub const SourceFile = struct {
    path: []const u8,
    content: []const u8,
};

pub fn readSourceFile(allocator: std.mem.Allocator) !SourceFile {
    const args = try std.process.argsAlloc(allocator);
    defer std.process.argsFree(allocator, args);

    if (args.len < 2) {
        std.debug.print("Usage: {s} <source_file.sea>\n", .{args[0]});
        std.process.exit(1);
    }

    const file_path = args[1];

    const absolute_path = std.fs.realpathAlloc(allocator, file_path) catch |err| switch (err) {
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

    const file = std.fs.openFileAbsolute(absolute_path, .{}) catch |err| switch (err) {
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
    defer file.close();

    const content = file.readToEndAlloc(allocator, 10 * 1024 * 1024) catch |err| switch (err) {
        error.IsDir => {
            std.debug.print("Error: Path is a directory: {s}\n", .{file_path});
            std.process.exit(1);
        },
        error.FileTooBig => {
            std.debug.print("Error: File too large (max 10MB): {s}\n", .{file_path});
            std.process.exit(1);
        },
        else => {
            std.debug.print("Error: Cannot read file: {s} ({s})\n", .{ file_path, @errorName(err) });
            std.process.exit(1);
        },
    };

    return SourceFile{
        .path = file_path,
        .content = content,
    };
}
