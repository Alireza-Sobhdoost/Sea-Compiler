const std = @import("std");

pub const DataType = enum {
    Int,
    Float,
    Double,
    Bool,
    Char,
    String,
    Void,
    Unknown,
};

pub fn dataTypeToString(dt: DataType) []const u8 {
    return switch (dt) {
        .Int => "int",
        .Float => "float",
        .Double => "double",
        .Bool => "bool",
        .Char => "char",
        .String => "string",
        .Void => "void",
        .Unknown => "unknown",
    };
}

pub const ASTNode = union(enum) {
    Program: *Program,
    ClassDef: *ClassDef,
    FunctionDef: *FunctionDef,
    MainFunc: *MainFunc,
    VarDecl: *VarDecl,
    IfStmt: *IfStmt,
    IfElseStmt: *IfElseStmt,
    WhileStmt: *WhileStmt,
    ForStmt: *ForStmt,
    DoWhileStmt: *DoWhileStmt,
    SwitchStmt: *SwitchStmt,
    CaseClause: *CaseClause,
    DefaultClause: *DefaultClause,
    ReturnStmt: *ReturnStmt,
    BreakStmt: void,
    TryStmt: *TryStmt,
    ImportStmt: *ImportStmt,
    BinaryExpr: *BinaryExpr,
    UnaryExpr: *UnaryExpr,
    CallExpr: *CallExpr,
    IndexExpr: *IndexExpr,
    MemberAccess: *MemberAccess,
    LiteralInt: *LiteralInt,
    LiteralFloat: *LiteralFloat,
    LiteralDouble: *LiteralDouble,
    LiteralBool: *LiteralBool,
    LiteralChar: *LiteralChar,
    LiteralString: *LiteralString,
    Identifier: *Identifier,
    Block: *Block,
    Assignment: *Assignment,
    CompoundAssignment: *CompoundAssignment,

    pub fn deinit(self: ASTNode, allocator: std.mem.Allocator) void {
        switch (self) {
            .Program => |p| {
                p.deinit(allocator);
                allocator.destroy(p);
            },
            .ClassDef => |c| {
                c.deinit(allocator);
                allocator.destroy(c);
            },
            .FunctionDef => |f| {
                f.deinit(allocator);
                allocator.destroy(f);
            },
            .MainFunc => |m| {
                m.deinit(allocator);
                allocator.destroy(m);
            },
            .VarDecl => |v| {
                v.deinit(allocator);
                allocator.destroy(v);
            },
            .IfStmt => |i| {
                i.deinit(allocator);
                allocator.destroy(i);
            },
            .IfElseStmt => |ie| {
                ie.deinit(allocator);
                allocator.destroy(ie);
            },
            .WhileStmt => |w| {
                w.deinit(allocator);
                allocator.destroy(w);
            },
            .ForStmt => |f| {
                f.deinit(allocator);
                allocator.destroy(f);
            },
            .DoWhileStmt => |d| {
                d.deinit(allocator);
                allocator.destroy(d);
            },
            .SwitchStmt => |s| {
                s.deinit(allocator);
                allocator.destroy(s);
            },
            .CaseClause => |c| {
                c.deinit(allocator);
                allocator.destroy(c);
            },
            .DefaultClause => |d| {
                d.deinit(allocator);
                allocator.destroy(d);
            },
            .ReturnStmt => |r| {
                r.deinit(allocator);
                allocator.destroy(r);
            },
            .BreakStmt => {},
            .TryStmt => |t| {
                t.deinit(allocator);
                allocator.destroy(t);
            },
            .ImportStmt => |i| {
                i.deinit(allocator);
                allocator.destroy(i);
            },
            .BinaryExpr => |b| {
                b.deinit(allocator);
                allocator.destroy(b);
            },
            .UnaryExpr => |u| {
                u.deinit(allocator);
                allocator.destroy(u);
            },
            .CallExpr => |c| {
                c.deinit(allocator);
                allocator.destroy(c);
            },
            .IndexExpr => |i| {
                i.deinit(allocator);
                allocator.destroy(i);
            },
            .MemberAccess => |m| {
                m.deinit(allocator);
                allocator.destroy(m);
            },
            .LiteralInt => |l| allocator.destroy(l),
            .LiteralFloat => |l| allocator.destroy(l),
            .LiteralDouble => |l| allocator.destroy(l),
            .LiteralBool => |l| allocator.destroy(l),
            .LiteralChar => |l| allocator.destroy(l),
            .LiteralString => |l| allocator.destroy(l),
            .Identifier => |i| {
                i.deinit(allocator);
                allocator.destroy(i);
            },
            .Block => |b| {
                b.deinit(allocator);
                allocator.destroy(b);
            },
            .Assignment => |a| {
                a.deinit(allocator);
                allocator.destroy(a);
            },
            .CompoundAssignment => |c| {
                c.deinit(allocator);
                allocator.destroy(c);
            },
        }
    }

    pub fn toJson(self: ASTNode, allocator: std.mem.Allocator) anyerror![]const u8 {
        var writer = std.Io.Writer.Allocating.init(allocator);
        defer writer.deinit();
        const w = &writer.writer;
        try self.toJsonWriter(w, allocator);

        return try allocator.dupe(u8, writer.written());
    }

    fn toJsonWriter(self: ASTNode, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        switch (self) {
            .Program => |p| try p.toJsonWriter(writer, allocator),
            .ClassDef => |c| try c.toJsonWriter(writer, allocator),
            .FunctionDef => |f| try f.toJsonWriter(writer, allocator),
            .MainFunc => |m| try m.toJsonWriter(writer, allocator),
            .VarDecl => |v| try v.toJsonWriter(writer, allocator),
            .IfStmt => |i| try i.toJsonWriter(writer, allocator),
            .IfElseStmt => |ie| try ie.toJsonWriter(writer, allocator),
            .WhileStmt => |w| try w.toJsonWriter(writer, allocator),
            .ForStmt => |f| try f.toJsonWriter(writer, allocator),
            .DoWhileStmt => |d| try d.toJsonWriter(writer, allocator),
            .SwitchStmt => |s| try s.toJsonWriter(writer, allocator),
            .CaseClause => |c| try c.toJsonWriter(writer, allocator),
            .DefaultClause => |d| try d.toJsonWriter(writer, allocator),
            .ReturnStmt => |r| try r.toJsonWriter(writer, allocator),
            .BreakStmt => try writer.writeAll("{\"type\":\"break_stmt\"}"),
            .TryStmt => |t| try t.toJsonWriter(writer, allocator),
            .ImportStmt => |i| try i.toJsonWriter(writer, allocator),
            .BinaryExpr => |b| try b.toJsonWriter(writer, allocator),
            .UnaryExpr => |u| try u.toJsonWriter(writer, allocator),
            .CallExpr => |c| try c.toJsonWriter(writer, allocator),
            .IndexExpr => |i| try i.toJsonWriter(writer, allocator),
            .MemberAccess => |m| try m.toJsonWriter(writer, allocator),
            .LiteralInt => |l| try l.toJsonWriter(writer),
            .LiteralFloat => |l| try l.toJsonWriter(writer),
            .LiteralDouble => |l| try l.toJsonWriter(writer),
            .LiteralBool => |l| try l.toJsonWriter(writer),
            .LiteralChar => |l| try l.toJsonWriter(writer),
            .LiteralString => |l| try l.toJsonWriter(writer),
            .Identifier => |i| try i.toJsonWriter(writer),
            .Block => |b| try b.toJsonWriter(writer, allocator),
            .Assignment => |a| try a.toJsonWriter(writer, allocator),
            .CompoundAssignment => |c| try c.toJsonWriter(writer, allocator),
        }
    }
};

