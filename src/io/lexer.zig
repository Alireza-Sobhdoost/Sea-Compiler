const std = @import("std");
const Token = @import("../lexer/token.zig").Token;
const TokenType = @import("../lexer/token.zig").TokenType;
const LexerError = @import("../lexer/token.zig").LexerError;

const keywords = [_]struct { word: []const u8, token_type: TokenType }{
    .{ .word = "begin", .token_type = TokenType.Begin },
    .{ .word = "class", .token_type = TokenType.Class },
    .{ .word = "false", .token_type = TokenType.False },
    .{ .word = "return", .token_type = TokenType.Return },
    .{ .word = "bool", .token_type = TokenType.Bool },
    .{ .word = "do", .token_type = TokenType.Do },
    .{ .word = "float", .token_type = TokenType.Float },
    .{ .word = "switch", .token_type = TokenType.Switch },
    .{ .word = "break", .token_type = TokenType.Break },
    .{ .word = "double", .token_type = TokenType.Double },
    .{ .word = "for", .token_type = TokenType.For },
    .{ .word = "true", .token_type = TokenType.True },
    .{ .word = "case", .token_type = TokenType.Case },
    .{ .word = "else", .token_type = TokenType.Else },
    .{ .word = "if", .token_type = TokenType.If },
    .{ .word = "try", .token_type = TokenType.Try },
    .{ .word = "char", .token_type = TokenType.Char },
    .{ .word = "end", .token_type = TokenType.End },
    .{ .word = "int", .token_type = TokenType.Int },
    .{ .word = "while", .token_type = TokenType.While },
    .{ .word = "void", .token_type = TokenType.Void },
    .{ .word = "import", .token_type = TokenType.Import },
    .{ .word = "string", .token_type = TokenType.String },
    .{ .word = "var", .token_type = TokenType.Var },
    .{ .word = "function", .token_type = TokenType.Function },
};

