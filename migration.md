# Zig Migration Guide
## Migrating SEA Compiler
### From Zig 0.15.1 → Zig 0.17.0-dev

---

# Overview

This project was originally written for Zig 0.15.1.

Migrating to Zig 0.17-dev introduces one of the largest API migrations in Zig's history.

The majority of breaking changes are **not language changes**.

Instead they come from:

- Build System redesign
- std.Io redesign
- File system migration
- Process API redesign
- Allocator updates

Fortunately, the compiler, syntax, generics, comptime, enums, unions, structs and error handling remain largely unchanged.

---

# Architecture Changes

Old architecture

```

Application
│
├── std.fs
├── std.io
├── std.process
└── std.heap.GeneralPurposeAllocator

```

New architecture

```

Application
│
├── std.Io
│      │
│      ├── Dir
│      ├── File
│      ├── Timestamp
│      ├── Reader
│      └── Writer
│
├── std.process.Init
│
└── std.heap.DebugAllocator

```

The largest conceptual change is:

> I/O is now an explicit dependency.

Instead of hidden global state, nearly every filesystem or stream operation now requires an `Io` instance.

---

# Error 1
## Build.args removed

### Old

```zig
if (b.args) |args| {
    run_cmd.addArgs(args);
}
```

### New

The build system no longer exposes `Build.args`.

Arguments are handled through the Run step APIs.

Reason:

The build graph was redesigned.

---

# Error 2
## GeneralPurposeAllocator removed

### Old

```zig
var gpa = std.heap.GeneralPurposeAllocator(.{}){};
```

### New

```zig
var gpa = std.heap.DebugAllocator(.{}){};
```

or

```zig
var arena =
    std.heap.ArenaAllocator.init(
        std.heap.page_allocator,
    );
```

Reason

GeneralPurposeAllocator has been renamed to DebugAllocator.

Its purpose is debugging, leak detection and memory corruption detection.

---

# Error 3
## process.argsAlloc removed

### Old

```zig
const args =
    try std.process.argsAlloc(allocator);
```

### New

```zig
pub fn main(init: std.process.Init) !void {

    const args =
        try init.args.toSlice(
            allocator,
        );

}
```

Reason

Arguments are now provided through process initialization.

---

# Error 4
## fs.realpathAlloc removed

### Old

```zig
std.fs.realpathAlloc(...)
```

### New

```zig
std.Io.Dir.realPathFileAlloc(...)
```

Reason

Filesystem functionality moved into std.Io.

---

# Error 5
## openFileAbsolute removed

### Old

```zig
std.fs.openFileAbsolute(...)
```

### New

```zig
std.Io.Dir.openFileAbsolute(...)
```

or

```zig
dir.openFile(...)
```

Reason

All file operations are now methods on Io.Dir.

---

# Error 6
## File.readToEndAlloc removed

### Old

```zig
file.readToEndAlloc(...)
```

### New

Preferred

```zig
dir.readFileAlloc(...)
```

Reason

The directory now owns the "open + read" workflow.

---

# Error 7
## std.fs.File removed

### Old

```zig
const stdout =
    std.fs.File{
        .handle = 1,
    };
```

### New

```zig
const stdout =
    std.Io.File.stdout();
```

Reason

File handles moved into std.Io.

---

# Error 8
## File.writeAll removed

### Old

```zig
stdout.writeAll(...)
```

### New

```zig
stdout.writeStreamingAll(
    io,
    data,
);
```

Reason

Every write operation now requires an Io instance.

---

# The Io Object

The biggest conceptual change.

Old

```

Filesystem magically works.

```

New

```

Filesystem
needs
an Io object.

```

Example

```zig
pub fn foo(
    io: std.Io,
) !void {

    const stdout =
        std.Io.File.stdout();

    try stdout.writeStreamingAll(
        io,
        "Hello",
    );

}
```

---

# Passing Io Around

Instead of

```zig
sendLog(
    allocator,
    msg,
);
```

you now write

```zig
sendLog(
    allocator,
    io,
    msg,
);
```

---

# Better Design

Instead of passing

- allocator
- io

everywhere

create

```zig
const Context = struct {

    allocator:
        std.mem.Allocator,

    io:
        std.Io,

};
```

Then

```zig
sendLog(ctx,...)
```

This scales much better.

---

# Arena Allocator

Old

```zig
GeneralPurposeAllocator
```

New

```zig
ArenaAllocator
        │
        ▼
page_allocator
```

Example

```zig
var arena =
    std.heap.ArenaAllocator.init(
        std.heap.page_allocator,
    );

defer arena.deinit();

const allocator =
    arena.allocator();
```

---

# Recommended Compiler Architecture

```

main()

│

├── Context
│
├── allocator
│
├── io
│
├── readSourceFile()
│
├── Lexer
│
├── Parser
│
├── SemanticAnalyzer
│
└── JsonOutput

```

Every subsystem receives

```

ctx

```

instead of

```

allocator

io

```

---

# Summary Table

| Old | New | Notes |
|------|------|------|
| Build.args | Run step API | Build system redesign |
| GeneralPurposeAllocator | DebugAllocator | Debug allocator |
| argsAlloc | init.args.toSlice | Juicy Main |
| std.io | std.Io | Namespace renamed |
| std.fs.Dir | std.Io.Dir | Filesystem redesign |
| std.fs.File | std.Io.File | File redesign |
| realpathAlloc | realPathFileAlloc | Dir method |
| openFileAbsolute | Io.Dir.openFileAbsolute | Dir API |
| readToEndAlloc | readFileAlloc | Higher level helper |
| writeAll | writeStreamingAll | Requires Io |
| close() | close(io) | Requires Io |
| read() | readStreaming() | Requires Io |
| write() | writeStreaming() | Requires Io |

---

# Lessons Learned

The migration is primarily an API migration.

The Zig language itself changed very little.

The largest changes are:

- Build System
- std.Io
- Process initialization
- Filesystem
- Allocators

Once these are migrated, the remainder of the compiler code is usually straightforward.

---

# Official References

References

[Zig 0.16.0 Release Notes](https://ziglang.org/download/0.16.0/release-notes.html)
    

[Zig Build System Documentation](https://ziglang.org/learn/build-system/)

[Zig 0.16.0 Release Announcement](https://ziglang.org/news/0.16.0-released/)

[Build System Reworked (Developer Devlog)](https://www.reddit.com/r/Zig/comments/1tovwoi/devlog_build_system_reworked/)