pub const Program = struct {
    classes: std.ArrayList(ASTNode),
    functions: std.ArrayList(ASTNode),
    imports: std.ArrayList(ASTNode),
    main: ?ASTNode,

    pub fn init(allocator: std.mem.Allocator) *Program {
        const p = allocator.create(Program) catch unreachable;
        p.* = .{
            .classes = std.ArrayList(ASTNode).empty,
            .functions = std.ArrayList(ASTNode).empty,
            .imports = std.ArrayList(ASTNode).empty,
            .main = null,
        };
        return p;
    }

    pub fn deinit(self: *Program, allocator: std.mem.Allocator) void {
        for (self.classes.items) |node| node.deinit(allocator);
        self.classes.deinit(allocator);
        for (self.functions.items) |node| node.deinit(allocator);
        self.functions.deinit(allocator);
        for (self.imports.items) |node| node.deinit(allocator);
        self.imports.deinit(allocator);
        if (self.main) |m| m.deinit(allocator);
    }

    pub fn toJsonWriter(self: *Program, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"program\",\"classes\":[");
        for (self.classes.items, 0..) |node, i| {
            if (i > 0) try writer.writeAll(",");
            try node.toJsonWriter(writer, allocator);
        }
        try writer.writeAll("],\"functions\":[");
        for (self.functions.items, 0..) |node, i| {
            if (i > 0) try writer.writeAll(",");
            try node.toJsonWriter(writer, allocator);
        }
        try writer.writeAll("],\"imports\":[");
        for (self.imports.items, 0..) |node, i| {
            if (i > 0) try writer.writeAll(",");
            try node.toJsonWriter(writer, allocator);
        }
        try writer.writeAll("],\"main\":");
        if (self.main) |m| {
            try m.toJsonWriter(writer, allocator);
        } else {
            try writer.writeAll("null");
        }
        try writer.writeAll("}");
    }
};

