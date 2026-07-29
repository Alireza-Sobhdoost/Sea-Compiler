const std = @import("std");
const SEA_Compiler = @import("SEA_Compiler");

pub fn main(init: std.process.Init) !void {
    // ! depricated ....
    // var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    //* New Version :
    // var gpa = std.heap.DebugAllocator(.{}){};

    var gpa = std.heap.ArenaAllocator.init(std.heap.page_allocator);

    defer _ = gpa.deinit();
    const allocator = gpa.allocator();

    const args = try init.minimal.args.toSlice(allocator);
    SEA_Compiler.Globals.io = init.io;

    const source_file = try SEA_Compiler.readSourceFile(
        allocator,
        args,
    );
    defer allocator.free(source_file.content);

    var lexer = SEA_Compiler.Lexer.init(allocator, source_file.content);
    defer lexer.deinit();

    try lexer.tokenize();

    try SEA_Compiler.sendLog(allocator, "Lexical analysis complete");
    try SEA_Compiler.sendTokens(allocator, lexer.tokens.items);

    var parser = SEA_Compiler.Parser.init(allocator, lexer.tokens.items);

    try SEA_Compiler.sendLog(allocator, "Parsing started");

    const ast = try parser.parse();
    defer ast.deinit(allocator);

    try SEA_Compiler.sendLog(allocator, "Parsing complete - AST generated");

    const ast_json = try ast.toJson(allocator);
    defer allocator.free(ast_json);

    try SEA_Compiler.sendAST(allocator, ast_json);

    // Semantic Analysis
    var analyzer = SEA_Compiler.SemanticAnalyzer.init(allocator);
    defer analyzer.deinit();

    try SEA_Compiler.sendLog(allocator, "Semantic analysis started");

    analyzer.analyze(ast) catch |err| {
        try SEA_Compiler.sendLog(allocator, "Semantic analysis completed with errors");
        return err;
    };

    try SEA_Compiler.sendLog(allocator, "Semantic analysis complete");
}
