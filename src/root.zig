const std = @import("std");

pub const Globals = @import("globals.zig");

pub const Input = @import("./io/input.zig");
pub const JsonOutput = @import("./io/json_output.zig");
pub const Lexer = @import("./io/lexer.zig").Lexer;
pub const Parser = @import("./io/parser.zig").Parser;
pub const AST = @import("./parser/ast.zig");
pub const SemanticAnalyzer = @import("./io/semantic_analyzer.zig").SemanticAnalyzer;

pub const Token = @import("./lexer/token.zig").Token;
pub const TokenType = @import("./lexer/token.zig").TokenType;
pub const DataType = @import("./parser/ast.zig").DataType;

pub const readSourceFile = Input.readSourceFile;
pub const sendTokens = JsonOutput.sendTokens;
pub const sendError = JsonOutput.sendError;
pub const sendWarning = JsonOutput.sendWarning;
pub const sendLog = JsonOutput.sendLog;
pub const sendAST = JsonOutput.sendAST;