pub const ClassDef = struct {
    name: []const u8,
    fields: std.ArrayList(ASTNode),
    methods: std.ArrayList(ASTNode),
    parent_class: ?[]const u8,

    pub fn init(allocator: std.mem.Allocator, name: []const u8) *ClassDef {
        const c = allocator.create(ClassDef) catch unreachable;
        c.* = .{
            .name = name,
            .fields = std.ArrayList(ASTNode).empty,
            .methods = std.ArrayList(ASTNode).empty,
            .parent_class = null,
        };
        return c;
    }

    pub fn deinit(self: *ClassDef, allocator: std.mem.Allocator) void {
        for (self.fields.items) |node| node.deinit(allocator);
        self.fields.deinit(allocator);
        for (self.methods.items) |node| node.deinit(allocator);
        self.methods.deinit(allocator);
    }

    pub fn toJsonWriter(self: *ClassDef, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"class_def\",\"name\":\"");
        try writer.writeAll(self.name);
        try writer.writeAll("\",\"fields\":[");
        for (self.fields.items, 0..) |node, i| {
            if (i > 0) try writer.writeAll(",");
            try node.toJsonWriter(writer, allocator);
        }
        try writer.writeAll("],\"methods\":[");
        for (self.methods.items, 0..) |node, i| {
            if (i > 0) try writer.writeAll(",");
            try node.toJsonWriter(writer, allocator);
        }
        try writer.writeAll("]");
        if (self.parent_class) |parent| {
            try writer.writeAll(",\"parent\":\"");
            try writer.writeAll(parent);
            try writer.writeAll("\"");
        }
        try writer.writeAll("}");
    }
};

pub const Param = struct {
    name: []const u8,
    param_type: DataType,
};

pub const FunctionDef = struct {
    name: []const u8,
    return_type: DataType,
    params: std.ArrayList(Param),
    body: std.ArrayList(ASTNode),

    pub fn init(allocator: std.mem.Allocator, name: []const u8, return_type: DataType) *FunctionDef {
        const f = allocator.create(FunctionDef) catch unreachable;
        f.* = .{
            .name = name,
            .return_type = return_type,
            .params = std.ArrayList(Param).empty,
            .body = std.ArrayList(ASTNode).empty,
        };
        return f;
    }

    pub fn deinit(self: *FunctionDef, allocator: std.mem.Allocator) void {
        self.params.deinit(allocator);
        for (self.body.items) |node| node.deinit(allocator);
        self.body.deinit(allocator);
    }

    pub fn toJsonWriter(self: *FunctionDef, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"function_def\",\"name\":\"");
        try writer.writeAll(self.name);
        try writer.writeAll("\",\"return_type\":\"");
        try writer.writeAll(dataTypeToString(self.return_type));
        try writer.writeAll("\",\"params\":[");
        for (self.params.items, 0..) |param, i| {
            if (i > 0) try writer.writeAll(",");
            try writer.writeAll("{\"name\":\"");
            try writer.writeAll(param.name);
            try writer.writeAll("\",\"type\":\"");
            try writer.writeAll(dataTypeToString(param.param_type));
            try writer.writeAll("\"}");
        }
        try writer.writeAll("],\"body\":[");
        for (self.body.items, 0..) |node, i| {
            if (i > 0) try writer.writeAll(",");
            try node.toJsonWriter(writer, allocator);
        }
        try writer.writeAll("]}");
    }
};

pub const MainFunc = struct {
    params: std.ArrayList(Param),
    body: std.ArrayList(ASTNode),

    pub fn init(allocator: std.mem.Allocator) *MainFunc {
        const m = allocator.create(MainFunc) catch unreachable;
        m.* = .{
            .params = std.ArrayList(Param).empty,
            .body = std.ArrayList(ASTNode).empty,
        };
        return m;
    }

    pub fn deinit(self: *MainFunc, allocator: std.mem.Allocator) void {
        self.params.deinit(allocator);
        for (self.body.items) |node| node.deinit(allocator);
        self.body.deinit(allocator);
    }

    pub fn toJsonWriter(self: *MainFunc, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"main_func\",\"params\":[");
        for (self.params.items, 0..) |p, i| {
            if (i > 0) try writer.writeAll(",");
            try writer.writeAll("{\"name\":\"");
            try writer.writeAll(p.name);
            try writer.writeAll("\",\"type\":\"");
            try writer.writeAll(dataTypeToString(p.param_type));
            try writer.writeAll("\"}");
        }
        try writer.writeAll("],\"body\":[");
        for (self.body.items, 0..) |node, i| {
            if (i > 0) try writer.writeAll(",");
            try node.toJsonWriter(writer, allocator);
        }
        try writer.writeAll("]}");
    }
};

