const std = @import("std");
const json = std.json;
const Token = @import("../lexer/token.zig").Token;
const TokenType = @import("../lexer/token.zig").TokenType;
const globals = @import("../globals.zig");

pub fn sendTokens(allocator: std.mem.Allocator, tokens: []const Token) !void {
    var out = std.Io.Writer.Allocating.init(allocator);
    defer out.deinit();
    const writer = &out.writer;

    try writer.writeAll("{\"type\":\"tokens\",\"data\":[");

    for (tokens, 0..) |token, i| {
        if (i > 0) try writer.writeAll(",");
        try json.Stringify.value(.{
            .type = token.typeToString(),
            .lexeme = token.lexeme,
            .line = token.line,
            .col = token.col,
        }, .{}, writer);
    }

    try writer.writeAll("]}\n");

    //// const stdout = std.fs.File{ .handle = 1 }; // ! deprecated
    const stdout = std.Io.File.stdout(); //* new vresion
    ////try stdout.wr(out.written());// ! deprecated
    try stdout.writeStreamingAll(globals.io.?, out.written());
}

pub fn sendError(allocator: std.mem.Allocator, msg: []const u8, line: u32, col: u32) !void {
    var out = std.Io.Writer.Allocating.init(allocator);
    defer out.deinit();
    const writer = &out.writer;

    try json.Stringify.value(.{
        .type = "error",
        .msg = msg,
        .line = line,
        .col = col,
    }, .{}, writer);

    try writer.writeAll("\n");

    //// const stdout = std.fs.File{ .handle = 1 }; // ! deprecated
    const stdout = std.Io.File.stdout(); //* new vresion
    ////try stdout.wr(out.written());// ! deprecated
    try stdout.writeStreamingAll(globals.io.?, out.written());
}

pub fn sendWarning(allocator: std.mem.Allocator, msg: []const u8, line: u32, col: u32) !void {
    var out = std.Io.Writer.Allocating.init(allocator);
    defer out.deinit();
    const writer = &out.writer;

    try json.Stringify.value(.{
        .type = "warning",
        .msg = msg,
        .line = line,
        .col = col,
    }, .{}, writer);

    try writer.writeAll("\n");

    //// const stdout = std.fs.File{ .handle = 1 }; // ! deprecated
    const stdout = std.Io.File.stdout(); //* new vresion
    ////try stdout.wr(out.written());// ! deprecated
    try stdout.writeStreamingAll(globals.io.?, out.written());
}

pub fn sendLog(allocator: std.mem.Allocator, msg: []const u8) !void {
    var out = std.Io.Writer.Allocating.init(allocator);
    defer out.deinit();
    const writer = &out.writer;

    try json.Stringify.value(.{
        .type = "log",
        .msg = msg,
    }, .{}, writer);

    try writer.writeAll("\n");

    //// const stdout = std.fs.File{ .handle = 1 }; // ! deprecated
    const stdout = std.Io.File.stdout(); //* new vresion
    ////try stdout.wr(out.written());// ! deprecated
    try stdout.writeStreamingAll(globals.io.?, out.written());
}

pub fn sendAST(allocator: std.mem.Allocator, ast_json: []const u8) !void {
    var out = std.Io.Writer.Allocating.init(allocator);
    defer out.deinit();
    const writer = &out.writer;

    try writer.writeAll("{\"type\":\"ast\",\"data\":");
    try writer.writeAll(ast_json);
    try writer.writeAll("}\n");

    //// const stdout = std.fs.File{ .handle = 1 }; // ! deprecated
    const stdout = std.Io.File.stdout(); //* new vresion
    ////try stdout.wr(out.written());// ! deprecated
    try stdout.writeStreamingAll(globals.io.?, out.written());
}

