const std = @import("std");
const AST = @import("../parser/ast.zig");
const ASTNode = AST.ASTNode;
const DataType = AST.DataType;
const JsonOutput = @import("json_output.zig");

pub const SemanticError = error{
    DuplicateFunction,
    FunctionNotFound,
    ParameterTypeMismatch,
    VariableNotFound,
    TypeMismatch,
    MissingMainFunction,
    MainHasArguments,
    DuplicateVariable,
};

pub const FunctionSignature = struct {
    name: []const u8,
    return_type: DataType,
    param_types: []DataType,
    param_names: [][]const u8,
};

pub const ClassRegistry = struct {
    class_names: std.ArrayList([]const u8),
    dependencies: std.ArrayList(Dependency),
    allocator: std.mem.Allocator,

    pub const Dependency = struct {
        from: []const u8,
        to: []const u8,
    };

    pub fn init(allocator: std.mem.Allocator) ClassRegistry {
        return .{
            .class_names = std.ArrayList([]const u8).empty,
            .dependencies = std.ArrayList(Dependency).empty,
            .allocator = allocator,
        };
    }

    pub fn deinit(self: *ClassRegistry) void {
        self.class_names.deinit(self.allocator);
        self.dependencies.deinit(self.allocator);
    }

    pub fn addClass(self: *ClassRegistry, name: []const u8) !bool {
        for (self.class_names.items) |n| {
            if (std.mem.eql(u8, n, name)) {
                return false;
            }
        }
        try self.class_names.append(self.allocator, name);
        return true;
    }

    pub fn addDependency(self: *ClassRegistry, from: []const u8, to: []const u8) !void {
        try self.dependencies.append(self.allocator, .{ .from = from, .to = to });
    }

    pub fn hasCircularDependency(self: *ClassRegistry) bool {
        for (self.class_names.items) |class_a| {
            for (self.class_names.items) |class_b| {
                if (!std.mem.eql(u8, class_a, class_b)) {
                    if (self.hasDependency(class_a, class_b) and self.hasDependency(class_b, class_a)) {
                        return true;
                    }
                }
            }
        }
        return false;
    }

    fn hasDependency(self: *ClassRegistry, from: []const u8, to: []const u8) bool {
        var visited = std.StringHashMap(void).init(self.allocator);
        defer visited.deinit();
        return self.dfs(from, to, &visited);
    }

    fn dfs(self: *ClassRegistry, current: []const u8, target: []const u8, visited: *std.StringHashMap(void)) bool {
        if (std.mem.eql(u8, current, target)) return true;
        if (visited.get(current) != null) return false;
        visited.put(current, {}) catch return false;

        for (self.dependencies.items) |dep| {
            if (std.mem.eql(u8, dep.from, current)) {
                if (self.dfs(dep.to, target, visited)) return true;
            }
        }
        return false;
    }
};