pub const VarDecl = struct {
    name: []const u8,
    var_type: DataType,
    type_name: ?[]const u8,
    init_expr: ?ASTNode,

    pub fn init(allocator: std.mem.Allocator, name: []const u8, var_type: DataType, type_name: ?[]const u8, init_expr: ?ASTNode) *VarDecl {
        const v = allocator.create(VarDecl) catch unreachable;
        v.* = .{
            .name = name,
            .var_type = var_type,
            .type_name = type_name,
            .init_expr = init_expr,
        };
        return v;
    }

    pub fn deinit(self: *VarDecl, allocator: std.mem.Allocator) void {
        if (self.init_expr) |e| e.deinit(allocator);
    }

    pub fn toJsonWriter(self: *VarDecl, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"var_decl\",\"name\":\"");
        try writer.writeAll(self.name);
        try writer.writeAll("\",\"var_type\":\"");
        try writer.writeAll(dataTypeToString(self.var_type));
        try writer.writeAll("\"");
        if (self.type_name) |tn| {
            try writer.writeAll(",\"type_name\":\"");
            try writer.writeAll(tn);
            try writer.writeAll("\"");
        }
        if (self.init_expr) |expr| {
            try writer.writeAll(",\"init\":");
            try expr.toJsonWriter(writer, allocator);
        }
        try writer.writeAll("}");
    }
};

pub const IfStmt = struct {
    condition: ASTNode,
    body: std.ArrayList(ASTNode),

    pub fn init(allocator: std.mem.Allocator, condition: ASTNode) *IfStmt {
        const i = allocator.create(IfStmt) catch unreachable;
        i.* = .{
            .condition = condition,
            .body = std.ArrayList(ASTNode).empty,
        };
        return i;
    }

    pub fn deinit(self: *IfStmt, allocator: std.mem.Allocator) void {
        self.condition.deinit(allocator);
        for (self.body.items) |node| node.deinit(allocator);
        self.body.deinit(allocator);
    }

    pub fn toJsonWriter(self: *IfStmt, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"if_stmt\",\"condition\":");
        try self.condition.toJsonWriter(writer, allocator);
        try writer.writeAll(",\"body\":[");
        for (self.body.items, 0..) |node, i| {
            if (i > 0) try writer.writeAll(",");
            try node.toJsonWriter(writer, allocator);
        }
        try writer.writeAll("]}");
    }
};

pub const IfElseStmt = struct {
    condition: ASTNode,
    if_body: std.ArrayList(ASTNode),
    else_body: std.ArrayList(ASTNode),

    pub fn init(allocator: std.mem.Allocator, condition: ASTNode) *IfElseStmt {
        const ie = allocator.create(IfElseStmt) catch unreachable;
        ie.* = .{
            .condition = condition,
            .if_body = std.ArrayList(ASTNode).empty,
            .else_body = std.ArrayList(ASTNode).empty,
        };
        return ie;
    }

    pub fn deinit(self: *IfElseStmt, allocator: std.mem.Allocator) void {
        self.condition.deinit(allocator);
        for (self.if_body.items) |node| node.deinit(allocator);
        self.if_body.deinit(allocator);
        for (self.else_body.items) |node| node.deinit(allocator);
        self.else_body.deinit(allocator);
    }

    pub fn toJsonWriter(self: *IfElseStmt, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"if_else_stmt\",\"condition\":");
        try self.condition.toJsonWriter(writer, allocator);
        try writer.writeAll(",\"if_body\":[");
        for (self.if_body.items, 0..) |node, i| {
            if (i > 0) try writer.writeAll(",");
            try node.toJsonWriter(writer, allocator);
        }
        try writer.writeAll("],\"else_body\":[");
        for (self.else_body.items, 0..) |node, i| {
            if (i > 0) try writer.writeAll(",");
            try node.toJsonWriter(writer, allocator);
        }
        try writer.writeAll("]}");
    }
};

pub const WhileStmt = struct {
    condition: ASTNode,
    body: std.ArrayList(ASTNode),

    pub fn init(allocator: std.mem.Allocator, condition: ASTNode) *WhileStmt {
        const w = allocator.create(WhileStmt) catch unreachable;
        w.* = .{
            .condition = condition,
            .body = std.ArrayList(ASTNode).empty,
        };
        return w;
    }

    pub fn deinit(self: *WhileStmt, allocator: std.mem.Allocator) void {
        self.condition.deinit(allocator);
        for (self.body.items) |node| node.deinit(allocator);
        self.body.deinit(allocator);
    }

    pub fn toJsonWriter(self: *WhileStmt, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"while_stmt\",\"condition\":");
        try self.condition.toJsonWriter(writer, allocator);
        try writer.writeAll(",\"body\":[");
        for (self.body.items, 0..) |node, i| {
            if (i > 0) try writer.writeAll(",");
            try node.toJsonWriter(writer, allocator);
        }
        try writer.writeAll("]}");
    }
};

