# ========================================
# Sea++ Compiler Makefile
# ========================================

# --- Tools ---
ZIG := zig
APP := SEA_Compiler
SRC := src/main.zig

# --- Directories ---
BUILD_DIR := zig-out
TEST_DIR := tests

# --- Colors ---
RED := \033[0;31m
GREEN := \033[0;32m
YELLOW := \033[0;33m
BLUE := \033[0;34m
NC := \033[0m

# --- Known targets ---
KNOWN_TARGETS := build run tui compile test clean help

# --- Default target ---
.PHONY: all
all: build

# --- Create directories ---
$(BUILD_DIR):
	@mkdir -p $(BUILD_DIR)

$(TEST_DIR):
	@mkdir -p $(TEST_DIR)

# --- Init ---
.PHONY: init
init:
	@printf "$(BLUE)Initializing build directories...$(NC)\n"
	@rm -rf $(BUILD_DIR)

# --- Build project with zig build ---
.PHONY: build
build: $(BUILD_DIR)
	@printf "$(BLUE)Building $(APP)...$(NC)\n"
	@$(ZIG) build
	@printf "$(GREEN)✓ Build complete!$(NC)\n"

# --- Run compiler on a file ---
.PHONY: run
run:
	@if [ -z "$(FILE)" ]; then \
		printf "$(RED)Error: FILE variable is required. Usage: make run FILE=<source.sea>$(NC)\n"; \
		exit 1; \
	fi
	@printf "$(BLUE)Compiling $(FILE)...$(NC)\n"
	@$(ZIG) build run -- $(FILE)

# --- Run TUI client ---
.PHONY: tui
tui:
	@printf "$(BLUE)Starting Sea++ Compiler TUI...$(NC)\n"
	@python3 scripts/tui_client.py

# --- Compile a specific file (alias for run) ---
.PHONY: compile
compile: run

# --- Run tests ---
.PHONY: test
test:
	@printf "$(BLUE)Running tests...$(NC)\n"
	@$(ZIG) build test

# --- Clean ---
.PHONY: clean
clean:
	@printf "$(BLUE)Cleaning build artifacts...$(NC)\n"
	@rm -rf $(BUILD_DIR)
	@rm -f $(APP)
	@printf "$(GREEN)✓ Clean complete!$(NC)\n"

# --- Deep clean ---
.PHONY: distclean
distclean: clean
	@rm -rf .zig-cache

# --- Help ---
.PHONY: help
help:
	@printf "$(BLUE)Sea++ Compiler Makefile$(NC)\n"
	@printf "==============================\n"
	@printf "Main targets:\n"
	@printf "  make build            - Build compiler via 'zig build'\n"
	@printf "  make run FILE=<f>     - Compile a Sea++ source file\n"
	@printf "  make tui              - Launch TUI client\n"
	@printf "  make test             - Run tests\n"
	@printf "  make clean            - Remove build artifacts\n"
	@printf "  make distclean        - Deep clean (includes cache)\n"
	@printf "\n"
	@printf "TUI Keybindings:\n"
	@printf "  F2  - Save file\n"
	@printf "  F3  - Open file\n"
	@printf "  F5  - Compile\n"
	@printf "  Q   - Quit\n"