pub fn sendSemError(allocator: std.mem.Allocator, msg: []const u8, context: []const u8, line: u32, col: u32) !void {
    var out = std.Io.Writer.Allocating.init(allocator);
    defer out.deinit();
    const writer = &out.writer;

    try writer.writeAll("{\"type\":\"sem_error\",\"msg\":\"");
    try escapeJsonString(msg, writer);
    try writer.writeAll("\",\"context\":\"");
    try escapeJsonString(context, writer);
    try writer.writeAll("\",\"line\":");
    var buf: [16]u8 = undefined;
    const line_str = try std.fmt.bufPrint(&buf, "{d}", .{line});
    try writer.writeAll(line_str);
    try writer.writeAll(",\"col\":");
    const col_str = try std.fmt.bufPrint(&buf, "{d}", .{col});
    try writer.writeAll(col_str);
    try writer.writeAll("}\n");

    //// const stdout = std.fs.File{ .handle = 1 }; // ! deprecated
    const stdout = std.Io.File.stdout(); //* new vresion
    ////try stdout.wr(out.written());// ! deprecated
    try stdout.writeStreamingAll(globals.io.?, out.written());
}

pub fn sendExpressionResult(allocator: std.mem.Allocator, value: []const u8) !void {
    var out = std.Io.Writer.Allocating.init(allocator);
    defer out.deinit();
    const writer = &out.writer;

    try writer.writeAll("{\"type\":\"expression_result\",\"value\":\"");
    try writer.writeAll(value);
    try writer.writeAll("\"}\n");

    //// const stdout = std.fs.File{ .handle = 1 }; // ! deprecated
    const stdout = std.Io.File.stdout(); //* new vresion
    ////try stdout.wr(out.written());// ! deprecated
    try stdout.writeStreamingAll(globals.io.?, out.written());
}

pub fn sendMathExpression(allocator: std.mem.Allocator, name: []const u8, value: f64) !void {
    var out = std.Io.Writer.Allocating.init(allocator);
    defer out.deinit();
    const writer = &out.writer;

    try writer.writeAll("{\"type\":\"math_expression\",\"name\":\"");
    try writer.writeAll(name);
    try writer.writeAll("\",\"value\":\"");
    var buf: [64]u8 = undefined;
    const int_val: i64 = @intFromFloat(value);
    const formatted = if (value == @as(f64, @floatFromInt(int_val)))
        try std.fmt.bufPrint(&buf, "{d:.0}", .{value})
    else
        try std.fmt.bufPrint(&buf, "{d}", .{value});
    try writer.writeAll(formatted);
    try writer.writeAll("\"}\n");

    //// const stdout = std.fs.File{ .handle = 1 }; // ! deprecated
    const stdout = std.Io.File.stdout(); //* new vresion
    ////try stdout.wr(out.written());// ! deprecated
    try stdout.writeStreamingAll(globals.io.?, out.written());
}

fn escapeJsonString(str: []const u8, writer: anytype) !void {
    for (str) |c| {
        switch (c) {
            '"' => try writer.writeAll("\\\""),
            '\\' => try writer.writeAll("\\\\"),
            '\n' => try writer.writeAll("\\n"),
            '\r' => try writer.writeAll("\\r"),
            '\t' => try writer.writeAll("\\t"),
            else => try writer.writeAll(&.{c}),
        }
    }
}

pub fn sendFunctionCall(allocator: std.mem.Allocator, func_name: []const u8, params: [][]const u8) !void {
    var out = std.Io.Writer.Allocating.init(allocator);
    defer out.deinit();
    const writer = &out.writer;

    try writer.writeAll("{\"type\":\"function_call\",\"name\":\"");
    try writer.writeAll(func_name);
    try writer.writeAll("\",\"params\":[");
    for (params, 0..) |param, i| {
        if (i > 0) try writer.writeAll(",");
        try writer.writeAll("\"");
        try escapeJsonString(param, writer);
        try writer.writeAll("\"");
    }
    try writer.writeAll("]}\n");

    //// const stdout = std.fs.File{ .handle = 1 }; // ! deprecated
    const stdout = std.Io.File.stdout(); //* new vresion
    ////try stdout.wr(out.written());// ! deprecated
    try stdout.writeStreamingAll(globals.io.?, out.written());
}