pub const ForStmt = struct {
    init_expr: ?ASTNode,
    condition: ?ASTNode,
    update: ?ASTNode,
    body: std.ArrayList(ASTNode),

    pub fn init(allocator: std.mem.Allocator) *ForStmt {
        const f = allocator.create(ForStmt) catch unreachable;
        f.* = .{
            .init_expr = null,
            .condition = null,
            .update = null,
            .body = std.ArrayList(ASTNode).empty,
        };
        return f;
    }

    pub fn deinit(self: *ForStmt, allocator: std.mem.Allocator) void {
        if (self.init_expr) |i| i.deinit(allocator);
        if (self.condition) |c| c.deinit(allocator);
        if (self.update) |u| u.deinit(allocator);
        for (self.body.items) |node| node.deinit(allocator);
        self.body.deinit(allocator);
    }

    pub fn toJsonWriter(self: *ForStmt, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"for_stmt\"");
        if (self.init_expr) |init_node| {
            try writer.writeAll(",\"init\":");
            try init_node.toJsonWriter(writer, allocator);
        }
        if (self.condition) |cond| {
            try writer.writeAll(",\"condition\":");
            try cond.toJsonWriter(writer, allocator);
        }
        if (self.update) |upd| {
            try writer.writeAll(",\"update\":");
            try upd.toJsonWriter(writer, allocator);
        }
        try writer.writeAll(",\"body\":[");
        for (self.body.items, 0..) |node, i| {
            if (i > 0) try writer.writeAll(",");
            try node.toJsonWriter(writer, allocator);
        }
        try writer.writeAll("]}");
    }
};

pub const DoWhileStmt = struct {
    body: std.ArrayList(ASTNode),
    condition: ASTNode,

    pub fn init(allocator: std.mem.Allocator, condition: ASTNode) *DoWhileStmt {
        const d = allocator.create(DoWhileStmt) catch unreachable;
        d.* = .{
            .body = std.ArrayList(ASTNode).empty,
            .condition = condition,
        };
        return d;
    }

    pub fn deinit(self: *DoWhileStmt, allocator: std.mem.Allocator) void {
        for (self.body.items) |node| node.deinit(allocator);
        self.body.deinit(allocator);
        self.condition.deinit(allocator);
    }

    pub fn toJsonWriter(self: *DoWhileStmt, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"do_while_stmt\",\"body\":[");
        for (self.body.items, 0..) |node, i| {
            if (i > 0) try writer.writeAll(",");
            try node.toJsonWriter(writer, allocator);
        }
        try writer.writeAll("],\"condition\":");
        try self.condition.toJsonWriter(writer, allocator);
        try writer.writeAll("}");
    }
};

pub const SwitchStmt = struct {
    expression: ASTNode,
    cases: std.ArrayList(ASTNode),

    pub fn init(allocator: std.mem.Allocator, expression: ASTNode) *SwitchStmt {
        const s = allocator.create(SwitchStmt) catch unreachable;
        s.* = .{
            .expression = expression,
            .cases = std.ArrayList(ASTNode).empty,
        };
        return s;
    }

    pub fn deinit(self: *SwitchStmt, allocator: std.mem.Allocator) void {
        self.expression.deinit(allocator);
        for (self.cases.items) |node| node.deinit(allocator);
        self.cases.deinit(allocator);
    }

    pub fn toJsonWriter(self: *SwitchStmt, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"switch_stmt\",\"expression\":");
        try self.expression.toJsonWriter(writer, allocator);
        try writer.writeAll(",\"cases\":[");
        for (self.cases.items, 0..) |node, i| {
            if (i > 0) try writer.writeAll(",");
            try node.toJsonWriter(writer, allocator);
        }
        try writer.writeAll("]}");
    }
};

pub const CaseClause = struct {
    value: ASTNode,
    body: std.ArrayList(ASTNode),

    pub fn init(allocator: std.mem.Allocator, value: ASTNode) *CaseClause {
        const c = allocator.create(CaseClause) catch unreachable;
        c.* = .{
            .value = value,
            .body = std.ArrayList(ASTNode).empty,
        };
        return c;
    }

    pub fn deinit(self: *CaseClause, allocator: std.mem.Allocator) void {
        self.value.deinit(allocator);
        for (self.body.items) |node| node.deinit(allocator);
        self.body.deinit(allocator);
    }

    pub fn toJsonWriter(self: *CaseClause, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"case_clause\",\"value\":");
        try self.value.toJsonWriter(writer, allocator);
        try writer.writeAll(",\"body\":[");
        for (self.body.items, 0..) |node, i| {
            if (i > 0) try writer.writeAll(",");
            try node.toJsonWriter(writer, allocator);
        }
        try writer.writeAll("]}");
    }
};

pub const DefaultClause = struct {
    body: std.ArrayList(ASTNode),

    pub fn init(allocator: std.mem.Allocator) *DefaultClause {
        const d = allocator.create(DefaultClause) catch unreachable;
        d.* = .{
            .body = std.ArrayList(ASTNode).empty,
        };
        return d;
    }

    pub fn deinit(self: *DefaultClause, allocator: std.mem.Allocator) void {
        for (self.body.items) |node| node.deinit(allocator);
        self.body.deinit(allocator);
    }

    pub fn toJsonWriter(self: *DefaultClause, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"default_clause\",\"body\":[");
        for (self.body.items, 0..) |node, i| {
            if (i > 0) try writer.writeAll(",");
            try node.toJsonWriter(writer, allocator);
        }
        try writer.writeAll("]}");
    }
};

