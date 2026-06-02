const std = @import("std");

pub const TokenType = enum {
    Class, Int, Float, Double, Function, Void, Bool, Char, String,
    Begin, End, Var, If, Else, While, For, Do, Switch, Case,
    Return, Import, Try, Break, True, False,
    Integer, FloatLit, DoubleLit, StringLit, BoolLit,
    Identifier,
    Plus, Minus, Multiply, Divide, Modulo,
    Increment, Decrement,
    Equal, NotEqual, LessThan, GreaterThan,
    LessEqual, GreaterEqual,
    Assignment,
    OpenParen, CloseParen, OpenBrace, CloseBrace,
    OpenBracket, CloseBracket,
    Semicolon, Colon, Comma, Dot,
    Comment, Eof,
    Unknown,
};

pub const Token = struct {
    type: TokenType,
    lexeme: []const u8,
    line: u32,
    col: u32,

    pub fn typeToString(self: Token) []const u8 {
        return switch (self.type) {
            .Class, .Int, .Float, .Double, .Function, .Void, .Bool, .Char, .String,
            .Begin, .End, .Var, .If, .Else, .While, .For, .Do, .Switch, .Case,
            .Return, .Import, .Try, .Break, .True, .False => "Keyword",
            .Integer => "Integer Literal",
            .FloatLit => "Float Literal",
            .DoubleLit => "Double Literal",
            .StringLit => "String Literal",
            .BoolLit => "Boolean Literal",
            .Identifier => "Identifier",
            .Plus, .Minus, .Multiply, .Divide, .Modulo,
            .LessThan, .GreaterThan, .LessEqual, .GreaterEqual => "Operator",
            .Increment => "Increment Operator",
            .Decrement => "Decrement Operator",
            .Equal => "Equal Operator",
            .NotEqual => "NotEqual Operator",
            .Assignment => "Assignment Operator",
            .OpenParen => "Left Parenthesis",
            .CloseParen => "Right Parenthesis",
            .OpenBrace, .CloseBrace => "Brace",
            .OpenBracket, .CloseBracket => "Bracket",
            .Semicolon => "Semicolon",
            .Colon => "Colon",
            .Comma => "Comma",
            .Dot => "Dot",
            .Comment => "Comment",
            .Eof => "EOF",
            .Unknown => "Unknown",
        };
    }
};

pub const LexerError = struct {
    message: []const u8,
    line: u32,
    col: u32,
};