pub const SymbolTable = struct {
    functions: std.StringHashMap(FunctionSignature),
    scopes: std.ArrayList(std.StringHashMap(DataType)),
    allocator: std.mem.Allocator,

    pub fn init(allocator: std.mem.Allocator) SymbolTable {
        var scopes = std.ArrayList(std.StringHashMap(DataType)).empty;
        scopes.append(allocator, std.StringHashMap(DataType).init(allocator)) catch unreachable;
        return .{
            .functions = std.StringHashMap(FunctionSignature).init(allocator),
            .scopes = scopes,
            .allocator = allocator,
        };
    }

    pub fn deinit(self: *SymbolTable) void {
        var func_iter = self.functions.iterator();
        while (func_iter.next()) |entry| {
            self.allocator.free(entry.value_ptr.param_types);
            self.allocator.free(entry.value_ptr.param_names);
        }
        self.functions.deinit();
        for (self.scopes.items) |*scope| {
            scope.deinit();
        }
        self.scopes.deinit(self.allocator);
    }

    pub fn addFunction(self: *SymbolTable, name: []const u8, return_type: DataType, param_types: []DataType, param_names: [][]const u8) !void {
        const sig = FunctionSignature{
            .name = name,
            .return_type = return_type,
            .param_types = param_types,
            .param_names = param_names,
        };
        const res = try self.functions.getOrPut(name);
        if (res.found_existing) {
            return SemanticError.DuplicateFunction;
        }
        res.value_ptr.* = sig;
    }

    pub fn addVariable(self: *SymbolTable, name: []const u8, var_type: DataType) bool {
        if (self.scopes.items.len == 0) return false;
        const current_scope = &self.scopes.items[self.scopes.items.len - 1];
        const res = current_scope.getOrPut(name) catch return false;
        if (res.found_existing) {
            return false;
        }
        res.value_ptr.* = var_type;
        return true;
    }

    pub fn getFunction(self: *SymbolTable, name: []const u8) ?FunctionSignature {
        return self.functions.get(name);
    }

    pub fn getVariable(self: *SymbolTable, name: []const u8) ?DataType {
        var i: usize = self.scopes.items.len;
        while (i > 0) {
            i -= 1;
            if (self.scopes.items[i].get(name)) |dt| {
                return dt;
            }
        }
        return null;
    }

    pub fn pushScope(self: *SymbolTable) void {
        self.scopes.append(self.allocator, std.StringHashMap(DataType).init(self.allocator)) catch unreachable;
    }

    pub fn popScope(self: *SymbolTable) void {
        if (self.scopes.items.len > 1) {
            const idx = self.scopes.items.len - 1;
            var last = self.scopes.items[idx];
            last.deinit();
            self.scopes.shrinkRetainingCapacity(idx);
        }
    }

    pub fn clearVariables(self: *SymbolTable) void {
        for (self.scopes.items) |*scope| {
            scope.clearRetainingCapacity();
        }
    }
};