pub const ReturnStmt = struct {
    expression: ?ASTNode,

    pub fn init(allocator: std.mem.Allocator, expression: ?ASTNode) *ReturnStmt {
        const r = allocator.create(ReturnStmt) catch unreachable;
        r.* = .{
            .expression = expression,
        };
        return r;
    }

    pub fn deinit(self: *ReturnStmt, allocator: std.mem.Allocator) void {
        if (self.expression) |e| e.deinit(allocator);
    }

    pub fn toJsonWriter(self: *ReturnStmt, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"return_stmt\"");
        if (self.expression) |expr| {
            try writer.writeAll(",\"expression\":");
            try expr.toJsonWriter(writer, allocator);
        }
        try writer.writeAll("}");
    }
};

pub const BreakStmt = struct {
    pub fn init() void {}

    pub fn deinit(self: void, allocator: std.mem.Allocator) void {
        _ = self;
        _ = allocator;
    }

    pub fn toJsonWriter(self: void, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        _ = self;
        _ = allocator;
        try writer.writeAll("{\"type\":\"break_stmt\"}");
    }
};

pub const TryStmt = struct {
    try_body: std.ArrayList(ASTNode),
    catch_body: ?std.ArrayList(ASTNode),

    pub fn init(allocator: std.mem.Allocator) *TryStmt {
        const t = allocator.create(TryStmt) catch unreachable;
        t.* = .{
            .try_body = std.ArrayList(ASTNode).empty,
            .catch_body = null,
        };
        return t;
    }

    pub fn deinit(self: *TryStmt, allocator: std.mem.Allocator) void {
        for (self.try_body.items) |node| node.deinit(allocator);
        self.try_body.deinit(allocator);
        if (self.catch_body) |*cb| {
            for (cb.items) |node| node.deinit(allocator);
            cb.deinit(allocator);
        }
    }

    pub fn toJsonWriter(self: *TryStmt, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"try_stmt\",\"try_body\":[");
        for (self.try_body.items, 0..) |node, i| {
            if (i > 0) try writer.writeAll(",");
            try node.toJsonWriter(writer, allocator);
        }
        try writer.writeAll("]");
        if (self.catch_body) |cb| {
            try writer.writeAll(",\"catch_body\":[");
            for (cb.items, 0..) |node, i| {
                if (i > 0) try writer.writeAll(",");
                try node.toJsonWriter(writer, allocator);
            }
            try writer.writeAll("]");
        }
        try writer.writeAll("}");
    }
};

pub const ImportStmt = struct {
    module_name: []const u8,

    pub fn init(allocator: std.mem.Allocator, module_name: []const u8) *ImportStmt {
        const i = allocator.create(ImportStmt) catch unreachable;
        i.* = .{
            .module_name = module_name,
        };
        return i;
    }

    pub fn deinit(self: *ImportStmt, allocator: std.mem.Allocator) void {
        _ = self;
        _ = allocator;
    }

    pub fn toJsonWriter(self: *ImportStmt, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        _ = allocator;
        try writer.writeAll("{\"type\":\"import_stmt\",\"module\":\"");
        try writer.writeAll(self.module_name);
        try writer.writeAll("\"}");
    }
};

pub const BinaryExpr = struct {
    operator: []const u8,
    left: ASTNode,
    right: ASTNode,

    pub fn init(allocator: std.mem.Allocator, operator: []const u8, left: ASTNode, right: ASTNode) *BinaryExpr {
        const b = allocator.create(BinaryExpr) catch unreachable;
        b.* = .{
            .operator = operator,
            .left = left,
            .right = right,
        };
        return b;
    }

    pub fn deinit(self: *BinaryExpr, allocator: std.mem.Allocator) void {
        self.left.deinit(allocator);
        self.right.deinit(allocator);
    }

    pub fn toJsonWriter(self: *BinaryExpr, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"binary_expr\",\"operator\":\"");
        try writer.writeAll(self.operator);
        try writer.writeAll("\",\"left\":");
        try self.left.toJsonWriter(writer, allocator);
        try writer.writeAll(",\"right\":");
        try self.right.toJsonWriter(writer, allocator);
        try writer.writeAll("}");
    }
};

pub const UnaryExpr = struct {
    operator: []const u8,
    operand: ASTNode,

    pub fn init(allocator: std.mem.Allocator, operator: []const u8, operand: ASTNode) *UnaryExpr {
        const u = allocator.create(UnaryExpr) catch unreachable;
        u.* = .{
            .operator = operator,
            .operand = operand,
        };
        return u;
    }

    pub fn deinit(self: *UnaryExpr, allocator: std.mem.Allocator) void {
        self.operand.deinit(allocator);
    }

    pub fn toJsonWriter(self: *UnaryExpr, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"unary_expr\",\"operator\":\"");
        try writer.writeAll(self.operator);
        try writer.writeAll("\",\"operand\":");
        try self.operand.toJsonWriter(writer, allocator);
        try writer.writeAll("}");
    }
};