pub const Lexer = struct {
    source: []const u8,
    position: usize,
    line: u32,
    col: u32,
    start_position: usize,
    start_line: u32,
    start_col: u32,
    tokens: std.ArrayList(Token),
    allocator: std.mem.Allocator,

    pub fn init(allocator: std.mem.Allocator, source: []const u8) Lexer {
        return Lexer{
            .source = source,
            .position = 0,
            .line = 1,
            .col = 0,
            .start_position = 0,
            .start_line = 1,
            .start_col = 0,
            .tokens = std.ArrayList(Token).empty,
            .allocator = allocator,
        };
    }

    pub fn deinit(self: *Lexer) void {
        for (self.tokens.items) |token| {
            self.allocator.free(token.lexeme);
        }
        self.tokens.deinit(self.allocator);
    }

    pub fn tokenize(self: *Lexer) !void {
        while (!self.isAtEnd()) {
            self.start_position = self.position;
            self.start_line = self.line;
            self.start_col = self.col;

            const ch = self.advance();

            switch (ch) {
                ' ', '\t' => {},
                '\r' => {
                    if (self.isAtEnd() or self.peek() != '\n') {
                        self.line += 1;
                        self.col = 0;
                    }
                },
                '\n' => {
                    self.line += 1;
                    self.col = 0;
                },
                '/' => {
                    if (self.match('/')) {
                        try self.skipSingleLineComment();
                    } else if (self.match('*')) {
                        try self.skipMultiLineComment();
                    } else {
                        try self.addToken(TokenType.Divide);
                    }
                },
                '+', '-', '*', '%', '(', ')', '{', '}', '[', ']', ';', ':', ',', '.' => |c| {
                    try self.handleSymbol(c);
                },
                '=' => {
                    if (self.match('=')) {
                        try self.addToken(TokenType.Equal);
                    } else {
                        try self.addToken(TokenType.Assignment);
                    }
                },
                '<' => {
                    if (self.match('=')) {
                        try self.addToken(TokenType.LessEqual);
                    } else {
                        try self.addToken(TokenType.LessThan);
                    }
                },
                '>' => {
                    if (self.match('=')) {
                        try self.addToken(TokenType.GreaterEqual);
                    } else {
                        try self.addToken(TokenType.GreaterThan);
                    }
                },
                '!' => {
                    if (self.match('=')) {
                        try self.addToken(TokenType.NotEqual);
                    } else {
                        self.reportError("Unexpected character '!'", self.line, self.col - 1);
                    }
                },
                '&' => {
                    if (self.match('&')) {
                        try self.addToken(TokenType.Unknown);
                    } else {
                        self.reportError("Unexpected character '&'", self.line, self.col - 1);
                    }
                },
                '|' => {
                    if (self.match('|')) {
                        try self.addToken(TokenType.Unknown);
                    } else {
                        self.reportError("Unexpected character '|'", self.line, self.col - 1);
                    }
                },
                '"' => {
                    try self.readString();
                },
                else => {
                    if (isDigit(ch)) {
                        try self.readNumber();
                    } else if (isAlpha(ch)) {
                        try self.readIdentifier();
                    } else {
                        self.reportError("Unexpected character", self.line, self.col - 1);
                    }
                },
            }
        }

        try self.addToken(TokenType.Eof);
    }

    fn handleSymbol(self: *Lexer, ch: u8) !void {
        switch (ch) {
            '+' => {
                if (self.match('+')) {
                    try self.addToken(TokenType.Increment);
                } else {
                    try self.addToken(TokenType.Plus);
                }
            },
            '-' => {
                if (self.match('-')) {
                    try self.addToken(TokenType.Decrement);
                } else {
                    try self.addToken(TokenType.Minus);
                }
            },
            '*' => try self.addToken(TokenType.Multiply),
            '%' => try self.addToken(TokenType.Modulo),
            '(' => try self.addToken(TokenType.OpenParen),
            ')' => try self.addToken(TokenType.CloseParen),
            '{' => try self.addToken(TokenType.OpenBrace),
            '}' => try self.addToken(TokenType.CloseBrace),
            '[' => try self.addToken(TokenType.OpenBracket),
            ']' => try self.addToken(TokenType.CloseBracket),
            ';' => try self.addToken(TokenType.Semicolon),
            ':' => try self.addToken(TokenType.Colon),
            ',' => try self.addToken(TokenType.Comma),
            '.' => try self.addToken(TokenType.Dot),
            else => {},
        }
    }

    fn skipSingleLineComment(self: *Lexer) !void {
        while (!self.isAtEnd() and self.peek() != '\n') {
            _ = self.advance();
        }
        try self.addToken(TokenType.Comment);
    }

    fn skipMultiLineComment(self: *Lexer) !void {
        while (!self.isAtEnd()) {
            if (self.peek() == '\n') {
                self.line += 1;
                self.col = 0;
            }
            if (self.peek() == '*' and self.position + 1 < self.source.len and self.source[self.position + 1] == '/') {
                _ = self.advance();
                _ = self.advance();
                break;
            }
            _ = self.advance();
        }
        try self.addToken(TokenType.Comment);
    }

    fn readString(self: *Lexer) !void {
        while (!self.isAtEnd() and self.peek() != '"') {
            if (self.peek() == '\n') {
                self.line += 1;
                self.col = 0;
            }
            if (self.peek() == '\\') {
                _ = self.advance();
                if (!self.isAtEnd()) {
                    _ = self.advance();
                }
            } else {
                _ = self.advance();
            }
        }

        if (self.isAtEnd()) {
            self.reportError("Unterminated string", self.line, self.col);
        }

        _ = self.advance();
        try self.addToken(TokenType.StringLit);
    }

    fn readNumber(self: *Lexer) !void {
        while (!self.isAtEnd() and isDigit(self.peek())) {
            _ = self.advance();
        }

        if (self.peek() == '.' and self.position + 1 < self.source.len and isDigit(self.source[self.position + 1])) {
            _ = self.advance();
            while (!self.isAtEnd() and isDigit(self.peek())) {
                _ = self.advance();
            }

            if (!self.isAtEnd() and self.peek() == 'f') {
                _ = self.advance();
                try self.addToken(TokenType.FloatLit);
            } else {
                try self.addToken(TokenType.DoubleLit);
            }
        } else {
            try self.addToken(TokenType.Integer);
        }
    }

    fn readIdentifier(self: *Lexer) !void {
        while (!self.isAtEnd() and isAlphaNumeric(self.peek())) {
            _ = self.advance();
        }

        const text = self.source[self.start_position..self.position];
        const token_type = identifierType(text);
        try self.addToken(token_type);
    }

    fn identifierType(text: []const u8) TokenType {
        for (keywords) |kw| {
            if (std.mem.eql(u8, text, kw.word)) {
                return kw.token_type;
            }
        }
        return TokenType.Identifier;
    }

    fn addToken(self: *Lexer, token_type: TokenType) !void {
        const lexeme = try self.allocator.dupe(u8, self.source[self.start_position..self.position]);
        const token = Token{
            .type = token_type,
            .lexeme = lexeme,
            .line = self.start_line,
            .col = self.start_col + 1,
        };
        try self.tokens.append(self.allocator, token);
    }

    fn reportError(self: *Lexer, message: []const u8, line: u32, col: u32) void {
        _ = self;
        std.debug.print("Error: {s} - Line {d}, Column {d}\n", .{ message, line, col });
        std.process.exit(1);
    }

    fn advance(self: *Lexer) u8 {
        self.position += 1;
        self.col += 1;
        return self.source[self.position - 1];
    }

    fn match(self: *Lexer, expected: u8) bool {
        if (self.isAtEnd()) return false;
        if (self.peek() != expected) return false;
        _ = self.advance();
        return true;
    }

    fn peek(self: *Lexer) u8 {
        if (self.isAtEnd()) return 0;
        return self.source[self.position];
    }

    fn isAtEnd(self: *Lexer) bool {
        return self.position >= self.source.len;
    }
};

fn isDigit(ch: u8) bool {
    return ch >= '0' and ch <= '9';
}

fn isAlpha(ch: u8) bool {
    return (ch >= 'a' and ch <= 'z') or (ch >= 'A' and ch <= 'Z') or ch == '_';
}

fn isAlphaNumeric(ch: u8) bool {
    return isAlpha(ch) or isDigit(ch);
}