pub const SemanticAnalyzer = struct {
    symbol_table: SymbolTable,
    class_registry: ClassRegistry,
    allocator: std.mem.Allocator,
    main_count: usize,

    pub fn init(allocator: std.mem.Allocator) SemanticAnalyzer {
        return .{
            .symbol_table = SymbolTable.init(allocator),
            .class_registry = ClassRegistry.init(allocator),
            .allocator = allocator,
            .main_count = 0,
        };
    }

    pub fn deinit(self: *SemanticAnalyzer) void {
        self.symbol_table.deinit();
        self.class_registry.deinit();
    }

    fn registerBuiltinFunctions(self: *SemanticAnalyzer) !void {
        // void print(string msg)
        var print_params = try self.allocator.alloc(DataType, 1);
        print_params[0] = DataType.String;
        var print_param_names = try self.allocator.alloc([]const u8, 1);
        print_param_names[0] = "msg";
        try self.symbol_table.addFunction("print", DataType.Void, print_params, print_param_names);
    }

    pub fn analyze(self: *SemanticAnalyzer, program_node: ASTNode) anyerror!void {
        const program = program_node.Program;

        try self.registerBuiltinFunctions();
        try self.collectFunctions(program);
        try self.registerClasses(program);
        try self.analyzeProgram(program);
        try self.checkCircularDependencies();

        if (self.main_count == 0) {
            return SemanticError.MissingMainFunction;
        } else if (self.main_count > 1) {
            return SemanticError.DuplicateFunction;
        }
    }

    fn collectFunctions(self: *SemanticAnalyzer, program: *AST.Program) anyerror!void {
        for (program.functions.items) |node| {
            if (node == .FunctionDef) {
                const func = node.FunctionDef;
                var param_types = try self.allocator.alloc(DataType, func.params.items.len);
                var param_names = try self.allocator.alloc([]const u8, func.params.items.len);
                for (func.params.items, 0..) |param, i| {
                    param_types[i] = param.param_type;
                    param_names[i] = param.name;
                }
                try self.symbol_table.addFunction(func.name, func.return_type, param_types, param_names);
            }
        }

        for (program.classes.items) |node| {
            if (node == .ClassDef) {
                const class_def = node.ClassDef;
                for (class_def.methods.items) |method_node| {
                    if (method_node == .FunctionDef) {
                        const func = method_node.FunctionDef;
                        var param_types = try self.allocator.alloc(DataType, func.params.items.len);
                        var param_names = try self.allocator.alloc([]const u8, func.params.items.len);
                        for (func.params.items, 0..) |param, i| {
                            param_types[i] = param.param_type;
                            param_names[i] = param.name;
                        }
                        try self.symbol_table.addFunction(func.name, func.return_type, param_types, param_names);
                    }
                }
            }
        }
    }

    fn registerClasses(self: *SemanticAnalyzer, program: *AST.Program) anyerror!void {
        for (program.classes.items) |node| {
            if (node == .ClassDef) {
                const class_def = node.ClassDef;
                const added = try self.class_registry.addClass(class_def.name);
                if (!added) {
                    try JsonOutput.sendSemError(self.allocator, "Duplicate class definition", class_def.name, 0, 0);
                    return SemanticError.DuplicateFunction;
                }
            }
        }

        for (program.classes.items) |node| {
            if (node == .ClassDef) {
                const class_def = node.ClassDef;

                for (class_def.fields.items) |field| {
                    if (field == .VarDecl) {
                        const var_decl = field.VarDecl;
                        if (var_decl.type_name) |tn| {
                            for (self.class_registry.class_names.items) |cn| {
                                if (std.mem.eql(u8, cn, tn)) {
                                    try self.class_registry.addDependency(class_def.name, tn);
                                    break;
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    fn checkCircularDependencies(self: *SemanticAnalyzer) anyerror!void {
        if (self.class_registry.hasCircularDependency()) {
            try JsonOutput.sendSemError(self.allocator, "Circular dependency detected between classes", "classes", 0, 0);
        }
    }

    fn analyzeProgram(self: *SemanticAnalyzer, program: *AST.Program) anyerror!void {
        if (program.main) |main_node| {
            if (main_node == .MainFunc) {
                const main_func = main_node.MainFunc;
                self.main_count += 1;
                if (main_func.params.items.len > 0) {
                    try JsonOutput.sendSemError(self.allocator, "Main function must have no parameters", "main", 0, 0);
                }
                self.symbol_table.pushScope();
                try self.analyzeStatements(&main_func.body);
                self.symbol_table.popScope();
            }
        }

        for (program.functions.items) |node| {
            if (node == .FunctionDef) {
                const func = node.FunctionDef;
                self.symbol_table.pushScope();
                for (func.params.items) |param| {
                    _ = self.symbol_table.addVariable(param.name, param.param_type);
                }
                try self.analyzeStatements(&func.body);
                self.symbol_table.popScope();
            } else if (node == .VarDecl) {
                const var_decl = node.VarDecl;
                _ = self.symbol_table.addVariable(var_decl.name, var_decl.var_type);
            }
        }

        for (program.classes.items) |node| {
            if (node == .ClassDef) {
                const class_def = node.ClassDef;
                for (class_def.methods.items) |method_node| {
                    if (method_node == .FunctionDef) {
                        const func = method_node.FunctionDef;
                        self.symbol_table.pushScope();
                        for (func.params.items) |param| {
                            _ = self.symbol_table.addVariable(param.name, param.param_type);
                        }
                        try self.analyzeStatements(&func.body);
                        self.symbol_table.popScope();
                    }
                }
            }
        }
    }

    fn analyzeStatements(self: *SemanticAnalyzer, statements: *std.ArrayList(ASTNode)) anyerror!void {
        for (statements.items) |node| {
            try self.analyzeStatement(node);
        }
    }

    fn analyzeStatement(self: *SemanticAnalyzer, node: ASTNode) anyerror!void {
        switch (node) {
            .VarDecl => |var_decl| {
                if (var_decl.init_expr) |init_val| {
                    try self.evaluateExpressionAndReport(init_val);
                    const value = try self.evaluateNode(init_val);
                    if (value) |v| {
                        try JsonOutput.sendMathExpression(self.allocator, var_decl.name, v);
                    }
                }
                const added = self.symbol_table.addVariable(var_decl.name, var_decl.var_type);
                if (!added) {
                    try JsonOutput.sendSemError(self.allocator, "Duplicate variable declaration in scope", var_decl.name, 0, 0);
                }
            },
            .IfStmt => |if_stmt| {
                try self.evaluateExpressionAndReport(if_stmt.condition);
                self.symbol_table.pushScope();
                try self.analyzeStatements(&if_stmt.body);
                self.symbol_table.popScope();
            },
            .IfElseStmt => |if_else| {
                try self.evaluateExpressionAndReport(if_else.condition);
                self.symbol_table.pushScope();
                try self.analyzeStatements(&if_else.if_body);
                self.symbol_table.popScope();
                self.symbol_table.pushScope();
                try self.analyzeStatements(&if_else.else_body);
                self.symbol_table.popScope();
            },
            .WhileStmt => |while_stmt| {
                try self.evaluateExpressionAndReport(while_stmt.condition);
                self.symbol_table.pushScope();
                try self.analyzeStatements(&while_stmt.body);
                self.symbol_table.popScope();
            },
            .ForStmt => |for_stmt| {
                self.symbol_table.pushScope();
                if (for_stmt.init_expr) |init_val| {
                    try self.evaluateExpressionAndReport(init_val);
                    if (init_val == .VarDecl) {
                        const vd = init_val.VarDecl;
                        const added = self.symbol_table.addVariable(vd.name, vd.var_type);
                        if (!added) {
                            try JsonOutput.sendSemError(self.allocator, "Duplicate variable declaration in for loop", vd.name, 0, 0);
                        }
                    }
                }
                if (for_stmt.condition) |cond| {
                    try self.evaluateExpressionAndReport(cond);
                }
                if (for_stmt.update) |upd| {
                    try self.evaluateExpressionAndReport(upd);
                }
                try self.analyzeStatements(&for_stmt.body);
                self.symbol_table.popScope();
            },
            .CallExpr => |call_expr| {
                try self.validateFunctionCall(call_expr);
            },
            .Assignment => |assign| {
                try self.evaluateExpressionAndReport(assign.value);
                try self.validateAssignment(assign);
            },
            else => {},
        }
    }

    fn evaluateExpressionAndReport(self: *SemanticAnalyzer, node: ASTNode) anyerror!void {
        const value = try self.evaluateNode(node);
        if (value) |v| {
            var buf: [64]u8 = undefined;
            const int_val: i64 = @intFromFloat(v);
            const is_int = v == @as(f64, @floatFromInt(int_val));
            const formatted = if (is_int)
                try std.fmt.bufPrint(&buf, "{d:.0}", .{v})
            else
                try std.fmt.bufPrint(&buf, "{d}", .{v});
            try JsonOutput.sendExpressionResult(self.allocator, formatted);
        }
    }

    fn evaluateNode(self: *SemanticAnalyzer, node: ASTNode) anyerror!?f64 {
        switch (node) {
            .LiteralInt => |lit| return @floatFromInt(lit.value),
            .LiteralFloat => |lit| return @floatCast(lit.value),
            .LiteralDouble => |lit| return @floatCast(lit.value),
            .BinaryExpr => |binary| {
                const left = try self.evaluateNode(binary.left) orelse return null;
                const right = try self.evaluateNode(binary.right) orelse return null;
                const result = if (std.mem.eql(u8, binary.operator, "+"))
                    left + right
                else if (std.mem.eql(u8, binary.operator, "-"))
                    left - right
                else if (std.mem.eql(u8, binary.operator, "*"))
                    left * right
                else if (std.mem.eql(u8, binary.operator, "/"))
                    if (right != 0) left / right else return null
                else if (std.mem.eql(u8, binary.operator, "%"))
                    if (right != 0) @mod(left, right) else return null
                else
                    return null;
                return result;
            },
            .UnaryExpr => |unary| {
                const operand = try self.evaluateNode(unary.operand) orelse return null;
                if (std.mem.eql(u8, unary.operator, "-")) {
                    return -operand;
                }
                return null;
            },
            else => return null,
        }
    }

    fn validateFunctionCall(self: *SemanticAnalyzer, call: *AST.CallExpr) anyerror!void {
        const func = self.symbol_table.getFunction(call.name);
        if (func == null) {
            try JsonOutput.sendSemError(self.allocator, "Function not found", call.name, 0, 0);
            return;
        }

        const sig = func.?;
        if (sig.param_types.len != call.args.items.len) {
            try JsonOutput.sendSemError(self.allocator, "Parameter count mismatch", call.name, 0, 0);
            return;
        }

        var has_error = false;
        for (call.args.items, 0..) |arg, i| {
            const expected_type = sig.param_types[i];
            const actual_type = try self.getExpressionType(arg);
            if (actual_type == .Unknown) {
                try JsonOutput.sendSemError(self.allocator, "Unknown variable or type", call.name, 0, 0);
                has_error = true;
                break;
            }
            if (actual_type != expected_type) {
                try JsonOutput.sendSemError(self.allocator, "Parameter type mismatch", call.name, 0, 0);
                has_error = true;
                break;
            }
        }

        if (has_error) return;

        var values = std.ArrayList([]const u8).empty;
        var needs_free = std.ArrayList(bool).empty;
        defer {
            for (values.items, 0..) |v, i| {
                if (needs_free.items[i]) {
                    self.allocator.free(v);
                }
            }
            needs_free.deinit(self.allocator);
            values.deinit(self.allocator);
        }
        for (call.args.items) |arg| {
            if (arg == .LiteralInt) {
                var buf: [32]u8 = undefined;
                const s = try std.fmt.bufPrint(&buf, "{d}", .{arg.LiteralInt.value});
                const copy = try self.allocator.dupe(u8, s);
                try values.append(self.allocator, copy);
                try needs_free.append(self.allocator, true);
            } else if (arg == .LiteralFloat) {
                var buf: [32]u8 = undefined;
                const s = try std.fmt.bufPrint(&buf, "{d}", .{arg.LiteralFloat.value});
                const copy = try self.allocator.dupe(u8, s);
                try values.append(self.allocator, copy);
                try needs_free.append(self.allocator, true);
            } else if (arg == .LiteralDouble) {
                var buf: [32]u8 = undefined;
                const s = try std.fmt.bufPrint(&buf, "{d}", .{arg.LiteralDouble.value});
                const copy = try self.allocator.dupe(u8, s);
                try values.append(self.allocator, copy);
                try needs_free.append(self.allocator, true);
            } else if (arg == .LiteralString) {
                try values.append(self.allocator, arg.LiteralString.value);
                try needs_free.append(self.allocator, false);
            } else if (arg == .Identifier) {
                try values.append(self.allocator, arg.Identifier.name);
                try needs_free.append(self.allocator, false);
            }
        }

        try JsonOutput.sendFunctionCall(self.allocator, call.name, values.items);
    }

    fn validateAssignment(self: *SemanticAnalyzer, assign: *AST.Assignment) anyerror!void {
        if (assign.target == .Identifier) {
            const name = assign.target.Identifier.name;
            if (self.symbol_table.getVariable(name) == null) {
                try JsonOutput.sendSemError(self.allocator, "Variable not found", name, 0, 0);
                return;
            }
        }
    }

    fn getExpressionType(self: *SemanticAnalyzer, node: ASTNode) anyerror!DataType {
        switch (node) {
            .LiteralInt => return DataType.Int,
            .LiteralFloat => return DataType.Float,
            .LiteralDouble => return DataType.Double,
            .LiteralBool => return DataType.Bool,
            .LiteralChar => return DataType.Char,
            .LiteralString => return DataType.String,
            .Identifier => |id| {
                if (self.symbol_table.getVariable(id.name)) |var_type| {
                    return var_type;
                }
                return DataType.Unknown;
            },
            .BinaryExpr => |binary| {
                const left_type = try self.getExpressionType(binary.left);
                const right_type = try self.getExpressionType(binary.right);
                if (left_type == .Double or right_type == .Double) return DataType.Double;
                if (left_type == .Float or right_type == .Float) return DataType.Float;
                if (left_type == .Int and right_type == .Int) return DataType.Int;
                return DataType.Unknown;
            },
            .UnaryExpr => |unary| {
                return try self.getExpressionType(unary.operand);
            },
            else => return DataType.Unknown,
        }
    }
};