pub const CallExpr = struct {
    name: []const u8,
    args: std.ArrayList(ASTNode),

    pub fn init(allocator: std.mem.Allocator, name: []const u8) *CallExpr {
        const c = allocator.create(CallExpr) catch unreachable;
        c.* = .{
            .name = name,
            .args = std.ArrayList(ASTNode).empty,
        };
        return c;
    }

    pub fn deinit(self: *CallExpr, allocator: std.mem.Allocator) void {
        for (self.args.items) |node| node.deinit(allocator);
        self.args.deinit(allocator);
    }

    pub fn toJsonWriter(self: *CallExpr, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"call_expr\",\"name\":\"");
        try writer.writeAll(self.name);
        try writer.writeAll("\",\"args\":[");
        for (self.args.items, 0..) |node, i| {
            if (i > 0) try writer.writeAll(",");
            try node.toJsonWriter(writer, allocator);
        }
        try writer.writeAll("]}");
    }
};

pub const IndexExpr = struct {
    array: ASTNode,
    index: ASTNode,

    pub fn init(allocator: std.mem.Allocator, array: ASTNode, index: ASTNode) *IndexExpr {
        const i = allocator.create(IndexExpr) catch unreachable;
        i.* = .{
            .array = array,
            .index = index,
        };
        return i;
    }

    pub fn deinit(self: *IndexExpr, allocator: std.mem.Allocator) void {
        self.array.deinit(allocator);
        self.index.deinit(allocator);
    }

    pub fn toJsonWriter(self: *IndexExpr, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"index_expr\",\"array\":");
        try self.array.toJsonWriter(writer, allocator);
        try writer.writeAll(",\"index\":");
        try self.index.toJsonWriter(writer, allocator);
        try writer.writeAll("}");
    }
};

pub const MemberAccess = struct {
    object: ASTNode,
    member: []const u8,

    pub fn init(allocator: std.mem.Allocator, object: ASTNode, member: []const u8) *MemberAccess {
        const m = allocator.create(MemberAccess) catch unreachable;
        m.* = .{
            .object = object,
            .member = member,
        };
        return m;
    }

    pub fn deinit(self: *MemberAccess, allocator: std.mem.Allocator) void {
        self.object.deinit(allocator);
    }

    pub fn toJsonWriter(self: *MemberAccess, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"member_access\",\"object\":");
        try self.object.toJsonWriter(writer, allocator);
        try writer.writeAll(",\"member\":\"");
        try writer.writeAll(self.member);
        try writer.writeAll("\"}");
    }
};

pub const LiteralInt = struct {
    value: i64,

    pub fn init(allocator: std.mem.Allocator, value: i64) *LiteralInt {
        const l = allocator.create(LiteralInt) catch unreachable;
        l.* = .{
            .value = value,
        };
        return l;
    }

    pub fn toJsonWriter(self: *LiteralInt, writer: anytype) anyerror!void {
        try writer.writeAll("{\"type\":\"literal_int\",\"value\":");
        var buf: [32]u8 = undefined;
        const s = try std.fmt.bufPrint(&buf, "{d}", .{self.value});
        try writer.writeAll(s);
        try writer.writeAll("}");
    }
};

pub const LiteralFloat = struct {
    value: f32,

    pub fn init(allocator: std.mem.Allocator, value: f32) *LiteralFloat {
        const l = allocator.create(LiteralFloat) catch unreachable;
        l.* = .{
            .value = value,
        };
        return l;
    }

    pub fn toJsonWriter(self: *LiteralFloat, writer: anytype) anyerror!void {
        try writer.writeAll("{\"type\":\"literal_float\",\"value\":");
        var buf: [64]u8 = undefined;
        const s = try std.fmt.bufPrint(&buf, "{d}", .{self.value});
        try writer.writeAll(s);
        try writer.writeAll("}");
    }
};

pub const LiteralDouble = struct {
    value: f64,

    pub fn init(allocator: std.mem.Allocator, value: f64) *LiteralDouble {
        const l = allocator.create(LiteralDouble) catch unreachable;
        l.* = .{
            .value = value,
        };
        return l;
    }

    pub fn toJsonWriter(self: *LiteralDouble, writer: anytype) anyerror!void {
        try writer.writeAll("{\"type\":\"literal_double\",\"value\":");
        var buf: [64]u8 = undefined;
        const s = try std.fmt.bufPrint(&buf, "{d}", .{self.value});
        try writer.writeAll(s);
        try writer.writeAll("}");
    }
};

pub const LiteralBool = struct {
    value: bool,

    pub fn init(allocator: std.mem.Allocator, value: bool) *LiteralBool {
        const l = allocator.create(LiteralBool) catch unreachable;
        l.* = .{
            .value = value,
        };
        return l;
    }

    pub fn toJsonWriter(self: *LiteralBool, writer: anytype) !void {
        try writer.writeAll("{\"type\":\"literal_bool\",\"value\":");
        if (self.value) {
            try writer.writeAll("true");
        } else {
            try writer.writeAll("false");
        }
        try writer.writeAll("}");
    }
};

