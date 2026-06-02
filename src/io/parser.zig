const std = @import("std");
const Token = @import("../lexer/token.zig").Token;
const TokenType = @import("../lexer/token.zig").TokenType;
const AST = @import("../parser/ast.zig");
const ASTNode = AST.ASTNode;
const DataType = AST.DataType;

pub const ParserError = error{
    ParseError,
    UnexpectedToken,
    MissingMainFunction,
};

pub const Parser = struct {
    tokens: []const Token,
    current: usize,
    allocator: std.mem.Allocator,

    pub fn init(allocator: std.mem.Allocator, tokens: []const Token) Parser {
        return .{
            .tokens = tokens,
            .current = 0,
            .allocator = allocator,
        };
    }

    pub fn parse(self: *Parser) anyerror!ASTNode {
        const program = AST.Program.init(self.allocator);
        errdefer {
            program.deinit(self.allocator);
            self.allocator.destroy(program);
        }

        while (!self.isAtEnd()) {
            if (self.check(TokenType.Import)) {
                try self.parseImport(program);
            } else if (self.check(TokenType.Class)) {
                try self.parseClassDef(program);
            } else if (self.check(TokenType.Function)) {
                try self.parseFunctionDef(program);
            } else if (self.check(TokenType.Int) or self.check(TokenType.Float) or
                self.check(TokenType.Double) or self.check(TokenType.Bool) or
                self.check(TokenType.Char) or self.check(TokenType.String) or
                self.check(TokenType.Void))
            {
                if (self.peekAhead(1)) |next| {
                    if (next.type == TokenType.Identifier) {
                        if (self.peekAhead(2)) |after_next| {
                             if (after_next.type == TokenType.OpenParen or after_next.type == TokenType.Begin) {
                                if (next.lexeme.len == 4 and std.mem.eql(u8, next.lexeme, "main") and after_next.type == TokenType.OpenParen) {
                                     try self.parseMainFunc(program);
                                 } else {
                                     try self.parseFunctionDef(program);
                                 }
                            } else {
                                try self.parseGlobalVarDecl(program);
                            }
                        } else {
                            try self.parseFunctionDef(program);
                        }
                    } else {
                        try self.parseFunctionDef(program);
                    }
                } else {
                    try self.parseFunctionDef(program);
                }
            } else {
                return self.reportError("Unexpected token at program level");
            }
        }

        if (program.main == null) {
            return self.reportError("Missing main function");
        }

        return ASTNode{ .Program = program };
    }

    fn parseImport(self: *Parser, program: *AST.Program) anyerror!void {
        _ = try self.consume(TokenType.Import, "Expected 'import'");
        _ = try self.consume(TokenType.StringLit, "Expected string literal after import");
        const module_name = self.previous().lexeme;

        const import_stmt = AST.ImportStmt.init(self.allocator, module_name);
        try program.imports.append(self.allocator, ASTNode{ .ImportStmt = import_stmt });

        _ = try self.consume(TokenType.Semicolon, "Expected ';' after import");
    }

    fn parseClassDef(self: *Parser, program: *AST.Program) anyerror!void {
        _ = try self.consume(TokenType.Class, "Expected 'class'");
        const name = (try self.consume(TokenType.Identifier, "Expected class name")).lexeme;
        const class_name = name;

        const class_def = AST.ClassDef.init(self.allocator, class_name);
        errdefer {
            class_def.deinit(self.allocator);
            self.allocator.destroy(class_def);
        }

        if (self.check(TokenType.Colon)) {
            _ = try self.advance();
            const parent = (try self.consume(TokenType.Identifier, "Expected parent class name")).lexeme;
            class_def.parent_class = parent;
        }

        _ = try self.consume(TokenType.Begin, "Expected 'begin' after class declaration");

        while (!self.check(TokenType.End) and !self.isAtEnd()) {
            if (self.check(TokenType.Int) or self.check(TokenType.Float) or
                self.check(TokenType.Double) or self.check(TokenType.Bool) or
                self.check(TokenType.Char) or self.check(TokenType.String))
            {
                if (self.peekAhead(1)) |next| {
                    if (next.type == TokenType.OpenParen) {
                        try self.parseMethod(class_def);
                    } else {
                        try self.parseField(class_def, null);
                    }
                } else {
                    break;
                }
            } else if (self.check(TokenType.Identifier)) {
                if (self.peekAhead(1)) |next| {
                    if (next.type == TokenType.OpenParen) {
                        try self.parseMethod(class_def);
                    } else {
                        const type_name = self.peek().lexeme;
                        _ = try self.advance();
                        try self.parseField(class_def, type_name);
                    }
                } else {
                    break;
                }
            } else if (self.check(TokenType.Void)) {
                try self.parseMethod(class_def);
            } else {
                return self.reportError("Expected field or method in class");
            }
        }

        _ = try self.consume(TokenType.End, "Expected 'end' for class");

        try program.classes.append(self.allocator, ASTNode{ .ClassDef = class_def });
    }

    fn parseField(self: *Parser, class_def: *AST.ClassDef, type_name: ?[]const u8) anyerror!void {
        const var_type = if (type_name) |_| DataType.Unknown else try self.parseType();
        const name = (try self.consume(TokenType.Identifier, "Expected field name")).lexeme;
        const field_name = name;

        var init_expr: ?ASTNode = null;
        if (self.check(TokenType.Assignment)) {
            _ = try self.advance();
            init_expr = try self.parseExpression();
        }

        _ = try self.consume(TokenType.Semicolon, "Expected ';' after field declaration");

        const var_decl = AST.VarDecl.init(self.allocator, field_name, var_type, type_name, init_expr);
        try class_def.fields.append(self.allocator, ASTNode{ .VarDecl = var_decl });
    }

    fn parseMethod(self: *Parser, class_def: *AST.ClassDef) anyerror!void {
        const return_type = try self.parseType();
        const name = (try self.consume(TokenType.Identifier, "Expected method name")).lexeme;
        const method_name = name;

        _ = try self.consume(TokenType.OpenParen, "Expected '(' after method name");

        var params = std.ArrayList(AST.Param).empty;

        if (!self.check(TokenType.CloseParen)) {
            while (true) {
                const param_type = try self.parseType();
                const param_name = (try self.consume(TokenType.Identifier, "Expected parameter name")).lexeme;
                const param_name_dupe = param_name;

                try params.append(self.allocator, .{
                    .name = param_name_dupe,
                    .param_type = param_type,
                });

                if (!self.check(TokenType.Comma)) break;
                _ = try self.advance();
            }
        }

        _ = try self.consume(TokenType.CloseParen, "Expected ')' after parameters");

        var body = std.ArrayList(ASTNode).empty;

        if (self.check(TokenType.Begin)) {
            _ = try self.advance();
            while (!self.check(TokenType.End) and !self.isAtEnd()) {
                try self.parseStatement(&body);
            }
            _ = try self.consume(TokenType.End, "Expected 'end' for method");
        } else {
            try self.parseStatement(&body);
        }

        const func_def = AST.FunctionDef.init(self.allocator, method_name, return_type);
        func_def.params = params;
        func_def.body = body;

        try class_def.methods.append(self.allocator, ASTNode{ .FunctionDef = func_def });
    }

    fn parseFunctionDef(self: *Parser, program: *AST.Program) anyerror!void {
        if (self.check(TokenType.Function)) {
            _ = try self.advance();
        }

        const return_type = try self.parseType();
        const name = (try self.consume(TokenType.Identifier, "Expected function name")).lexeme;
        const func_name = name;

        _ = try self.consume(TokenType.OpenParen, "Expected '(' after function name");

        var params = std.ArrayList(AST.Param).empty;

        if (!self.check(TokenType.CloseParen)) {
            while (true) {
                const param_type = try self.parseType();
                const param_name = (try self.consume(TokenType.Identifier, "Expected parameter name")).lexeme;
                const param_name_dupe = param_name;

                try params.append(self.allocator, .{
                    .name = param_name_dupe,
                    .param_type = param_type,
                });

                if (!self.check(TokenType.Comma)) break;
                _ = try self.advance();
            }
        }

        _ = try self.consume(TokenType.CloseParen, "Expected ')' after parameters");

        var body = std.ArrayList(ASTNode).empty;

        if (self.check(TokenType.Begin)) {
            _ = try self.advance();
            while (!self.check(TokenType.End) and !self.isAtEnd()) {
                try self.parseStatement(&body);
            }
            _ = try self.consume(TokenType.End, "Expected 'end' for function");
        } else {
            try self.parseStatement(&body);
        }

        const func_def = AST.FunctionDef.init(self.allocator, func_name, return_type);
        func_def.params = params;
        func_def.body = body;

        try program.functions.append(self.allocator, ASTNode{ .FunctionDef = func_def });
    }

    fn parseMainFunc(self: *Parser, program: *AST.Program) anyerror!void {
        _ = try self.parseType();
        const name = (try self.consume(TokenType.Identifier, "Expected 'main'")).lexeme;
        if (!std.mem.eql(u8, name, "main")) {
            return self.reportError("Expected 'main' function");
        }

        _ = try self.consume(TokenType.OpenParen, "Expected '(' after main");

        const main_func = AST.MainFunc.init(self.allocator);
        errdefer {
            main_func.deinit(self.allocator);
            self.allocator.destroy(main_func);
        }

        while (!self.check(TokenType.CloseParen) and !self.isAtEnd()) {
            const param_type = try self.parseType();
            const param_token = try self.advance();
            const param_name = param_token.lexeme;
            try main_func.params.append(self.allocator, AST.Param{ .name = param_name, .param_type = param_type });

            if (!self.check(TokenType.Comma)) break;
            _ = try self.advance();
        }

        _ = try self.consume(TokenType.CloseParen, "Expected ')' after main arguments");
        _ = try self.consume(TokenType.Begin, "Expected 'begin' after main");

        while (!self.check(TokenType.End) and !self.isAtEnd()) {
            try self.parseStatement(&main_func.body);
        }

        _ = try self.consume(TokenType.End, "Expected 'end' for main");

        program.main = ASTNode{ .MainFunc = main_func };
    }

    fn parseGlobalVarDecl(self: *Parser, program: *AST.Program) anyerror!void {
        const var_type = try self.parseType();
        const name = (try self.consume(TokenType.Identifier, "Expected variable name")).lexeme;
        const var_name = name;

        var init_expr: ?ASTNode = null;
        if (self.check(TokenType.Assignment)) {
            _ = try self.advance();
            init_expr = try self.parseExpression();
        }

        _ = try self.consume(TokenType.Semicolon, "Expected ';' after variable declaration");

        const var_decl = AST.VarDecl.init(self.allocator, var_name, var_type, null, init_expr);
        try program.functions.append(self.allocator, ASTNode{ .VarDecl = var_decl });
    }

    fn parseStatement(self: *Parser, body: *std.ArrayList(ASTNode)) anyerror!void {
        if (self.check(TokenType.Var)) {
            try self.parseVarDecl(body);
        } else if (self.check(TokenType.Int) or self.check(TokenType.Float) or
            self.check(TokenType.Double) or self.check(TokenType.Bool) or
            self.check(TokenType.Char) or self.check(TokenType.String))
        {
            if (self.peekAhead(1)) |next| {
                if (next.type == TokenType.Identifier) {
                    try self.parseVarDecl(body);
                } else {
                    try self.parseExpressionStatement(body);
                }
            } else {
                try self.parseExpressionStatement(body);
            }
        } else if (self.check(TokenType.Identifier)) {
            if (self.peekAhead(1)) |next| {
                if (next.type == TokenType.Identifier) {
                    try self.parseUserTypeVarDecl(body);
                } else {
                    try self.parseExpressionStatement(body);
                }
            } else {
                try self.parseExpressionStatement(body);
            }
        } else if (self.check(TokenType.If)) {
            try self.parseIfStmt(body);
        } else if (self.check(TokenType.While)) {
            try self.parseWhileStmt(body);
        } else if (self.check(TokenType.For)) {
            try self.parseForStmt(body);
        } else if (self.check(TokenType.Do)) {
            try self.parseDoWhileStmt(body);
        } else if (self.check(TokenType.Switch)) {
            try self.parseSwitchStmt(body);
        } else if (self.check(TokenType.Return)) {
            try self.parseReturnStmt(body);
        } else if (self.check(TokenType.Break)) {
            _ = try self.advance();
            _ = try self.consume(TokenType.Semicolon, "Expected ';' after break");
            try body.append(self.allocator, ASTNode{ .BreakStmt = AST.BreakStmt.init() });
        } else if (self.check(TokenType.Try)) {
            try self.parseTryStmt(body);
        } else if (self.check(TokenType.Begin)) {
            try self.parseBlock(body);
        } else {
            try self.parseExpressionStatement(body);
        }
    }

    fn parseVarDecl(self: *Parser, body: *std.ArrayList(ASTNode)) anyerror!void {
        if (self.check(TokenType.Var)) {
            _ = try self.advance();
        }

        const var_type = try self.parseType();
        const name = (try self.consume(TokenType.Identifier, "Expected variable name")).lexeme;
        const var_name = name;

        var init_expr: ?ASTNode = null;
        if (self.check(TokenType.Assignment)) {
            _ = try self.advance();
            init_expr = try self.parseExpression();
        }

        _ = try self.consume(TokenType.Semicolon, "Expected ';' after variable declaration");

        const var_decl = AST.VarDecl.init(self.allocator, var_name, var_type, null, init_expr);
        try body.append(self.allocator, ASTNode{ .VarDecl = var_decl });
    }

    fn parseVarDeclExpr(self: *Parser) anyerror!ASTNode {
        if (self.check(TokenType.Var)) {
            _ = try self.advance();
        }

        const var_type = try self.parseType();
        const name = (try self.consume(TokenType.Identifier, "Expected variable name")).lexeme;
        const var_name = name;

        var init_expr: ?ASTNode = null;
        if (self.check(TokenType.Assignment)) {
            _ = try self.advance();
            init_expr = try self.parseExpression();
        }

        const var_decl = AST.VarDecl.init(self.allocator, var_name, var_type, null, init_expr);
        return ASTNode{ .VarDecl = var_decl };
    }

    fn parseUserTypeVarDecl(self: *Parser, body: *std.ArrayList(ASTNode)) anyerror!void {
        const type_name = (try self.advance()).lexeme;
        const name = (try self.consume(TokenType.Identifier, "Expected variable name")).lexeme;
        const var_name = name;

        var init_expr: ?ASTNode = null;
        if (self.check(TokenType.Assignment)) {
            _ = try self.advance();
            init_expr = try self.parseExpression();
        }

        _ = try self.consume(TokenType.Semicolon, "Expected ';' after variable declaration");

        const var_decl = AST.VarDecl.init(self.allocator, var_name, DataType.Unknown, type_name, init_expr);
        try body.append(self.allocator, ASTNode{ .VarDecl = var_decl });
    }

    fn parseIfStmt(self: *Parser, body: *std.ArrayList(ASTNode)) anyerror!void {
        _ = try self.consume(TokenType.If, "Expected 'if'");
        _ = try self.consume(TokenType.OpenParen, "Expected '(' after 'if'");
        const condition = try self.parseExpression();
        _ = try self.consume(TokenType.CloseParen, "Expected ')' after condition");

        var if_body = std.ArrayList(ASTNode).empty;

        if (self.check(TokenType.Begin)) {
            _ = try self.advance();
            while (!self.check(TokenType.End) and !self.isAtEnd()) {
                try self.parseStatement(&if_body);
            }
            _ = try self.consume(TokenType.End, "Expected 'end' for if block");
        } else {
            try self.parseStatement(&if_body);
        }

        if (self.check(TokenType.Else)) {
            _ = try self.advance();

            var else_body = std.ArrayList(ASTNode).empty;

            if (self.check(TokenType.Begin)) {
                _ = try self.advance();
                while (!self.check(TokenType.End) and !self.isAtEnd()) {
                    try self.parseStatement(&else_body);
                }
                _ = try self.consume(TokenType.End, "Expected 'end' for else block");
            } else {
                try self.parseStatement(&else_body);
            }

            const if_else = AST.IfElseStmt.init(self.allocator, condition);
            if_else.if_body = if_body;
            if_else.else_body = else_body;

            try body.append(self.allocator, ASTNode{ .IfElseStmt = if_else });
        } else {
            const if_stmt = AST.IfStmt.init(self.allocator, condition);
            if_stmt.body = if_body;

            try body.append(self.allocator, ASTNode{ .IfStmt = if_stmt });
        }
    }

    fn parseWhileStmt(self: *Parser, body: *std.ArrayList(ASTNode)) anyerror!void {
        _ = try self.consume(TokenType.While, "Expected 'while'");
        _ = try self.consume(TokenType.OpenParen, "Expected '(' after 'while'");
        const condition = try self.parseExpression();
        _ = try self.consume(TokenType.CloseParen, "Expected ')' after condition");

        var while_body = std.ArrayList(ASTNode).empty;

        if (self.check(TokenType.Begin)) {
            _ = try self.advance();
            while (!self.check(TokenType.End) and !self.isAtEnd()) {
                try self.parseStatement(&while_body);
            }
            _ = try self.consume(TokenType.End, "Expected 'end' for while block");
        } else {
            try self.parseStatement(&while_body);
        }

        const while_stmt = AST.WhileStmt.init(self.allocator, condition);
        while_stmt.body = while_body;

        try body.append(self.allocator, ASTNode{ .WhileStmt = while_stmt });
    }

    fn parseForStmt(self: *Parser, body: *std.ArrayList(ASTNode)) anyerror!void {
        _ = try self.consume(TokenType.For, "Expected 'for'");
        _ = try self.consume(TokenType.OpenParen, "Expected '(' after 'for'");

        const for_stmt = AST.ForStmt.init(self.allocator);

        if (!self.check(TokenType.Semicolon)) {
            if (self.check(TokenType.Int) or self.check(TokenType.Float) or
                self.check(TokenType.Double) or self.check(TokenType.Bool) or
                self.check(TokenType.Char) or self.check(TokenType.String) or
                self.check(TokenType.Var))
            {
                const init_var = try self.parseVarDeclExpr();
                for_stmt.init_expr = init_var;
            } else {
                for_stmt.init_expr = try self.parseExpression();
            }
        }
        _ = try self.consume(TokenType.Semicolon, "Expected ';' in for loop");

        if (!self.check(TokenType.Semicolon)) {
            for_stmt.condition = try self.parseExpression();
        }
        _ = try self.consume(TokenType.Semicolon, "Expected ';' in for loop");

        if (!self.check(TokenType.CloseParen)) {
            for_stmt.update = try self.parseExpression();
        }
        _ = try self.consume(TokenType.CloseParen, "Expected ')' after for loop header");

        if (self.check(TokenType.Begin)) {
            _ = try self.advance();
            while (!self.check(TokenType.End) and !self.isAtEnd()) {
                try self.parseStatement(&for_stmt.body);
            }
            _ = try self.consume(TokenType.End, "Expected 'end' for for block");
        } else {
            try self.parseStatement(&for_stmt.body);
        }

        try body.append(self.allocator, ASTNode{ .ForStmt = for_stmt });
    }

    fn parseDoWhileStmt(self: *Parser, body: *std.ArrayList(ASTNode)) anyerror!void {
        _ = try self.consume(TokenType.Do, "Expected 'do'");

        var do_body = std.ArrayList(ASTNode).empty;

        if (self.check(TokenType.Begin)) {
            _ = try self.advance();
            while (!self.check(TokenType.End) and !self.isAtEnd()) {
                try self.parseStatement(&do_body);
            }
            _ = try self.consume(TokenType.End, "Expected 'end' for do block");
        } else {
            try self.parseStatement(&do_body);
        }

        _ = try self.consume(TokenType.While, "Expected 'while' after do block");
        _ = try self.consume(TokenType.OpenParen, "Expected '(' after 'while'");
        const condition = try self.parseExpression();
        _ = try self.consume(TokenType.CloseParen, "Expected ')' after condition");
        _ = try self.consume(TokenType.Semicolon, "Expected ';' after do-while");

        const do_while = AST.DoWhileStmt.init(self.allocator, condition);
        do_while.body = do_body;

        try body.append(self.allocator, ASTNode{ .DoWhileStmt = do_while });
    }

    fn parseSwitchStmt(self: *Parser, body: *std.ArrayList(ASTNode)) anyerror!void {
        _ = try self.consume(TokenType.Switch, "Expected 'switch'");
        _ = try self.consume(TokenType.OpenParen, "Expected '(' after 'switch'");
        const expression = try self.parseExpression();
        _ = try self.consume(TokenType.CloseParen, "Expected ')' after switch expression");
        _ = try self.consume(TokenType.Begin, "Expected 'begin' for switch block");

        const switch_stmt = AST.SwitchStmt.init(self.allocator, expression);

        while (!self.check(TokenType.End) and !self.isAtEnd()) {
            if (self.check(TokenType.Case)) {
                _ = try self.advance();
                const value = try self.parseExpression();
                _ = try self.consume(TokenType.Colon, "Expected ':' after case value");

                var case_body = std.ArrayList(ASTNode).empty;

                while (!self.check(TokenType.Case) and !self.check(TokenType.End) and !self.isAtEnd()) {
                    try self.parseStatement(&case_body);
                }

                const case_clause = AST.CaseClause.init(self.allocator, value);
                case_clause.body = case_body;

                try switch_stmt.cases.append(self.allocator, ASTNode{ .CaseClause = case_clause });
            } else {
                return self.reportError("Expected 'case' or 'end' in switch block");
            }
        }

        _ = try self.consume(TokenType.End, "Expected 'end' for switch block");

        try body.append(self.allocator, ASTNode{ .SwitchStmt = switch_stmt });
    }

    fn parseReturnStmt(self: *Parser, body: *std.ArrayList(ASTNode)) anyerror!void {
        _ = try self.advance();

        var expr: ?ASTNode = null;
        if (!self.check(TokenType.Semicolon)) {
            expr = try self.parseExpression();
        }

        _ = try self.consume(TokenType.Semicolon, "Expected ';' after return");

        const return_stmt = AST.ReturnStmt.init(self.allocator, expr);
        try body.append(self.allocator, ASTNode{ .ReturnStmt = return_stmt });
    }

    fn parseTryStmt(self: *Parser, body: *std.ArrayList(ASTNode)) anyerror!void {
        _ = try self.advance();
        _ = try self.consume(TokenType.Begin, "Expected 'begin' after try");

        const try_stmt = AST.TryStmt.init(self.allocator);

        while (!self.check(TokenType.End) and !self.isAtEnd()) {
            if (self.check(TokenType.Break)) {
                break;
            }
            try self.parseStatement(&try_stmt.try_body);
        }

        _ = try self.consume(TokenType.End, "Expected 'end' for try block");

        try body.append(self.allocator, ASTNode{ .TryStmt = try_stmt });
    }

    fn parseBlock(self: *Parser, body: *std.ArrayList(ASTNode)) anyerror!void {
        _ = try self.advance();

        const block = AST.Block.init(self.allocator);

        while (!self.check(TokenType.End) and !self.isAtEnd()) {
            try self.parseStatement(&block.statements);
        }

        _ = try self.consume(TokenType.End, "Expected 'end' for block");

        try body.append(self.allocator, ASTNode{ .Block = block });
    }

    fn parseExpressionStatement(self: *Parser, body: *std.ArrayList(ASTNode)) anyerror!void {
        const expr = try self.parseExpression();
        _ = try self.consume(TokenType.Semicolon, "Expected ';' after expression");
        try body.append(self.allocator, expr);
    }

    fn parseExpression(self: *Parser) anyerror!ASTNode {
        return try self.parseAssignment();
    }

    fn parseAssignment(self: *Parser) anyerror!ASTNode {
        const expr = try self.parseTernary();

        if (self.check(TokenType.Assignment)) {
            _ = try self.advance();
            const value = try self.parseAssignment();

            return ASTNode{ .Assignment = AST.Assignment.init(self.allocator, expr, value) };
        } else if (self.check(TokenType.Plus)) {
            if (self.peekAhead(1)) |next| {
                if (next.type == TokenType.Assignment) {
                    _ = try self.advance();
                    _ = try self.advance();
                    const value = try self.parseAssignment();
                    return ASTNode{
                        .CompoundAssignment = AST.CompoundAssignment.init(self.allocator, expr, "+=", value),
                    };
                }
            }
        } else if (self.check(TokenType.Minus)) {
            if (self.peekAhead(1)) |next| {
                if (next.type == TokenType.Assignment) {
                    _ = try self.advance();
                    _ = try self.advance();
                    const value = try self.parseAssignment();
                    return ASTNode{
                        .CompoundAssignment = AST.CompoundAssignment.init(self.allocator, expr, "-=", value),
                    };
                }
            }
        }

        return expr;
    }

    fn parseTernary(self: *Parser) anyerror!ASTNode {
        var expr = try self.parseLogicalOr();

        if (self.check(TokenType.Unknown)) {
            const op = self.previous().lexeme;
            if (op.len == 2 and std.mem.eql(u8, op, "&&")) {
                const right = try self.parseLogicalOr();
                expr = ASTNode{ .BinaryExpr = AST.BinaryExpr.init(self.allocator, "&&", expr, right) };
            }
        }

        return expr;
    }

    fn parseLogicalOr(self: *Parser) anyerror!ASTNode {
        var expr = try self.parseLogicalAnd();

        while (self.check(TokenType.Unknown)) {
            _ = try self.advance();
            const op = self.previous().lexeme;
            if (op.len == 2 and std.mem.eql(u8, op, "||")) {
                const right = try self.parseLogicalAnd();
                expr = ASTNode{ .BinaryExpr = AST.BinaryExpr.init(self.allocator, "||", expr, right) };
            } else {
                _ = self.previous();
                break;
            }
        }

        return expr;
    }

    fn parseLogicalAnd(self: *Parser) anyerror!ASTNode {
        return try self.parseEquality();
    }

    fn parseEquality(self: *Parser) anyerror!ASTNode {
        var expr = try self.parseRelational();

        while (self.check(TokenType.Equal) or self.check(TokenType.NotEqual)) {
            _ = try self.advance();
            const op = self.previous().lexeme;
            const right = try self.parseRelational();
            expr = ASTNode{ .BinaryExpr = AST.BinaryExpr.init(self.allocator, op, expr, right) };
        }

        return expr;
    }

    fn parseRelational(self: *Parser) anyerror!ASTNode {
        var expr = try self.parseAdditive();

        while (self.check(TokenType.LessThan) or self.check(TokenType.GreaterThan) or
            self.check(TokenType.LessEqual) or self.check(TokenType.GreaterEqual))
        {
            _ = try self.advance();
            const op = self.previous().lexeme;
            const right = try self.parseAdditive();
            expr = ASTNode{ .BinaryExpr = AST.BinaryExpr.init(self.allocator, op, expr, right) };
        }

        return expr;
    }

    fn parseAdditive(self: *Parser) anyerror!ASTNode {
        var expr = try self.parseMultiplicative();

        while (self.check(TokenType.Plus) or self.check(TokenType.Minus)) {
            _ = try self.advance();
            const op = self.previous().lexeme;
            const right = try self.parseMultiplicative();
            expr = ASTNode{ .BinaryExpr = AST.BinaryExpr.init(self.allocator, op, expr, right) };
        }

        return expr;
    }

    fn parseMultiplicative(self: *Parser) anyerror!ASTNode {
        var expr = try self.parseUnary();

        while (self.check(TokenType.Multiply) or self.check(TokenType.Divide) or
            self.check(TokenType.Modulo))
        {
            _ = try self.advance();
            const op = self.previous().lexeme;
            const right = try self.parseUnary();
            expr = ASTNode{ .BinaryExpr = AST.BinaryExpr.init(self.allocator, op, expr, right) };
        }

        return expr;
    }

    fn parseUnary(self: *Parser) anyerror!ASTNode {
        if (self.check(TokenType.Minus) or self.check(TokenType.Increment) or
            self.check(TokenType.Decrement))
        {
            _ = try self.advance();
            const op = self.previous().lexeme;
            const operand = try self.parseUnary();
            return ASTNode{ .UnaryExpr = AST.UnaryExpr.init(self.allocator, op, operand) };
        }

        return try self.parsePostfix();
    }

    fn parsePostfix(self: *Parser) anyerror!ASTNode {
        var expr = try self.parsePrimary();

        while (true) {
            if (self.check(TokenType.OpenParen)) {
                _ = try self.advance();
                var call_expr: *AST.CallExpr = undefined;
                switch (expr) {
                    .Identifier => |id| {
                        call_expr = AST.CallExpr.init(self.allocator, id.name);
                        self.allocator.destroy(id);
                    },
                    .MemberAccess => |ma| {
                        call_expr = AST.CallExpr.init(self.allocator, ma.member);
                        ma.object.deinit(self.allocator);
                        self.allocator.destroy(ma);
                    },
                    else => {
                        return self.reportError("Expected function name before '('");
                    },
                }

                if (!self.check(TokenType.CloseParen)) {
                    while (true) {
                        const arg = try self.parseExpression();
                        try call_expr.args.append(self.allocator, arg);
                        if (!self.check(TokenType.Comma)) break;
                        _ = try self.advance();
                    }
                }

                _ = try self.consume(TokenType.CloseParen, "Expected ')' after arguments");
                expr = ASTNode{ .CallExpr = call_expr };
            } else if (self.check(TokenType.OpenBracket)) {
                _ = try self.advance();
                const index = try self.parseExpression();
                _ = try self.consume(TokenType.CloseBracket, "Expected ']' after index");
                expr = ASTNode{ .IndexExpr = AST.IndexExpr.init(self.allocator, expr, index) };
            } else if (self.check(TokenType.Dot)) {
                _ = try self.advance();
                const member = (try self.consume(TokenType.Identifier, "Expected member name after '.'")).lexeme;
                const member_name = member;
                expr = ASTNode{ .MemberAccess = AST.MemberAccess.init(self.allocator, expr, member_name) };
            } else if (self.check(TokenType.Increment) or self.check(TokenType.Decrement)) {
                _ = try self.advance();
                const op = self.previous().lexeme;
                expr = ASTNode{ .UnaryExpr = AST.UnaryExpr.init(self.allocator, op, expr) };
            } else {
                break;
            }
        }

        return expr;
    }

    fn parsePrimary(self: *Parser) anyerror!ASTNode {
        if (self.check(TokenType.Integer)) {
            const token = try self.advance();
            const value = std.fmt.parseInt(i64, token.lexeme, 10) catch |err| {
                std.debug.print("Error: Invalid integer literal: {s} ({s})\n", .{ token.lexeme, @errorName(err) });
                std.process.exit(1);
            };
            return ASTNode{ .LiteralInt = AST.LiteralInt.init(self.allocator, value) };
        } else if (self.check(TokenType.FloatLit)) {
            const token = try self.advance();
            const value = std.fmt.parseFloat(f32, token.lexeme[0 .. token.lexeme.len - 1]) catch |err| {
                std.debug.print("Error: Invalid float literal: {s} ({s})\n", .{ token.lexeme, @errorName(err) });
                std.process.exit(1);
            };
            return ASTNode{ .LiteralFloat = AST.LiteralFloat.init(self.allocator, value) };
        } else if (self.check(TokenType.DoubleLit)) {
            const token = try self.advance();
            const value = std.fmt.parseFloat(f64, token.lexeme) catch |err| {
                std.debug.print("Error: Invalid double literal: {s} ({s})\n", .{ token.lexeme, @errorName(err) });
                std.process.exit(1);
            };
            return ASTNode{ .LiteralDouble = AST.LiteralDouble.init(self.allocator, value) };
        } else if (self.check(TokenType.True)) {
            _ = try self.advance();
            return ASTNode{ .LiteralBool = AST.LiteralBool.init(self.allocator, true) };
        } else if (self.check(TokenType.False)) {
            _ = try self.advance();
            return ASTNode{ .LiteralBool = AST.LiteralBool.init(self.allocator, false) };
        } else if (self.check(TokenType.StringLit)) {
            const token = try self.advance();
            const value = token.lexeme;
            return ASTNode{ .LiteralString = AST.LiteralString.init(self.allocator, value) };
        } else if (self.check(TokenType.Identifier)) {
            const token = try self.advance();
            const name = token.lexeme;
            return ASTNode{ .Identifier = AST.Identifier.init(self.allocator, name) };
        } else if (self.check(TokenType.OpenParen)) {
            _ = try self.advance();
            const expr = try self.parseExpression();
            _ = try self.consume(TokenType.CloseParen, "Expected ')' after expression");
            return expr;
        } else {
            return self.reportError("Expected expression");
        }
    }

    fn parseType(self: *Parser) anyerror!DataType {
        const token = try self.advance();
        return switch (token.type) {
            .Int => DataType.Int,
            .Float => DataType.Float,
            .Double => DataType.Double,
            .Bool => DataType.Bool,
            .Char => DataType.Char,
            .String => DataType.String,
            .Void => DataType.Void,
            .Identifier => DataType.Unknown,
            else => {
                return self.reportError("Expected type name");
            },
        };
    }

    fn consume(self: *Parser, expected: TokenType, error_msg: []const u8) anyerror!Token {
        if (self.check(expected)) {
            return try self.advance();
        }
        return self.reportError(error_msg);
    }

    fn skipComments(self: *Parser) void {
        while (!self.isAtEnd() and self.peek().type == TokenType.Comment) {
            self.current += 1;
        }
    }

    fn check(self: *Parser, token_type: TokenType) bool {
        self.skipComments();
        if (self.isAtEnd()) return false;
        return self.peek().type == token_type;
    }

    fn advance(self: *Parser) !Token {
        self.skipComments();
        if (!self.isAtEnd()) {
            self.current += 1;
        }
        return self.previous();
    }

    fn peek(self: *Parser) Token {
        return self.tokens[self.current];
    }

    fn peekAhead(self: *Parser, n: usize) ?Token {
        self.skipComments();
        if (self.current + n >= self.tokens.len) {
            return null;
        }
        return self.tokens[self.current + n];
    }

    fn previous(self: *Parser) Token {
        return self.tokens[self.current - 1];
    }

    fn isAtEnd(self: *Parser) bool {
        return self.current >= self.tokens.len or self.peek().type == TokenType.Eof;
    }

    fn reportError(self: *Parser, message: []const u8) ParserError {
        const token = self.peek();
        std.debug.print("Parse Error: {s} at line {d}, column {d}\n", .{ message, token.line, token.col });
        return error.ParseError;
    }
};
