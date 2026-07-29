# Sea++ Compiler 🌊⚡
[![Language: Zig](https://img.shields.io/badge/language-Zig-f7a41d?logo=zig&logoColor=white)](https://ziglang.org)
[![Topic: Compiler](https://img.shields.io/badge/topic-Compiler-blue?style=flat-square)](#)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![Build Status](https://img.shields.io/badge/build-passing-brightgreen?style=flat-square&logo=github)](#)


> A modern, high-performance **Compiler** for the **Sea++ programming language**, built entirely in **Zig** with a feature-rich **Python TUI** for interactive development.

---

## 📜 Table of Contents
- [Overview](#-overview)
- [Features](#-features)
- [Architecture](#-architecture)
- [Requirements](#-requirements)
- [Getting Started](#-getting-started)
- [Usage](#-usage)
- [TUI Client](#-tui-client)
- [Project Structure](#-project-structure)
- [Development Roadmap](#-development-roadmap)
- [Contributing](#-contributing)
- [License](#-license)

---

## 🚀 Overview

**Sea++ Compiler** is a complete compiler implementation for the **Sea++** programming language, written in **Zig 0.15.1**. It features a modular architecture with clean separation between lexing, parsing, semantic analysis, and JSON output generation.

The compiler processes `.sea` source files through a multi-stage pipeline:
1. **Lexical Analysis** - Tokenizes source code into structured tokens
2. **Parsing** - Builds an Abstract Syntax Tree (AST) from tokens
3. **Semantic Analysis** - Validates types, scopes, function calls, and class dependencies
4. **JSON Output** - Emits structured compilation results for external tools

### Core Objective
To provide a robust, extensible compiler foundation with zero memory leaks (verified via Zig's GeneralPurposeAllocator), real-time semantic feedback, and an interactive TUI for streamlined development workflows.

---

## 🔄 Version Compatibility

This project has been migrated from **Zig 0.15.1** to **Zig 0.17.x (development)**.

| Branch / Commit | Zig Version | Status |
|-----------------|------------|--------|
| Commits before [`8a5eb16`](https://github.com/Alireza-Sobhdoost/Sea-Compiler/commit/8a5eb16306407f7011f0d46c9578deae8cb7edaf) |**0.15.1** | Legacy |
| Current [`main`](https://github.com/Alireza-Sobhdoost/Sea-Compiler.git) branch | **0.17.0-dev** | Active |

If you are using **Zig 0.15.1**, checkout a commit **before the migration commit**.

If you are using **Zig 0.17.x**, use the latest version of the repository.

📖 See [Migration Notes](migration.md) for a detailed explanation of every API migration and breaking change.

---

## ✨ Features

- **🏗️ Modular Architecture**: Clean separation between Lexer (`src/io/lexer.zig`), Parser (`src/io/parser.zig`), Semantic Analyzer (`src/io/semantic_analyzer.zig`), and JSON Output (`src/io/json_output.zig`).
- **🔍 Lexical Analysis**: Full tokenization with type classification, line/column tracking, and comment handling.
- **🌳 AST Generation**: Comprehensive Abstract Syntax Tree supporting classes, functions, control flow, and expressions.
- **✅ Semantic Analysis**: 
  - Scoped variable tracking with push/pop scope management
  - Function signature validation (existence, parameter count, type matching)
  - Class registry with circular dependency detection
  - Compile-time math expression evaluation (constant folding)
  - Main function constraint validation (exactly one, no parameters)
- **📊 JSON Output**: Structured compilation results including tokens, AST, semantic logs, and error reports.
- **🖥️ Python TUI**: Interactive development environment with file editing, compilation, token visualization, and semantic feedback.
- **🧹 Zero Memory Leaks**: All allocations tracked and freed; verified via Zig's GPA.

---

## 🏗️ Architecture

The compiler follows a traditional multi-pass compilation pipeline:

1. **Lexer** (`src/io/lexer.zig`): Reads source code and produces a stream of tokens (keywords, identifiers, literals, operators).
2. **Parser** (`src/io/parser.zig`): Consumes tokens and constructs an AST, handling classes, functions, control structures, and expressions.
3. **Semantic Analyzer** (`src/io/semantic_analyzer.zig`): Validates the AST using symbol tables with scope management, function registries, and class dependency tracking.
4. **JSON Output** (`src/io/json_output.zig`): Serializes compilation results into structured JSON for consumption by the TUI or other tools.
5. **TUI Client** (`scripts/tui_client.py`): Python-based interactive interface using Textual, providing real-time feedback and visual debugging.

---
## 🖊 Requirements

- **Zig compiler v0.15.1 or v0.17.x**

  This project is built and tested with **Zig 0.15.1 and v0.17.x**.  
  You can download the correct version from the official Zig website:

  👉 https://ziglang.org/download/

  Make sure the `zig` binary is available in your `PATH`:
  ```bash
  zig version
  ```
  Expected output:
  ```bash
    0.15.1 // or 0.17.x
  ```
- **Python 3.10+** (for TUI client)
- **Make** (optional, for convenience targets)

---


## 🏁 Getting Started

This project uses **Make** to simplify building, running, and testing the Sea++ Compiler. The Makefile is already configured to handle:

* Building the executable
* Running the compiler on `.sea` source files
* Launching the TUI client
* Running tests
* Cleaning build artifacts

### Prerequisites

Make sure you have:

* **Zig v0.15.1 or v0.17.x** installed and in your `PATH`.
* **Python 3.10+** installed (for TUI).
* **Make** installed (usually preinstalled on Linux/macOS).

  Check versions:

  ```bash
  zig version
  python3 --version
  make --version
  ```

---

### Build the Project

  To compile the compiler:

  ```bash
  make build
  ```

  This will generate the executable in:

  ```
  ./zig-out/bin/SEA_Compiler
  ```

---

### Run the Compiler

To compile a Sea++ source file:

```bash
make run FILE=tests/test_phase1.sea
```

You can also run directly via `zig build run`:

```bash
zig build run -- tests/test_phase1.sea
```

Or run the binary directly after building:

```bash
./zig-out/bin/SEA_Compiler <source_file.sea>
```

---

### Running Tests

```bash
make test
```

---

### Cleaning Build Artifacts

To remove compiled binaries and temporary files:

```bash
make clean
```

For a full deep clean:

```bash
make distclean
```

---

### Makefile Targets Summary

| Target             | Description                                        |
| ------------------ | -------------------------------------------------- |
| `build`            | Build compiler via `zig build`                     |
| `run FILE=<f>`     | Compile a Sea++ source file                        |
| `tui`              | Launch TUI client                                  |
| `compile`          | Alias for `run`                                    |
| `test`             | Run tests via `zig build test`                     |
| `clean`            | Remove build artifacts                             |
| `distclean`        | Deep clean (includes cache)                        |
| `help`             | Print help for all targets                         |

**TUI Keybindings:**
| Key    | Action         |
| ------ | -------------- |
| `F2`   | Save file      |
| `F3`   | Open file      |
| `F4`   | New file       |
| `F5`   | Compile        |
| `Q`    | Quit           |

---

## 💻 Usage

### Running the Compiler (CLI)

The compiler accepts a single argument: the path to a `.sea` source file.

```bash
# After building
./zig-out/bin/SEA_Compiler <source_file.sea>
```

### Example Output

The compiler emits structured JSON to stdout:

```json
{"type":"log","msg":"Lexical analysis complete"}
{"type":"tokens","data":[...]}
{"type":"log","msg":"Parsing started"}
{"type":"log","msg":"Parsing complete - AST generated"}
{"type":"ast","data":{...}}
{"type":"log","msg":"Semantic analysis started"}
{"type":"math_expression","name":"x","value":"15"}
{"type":"function_call","name":"add","params":["5","10"]}
{"type":"log","msg":"Semantic analysis complete"}
```

### Semantic Feedback Types

| JSON Type            | Description                                      |
| -------------------- | ------------------------------------------------ |
| `math_expression`    | Compile-time evaluated math with result          |
| `expression_result`  | Intermediate expression value                    |
| `function_call`      | Validated function call with parameter values    |
| `sem_error`          | Semantic error (unknown variable, type mismatch, duplicate declaration, etc.) |

---

## 🖥️ TUI Client

The **Sea++ TUI Client** is a Python-based interactive development environment built using [**Textual**](https://github.com/Textualize/textual).

### Setup
First install the needed packages from the [requirements](requirements.txt)
```bash
pip install -r requirements.txt
```

### Launch

```bash
make tui
# or
python3 scripts/tui_client.py
```

### Features

* **📝 File Editor**: Write and edit `.sea` source files with syntax highlighting.
* **🔑 Token Table**: Visualize all tokens generated during lexical analysis.
* **🌳 AST Viewer**: Inspect the parsed abstract syntax tree.
* **📊 Semantic Log**: Real-time semantic feedback including math results, function calls, and errors.
* **⌨️ Keyboard Shortcuts**:
  * `F2` - Save current file
  * `F3` - Open a file
  * `F4` - Create a New file
  * `F5` - Compile current file
  * `Q` - Quit

---

## Usage Examples

### Compilation Output
![Compilation Example](./docs/Images/1.png)
### TUI Interface
![TUI Interface](./docs/Images/2.png)

---

## 🗺️ Development Roadmap

This project is developed in distinct phases to ensure stability and completeness.

- [x] **Phase 1**: Lexer & Token Definitions
- [x] **Phase 2**: Parser & AST Generation
- [x] **Phase 3**: Semantic Analysis (Scope Management, Type Checking, Function Validation)
- [x] **Phase 4**: JSON Output & TUI Integration
- [x] **Phase 5**: Class Registry & Circular Dependency Detection
- [x] **Phase 6**: Memory Safety (Zero Leaks via GPA)
- [ ] **Phase 7**: Code Generation (LLVM / Assembly)
- [ ] **Phase 8**: Optimization Passes
- [ ] **Phase 9**: Standard Library & Built-in Functions

---

## 🤝 Contributing

This is an academic project. However, contributions are welcome in the form of:
- Adding new language features or syntax constructs.
- Implementing code generation backends.
- Improving error messages and source location tracking.
- Enhancing the TUI experience.

---

## 📄 License

Distributed under the MIT License. See [LICENSE](LICENSE) for more information.

---

<p align="center">
  <sub>Built with <a href="https://ziglang.org">Zig</a> and ❤️ by Alireza Sobhdoost.</sub>
</p>