pub const LiteralChar = struct {
    value: u8,

    pub fn init(allocator: std.mem.Allocator, value: u8) *LiteralChar {
        const l = allocator.create(LiteralChar) catch unreachable;
        l.* = .{
            .value = value,
        };
        return l;
    }

    pub fn toJsonWriter(self: *LiteralChar, writer: anytype) anyerror!void {
        try writer.writeAll("{\"type\":\"literal_char\",\"value\":\"");
        var buf: [4]u8 = undefined;
        const s = try std.fmt.bufPrint(&buf, "{c}", .{self.value});
        try writer.writeAll(s);
        try writer.writeAll("\"}");
    }
};

pub const LiteralString = struct {
    value: []const u8,

    pub fn init(allocator: std.mem.Allocator, value: []const u8) *LiteralString {
        const l = allocator.create(LiteralString) catch unreachable;
        l.* = .{
            .value = value,
        };
        return l;
    }

    pub fn toJsonWriter(self: *LiteralString, writer: anytype) !void {
        try writer.writeAll("{\"type\":\"literal_string\",\"value\":\"");
        for (self.value) |c| {
            switch (c) {
                '"' => try writer.writeAll("\\\""),
                '\\' => try writer.writeAll("\\\\"),
                '\n' => try writer.writeAll("\\n"),
                '\r' => try writer.writeAll("\\r"),
                '\t' => try writer.writeAll("\\t"),
                else => try writer.writeAll(&.{c}),
            }
        }
        try writer.writeAll("\"}");
    }
};

pub const Identifier = struct {
    name: []const u8,

    pub fn init(allocator: std.mem.Allocator, name: []const u8) *Identifier {
        const i = allocator.create(Identifier) catch unreachable;
        i.* = .{
            .name = name,
        };
        return i;
    }

    pub fn deinit(self: *Identifier, allocator: std.mem.Allocator) void {
        _ = self;
        _ = allocator;
    }

    pub fn toJsonWriter(self: *Identifier, writer: anytype) !void {
        try writer.writeAll("{\"type\":\"identifier\",\"name\":\"");
        try writer.writeAll(self.name);
        try writer.writeAll("\"}");
    }
};

pub const Block = struct {
    statements: std.ArrayList(ASTNode),

    pub fn init(allocator: std.mem.Allocator) *Block {
        const b = allocator.create(Block) catch unreachable;
        b.* = .{
            .statements = std.ArrayList(ASTNode).empty,
        };
        return b;
    }

    pub fn deinit(self: *Block, allocator: std.mem.Allocator) void {
        for (self.statements.items) |node| node.deinit(allocator);
        self.statements.deinit(allocator);
    }

    pub fn toJsonWriter(self: *Block, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"block\",\"statements\":[");
        for (self.statements.items, 0..) |node, i| {
            if (i > 0) try writer.writeAll(",");
            try node.toJsonWriter(writer, allocator);
        }
        try writer.writeAll("]}");
    }
};

pub const Assignment = struct {
    target: ASTNode,
    value: ASTNode,

    pub fn init(allocator: std.mem.Allocator, target: ASTNode, value: ASTNode) *Assignment {
        const a = allocator.create(Assignment) catch unreachable;
        a.* = .{
            .target = target,
            .value = value,
        };
        return a;
    }

    pub fn deinit(self: *Assignment, allocator: std.mem.Allocator) void {
        self.target.deinit(allocator);
        self.value.deinit(allocator);
    }

    pub fn toJsonWriter(self: *Assignment, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"assignment\",\"target\":");
        try self.target.toJsonWriter(writer, allocator);
        try writer.writeAll(",\"value\":");
        try self.value.toJsonWriter(writer, allocator);
        try writer.writeAll("}");
    }
};

pub const CompoundAssignment = struct {
    target: ASTNode,
    operator: []const u8,
    value: ASTNode,

    pub fn init(allocator: std.mem.Allocator, target: ASTNode, operator: []const u8, value: ASTNode) *CompoundAssignment {
        const c = allocator.create(CompoundAssignment) catch unreachable;
        c.* = .{
            .target = target,
            .operator = operator,
            .value = value,
        };
        return c;
    }

    pub fn deinit(self: *CompoundAssignment, allocator: std.mem.Allocator) void {
        self.target.deinit(allocator);
        self.value.deinit(allocator);
    }

    pub fn toJsonWriter(self: *CompoundAssignment, writer: anytype, allocator: std.mem.Allocator) anyerror!void {
        try writer.writeAll("{\"type\":\"compound_assignment\",\"target\":");
        try self.target.toJsonWriter(writer, allocator);
        try writer.writeAll(",\"operator\":\"");
        try writer.writeAll(self.operator);
        try writer.writeAll("\",\"value\":");
        try self.value.toJsonWriter(writer, allocator);
        try writer.writeAll("}");
    }
};
