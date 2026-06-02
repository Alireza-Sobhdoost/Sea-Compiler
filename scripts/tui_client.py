import json
import subprocess
import os
import sys
from pathlib import Path

from textual.app import App, ComposeResult
from textual.containers import Horizontal, Vertical, Container
from textual.widgets import (
    Header,
    Footer,
    Static,
    DataTable,
    Label,
    RichLog,
    TextArea,
    Input,
    Button,
    Tree,
)
from textual.screen import Screen
from textual import events
from rich.text import Text


class TokenTable(Static):

    def compose(self) -> ComposeResult:
        yield DataTable()

    def on_mount(self):
        table = self.query_one(DataTable)
        table.add_column("Type")
        table.add_column("Lexeme")
        table.add_column("Line")
        table.add_column("Col")
        table.cursor_type = "row"
        table.zebra_stripes = True

    def update_tokens(self, tokens: list):
        table = self.query_one(DataTable)
        table.clear()

        if not tokens:
            table.add_row("-", "-", "-", "-")
            return

        for token in tokens:
            token_type = token.get("type", "Unknown")
            lexeme = token.get("lexeme", "")
            line = str(token.get("line", 0))
            col = str(token.get("col", 0))
            table.add_row(token_type, lexeme, line, col)


class OutputLog(Static):

    def compose(self) -> ComposeResult:
        yield RichLog()

    def on_mount(self):
        self.rich_log = self.query_one(RichLog)
        self.rich_log.wrap = True
        self.rich_log.highlight = True
        self.rich_log.auto_scroll = True

    def log_error(self, msg: str, line: int = None, col: int = None):
        location = ""
        if line is not None:
            location = f" (Line {line}"
            if col is not None:
                location += f", Col {col}"
            location += ")"
        text = Text(f"ERROR{location}: {msg}")
        text.stylize("bold red")
        self.rich_log.write(text)

    def log_warning(self, msg: str, line: int = None, col: int = None):
        location = ""
        if line is not None:
            location = f" (Line {line}"
            if col is not None:
                location += f", Col {col}"
            location += ")"
        text = Text(f"WARNING{location}: {msg}")
        text.stylize("bold yellow")
        self.rich_log.write(text)

    def log_info(self, msg: str):
        text = Text(f"INFO: {msg}")
        text.stylize("bold green")
        self.rich_log.write(text)

    def log_math(self, name: str, value: str):
        text = Text(f"[math_expression]: {name} = {value}")
        text.stylize("bold cyan")
        self.rich_log.write(text)

    def log_expression(self, value: str):
        text = Text(f"[expression_result]: {value}")
        text.stylize("cyan")
        self.rich_log.write(text)

    def log_function_call(self, name: str, params: list):
        params_str = ", ".join(params)
        text = Text(f"[function_call]: {name}({params_str})")
        text.stylize("bold cyan")
        self.rich_log.write(text)

    def log_sem_error(self, msg: str, context: str):
        text = Text(f"[sem_error]: {msg} (context: {context})")
        text.stylize("bold red")
        self.rich_log.write(text)

    def clear_log(self):
        self.rich_log.clear()


class ASTTree(Static):

    def compose(self) -> ComposeResult:
        yield Tree("AST Root", id="ast_tree")

    def on_mount(self):
        self.ast_tree_widget = self.query_one("#ast_tree", Tree)
        self.ast_tree_widget.guide_style = "dim cyan"

    def update_ast(self, ast_data: dict):
        # Use query_one to ensure we get the mounted widget
        tree_widget = self.query_one("#ast_tree", Tree)
        
        # Clear all children by iterating backwards
        root = tree_widget.root
        for child in reversed(root.children):
            child.remove()
            
        if not ast_data:
            root.add("No AST data")
            return
            
        self._build_tree(root, ast_data)

    def _build_tree(self, parent, node):
        if isinstance(node, dict):
            node_type = node.get("type", "unknown")
            label = Text(node_type, style="bold cyan")
            tree_node = parent.add(label)
            
            for key, value in node.items():
                if key == "type":
                    continue
                if isinstance(value, (dict, list)):
                    child = tree_node.add(Text(f"{key}:", style="dim yellow"))
                    self._build_tree(child, value)
                else:
                    tree_node.add(Text(f"{key}: {value}", style="green"))
        elif isinstance(node, list):
            for i, item in enumerate(node):
                child = parent.add(Text(f"[{i}]", style="dim"))
                self._build_tree(child, item)
        else:
            parent.add(Text(str(node), style="white"))


# --------------------------------------------------
# Main App
# --------------------------------------------------
class SeaPlusCompilerApp(App):

    CSS = """
    Screen { layout: vertical; }

    #main_area { height: 1fr; }

    #top_half { height: 50%; }

    #bottom_half { height: 50%; }

    TextArea {
        border: round cyan;
        padding: 0;
    }

    #token_panel {
        border: double blue;
        padding: 0;
    }

    #output_panel {
        border: double yellow;
        padding: 0;
    }

    #ast_panel {
        border: double magenta;
        padding: 0;
    }
    
    #editor_panel {
        border: double green;
        padding: 0;
    }

    .panel-title {
        dock: top;
        height: 1;
        text-align: center;
        text-style: bold;
        background: #1a1a1a;
        color: #e0e0e0;
    }

    #status_bar {
        dock: bottom;
        height: 1;
        padding: 0 1;
        background: #1a1a1a;
    }

    #file_info {
        dock: bottom;
        height: 1;
        padding: 0 1;
        background: #222;
        color: #888;
    }

    Tree {
        background: transparent;
    }
    """

    BINDINGS = [
        ("f2", "save_file", "Save"),
        ("f3", "open_file", "Open"),
        ("f4", "new_file", "New"),
        ("f5", "compile", "Compile"),
        ("q", "quit", "Quit"),
    ]

    def __init__(self, zig_binary_path: str = None):
        super().__init__()
        self.current_file_path: str = None
        self.current_content: str = ""
        self.zig_binary = zig_binary_path or self._find_zig_binary()
        self.latest_tokens: list = []

    def _find_zig_binary(self) -> str:
        candidates = [
            "zig-out/bin/SEA_Compiler",
            "./SEA_Compiler",
            "../zig-out/bin/SEA_Compiler",
        ]
        for candidate in candidates:
            if os.path.exists(candidate):
                return candidate
        return "SEA_Compiler"

    # --------------------------------------------------
    # Startup
    # --------------------------------------------------
    def on_mount(self):
        self.query_one("#status_label", Label).update("Ready - New (F4), Open (F3), or start editing")

    # --------------------------------------------------
    # Layout
    # --------------------------------------------------
    def compose(self) -> ComposeResult:
        yield Header()

        with Container(id="main_area"):
            with Horizontal(id="top_half"):
                with Vertical(id="editor_panel"):
                    yield Label("Source Editor", classes="panel-title")
                    yield TextArea(id="source_editor", language=None, show_line_numbers=True)
                with Vertical(id="token_panel"):
                    yield Label("Tokens", classes="panel-title")
                    yield TokenTable()

            with Horizontal(id="bottom_half"):
                with Vertical(id="ast_panel"):
                    yield Label("AST Tree", classes="panel-title")
                    yield ASTTree()
                with Vertical(id="output_panel"):
                    yield Label("Output", classes="panel-title")
                    yield OutputLog()

        with Container(id="file_info"):
            yield Label("No file opened", id="file_label")

        with Container(id="status_bar"):
            yield Label("Ready", id="status_label")

        yield Footer()

    # --------------------------------------------------
    # Status Updates
    # --------------------------------------------------
    def update_status(self, text: str):
        self.query_one("#status_label", Label).update(text)

    def update_file_label(self):
        file_label = self.query_one("#file_label", Label)
        if self.current_file_path:
            file_label.update(f"File: {self.current_file_path}")
        else:
            file_label.update("No file opened")

    # --------------------------------------------------
    # File Operations
    # --------------------------------------------------
    def action_new_file(self):
        def handle_new(path: str | None):
            if path is None:
                return

            try:
                if os.path.exists(path):
                    self.update_status(f"File already exists: {path}")
                    return

                with open(path, "w") as f:
                    f.write("")

                self.current_file_path = path
                self.current_content = ""

                editor = self.query_one("#source_editor", TextArea)
                editor.text = ""

                self.update_file_label()
                self.update_status(f"Created: {path}")

            except Exception as e:
                self.update_status(f"Error creating file: {e}")

        self.app.push_screen("new", callback=handle_new)

    def action_open_file(self):
        def handle_open(path: str | None):
            if path is None:
                return

            try:
                with open(path, "r") as f:
                    content = f.read()

                self.current_file_path = path
                self.current_content = content

                editor = self.query_one("#source_editor", TextArea)
                editor.text = content

                self.update_file_label()
                self.update_status(f"Opened: {path}")

            except Exception as e:
                self.update_status(f"Error opening file: {e}")

        self.app.push_screen("open", callback=handle_open)

    def action_save_file(self):
        if not self.current_file_path:
            self.update_status("No file opened - create or open a file first")
            return

        try:
            editor = self.query_one("#source_editor", TextArea)
            content = editor.text

            with open(self.current_file_path, "w") as f:
                f.write(content)

            self.current_content = content
            self.update_status(f"Saved: {self.current_file_path}")
            self.query_one(OutputLog).log_info("Save successful")

        except Exception as e:
            self.update_status(f"Error saving file: {e}")

    # --------------------------------------------------
    # Compilation
    # --------------------------------------------------
    def action_compile(self):
        if not self.current_file_path:
            self.update_status("Must save file before compiling! Press F2 first.")
            return

        editor = self.query_one("#source_editor", TextArea)
        current_editor_content = editor.text

        if current_editor_content != self.current_content:
            self.update_status("Unsaved changes! Save file first (F2)")
            return

        self.update_status("Compiling...")
        self.query_one(OutputLog).clear_log()
        self.query_one(TokenTable).update_tokens([])
        self.query_one(ASTTree).update_ast({})

        try:
            process = subprocess.Popen(
                [self.zig_binary, self.current_file_path],
                stdin=subprocess.DEVNULL,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE,
                text=True,
                bufsize=1,
            )

            stdout_output, stderr_output = process.communicate()

            output_log = self.query_one(OutputLog)
            token_table = self.query_one(TokenTable)
            ast_tree = self.query_one(ASTTree)
            
            tokens_data = []

            if stdout_output:
                for line in stdout_output.strip().split("\n"):
                    if not line.strip():
                        continue

                    try:
                        msg = json.loads(line)
                        msg_type = msg.get("type", "unknown")

                        if msg_type == "tokens":
                            tokens_data = msg.get("data", [])
                            token_table.update_tokens(tokens_data)
                        elif msg_type == "error":
                            output_log.log_error(
                                msg.get("msg", "Unknown error"),
                                msg.get("line"),
                                msg.get("col"),
                            )
                        elif msg_type == "warning":
                            output_log.log_warning(
                                msg.get("msg", "Unknown warning"),
                                msg.get("line"),
                                msg.get("col"),
                            )
                        elif msg_type == "log":
                            output_log.log_info(msg.get("msg", ""))
                        elif msg_type == "ast":
                            ast_data = msg.get("data", {})
                            if ast_data:
                                ast_tree.update_ast(ast_data)
                                output_log.log_info("AST generated successfully")
                            else:
                                output_log.log_warning("AST data is empty")
                        elif msg_type == "math_expression":
                            name = msg.get("name", "unknown")
                            value = msg.get("value", "")
                            output_log.log_math(name, value)
                        elif msg_type == "expression_result":
                            value = msg.get("value", "")
                            output_log.log_expression(value)
                        elif msg_type == "function_call":
                            name = msg.get("name", "unknown")
                            params = msg.get("params", [])
                            output_log.log_function_call(name, params)
                        elif msg_type == "sem_error":
                            msg_text = msg.get("msg", "Unknown semantic error")
                            context = msg.get("context", "")
                            output_log.log_sem_error(msg_text, context)
                        else:
                            output_log.log_info(f"Unknown message type: {msg_type}")

                    except json.JSONDecodeError:
                        output_log.log_warning(f"Non-JSON output: {line[:100]}")

            if process.returncode != 0:
                if stderr_output:
                    output_log.log_error(f"Compiler crashed (exit code {process.returncode})")
                    for err_line in stderr_output.strip().split("\n"):
                        if err_line.strip():
                            output_log.log_error(err_line)
                else:
                    output_log.log_error(f"Compiler exited with code {process.returncode}")
                self.update_status(f"Compilation failed (exit code {process.returncode})")
            else:
                self.update_status("Compilation successful")
                self.latest_tokens = tokens_data
                
                if tokens_data:
                    self.apply_token_highlighting(tokens_data)

        except FileNotFoundError:
            self.query_one(OutputLog).log_error(
                f"Compiler binary not found: {self.zig_binary}"
            )
            self.update_status("Compiler not found - run 'zig build' first")

        except Exception as e:
            self.query_one(OutputLog).log_error(f"Compilation error: {str(e)}")
            self.update_status("Compilation failed")

    # --------------------------------------------------
    # Token-based Syntax Highlighting
    # --------------------------------------------------
    def apply_token_highlighting(self, tokens: list):
        editor = self.query_one("#source_editor", TextArea)
        content = editor.text
        
        styled_lines = []
        lines = content.split('\n')
        
        for line_idx, line_text in enumerate(lines):
            line_num = line_idx + 1
            styled_line = ""
            last_col = 0
            
            line_tokens = [t for t in tokens if t.get("line") == line_num]
            line_tokens.sort(key=lambda t: t.get("col", 0))
            
            for token in line_tokens:
                token_col = token.get("col", 0)
                lexeme = token.get("lexeme", "")
                token_type = token.get("type", "")
                
                if token_col > last_col:
                    styled_line += line_text[last_col:token_col]
                
                styled_line += f"[{self._get_token_style(token_type)}]{lexeme}[/]"
                
                last_col = token_col + len(lexeme)
            
            if last_col < len(line_text):
                styled_line += line_text[last_col:]
            
            styled_lines.append(styled_line)
        
        styled_content = '\n'.join(styled_lines)
        
        from rich.text import Text
        from rich.console import Console
        console = Console()
        
        rich_text = Text.from_ansi(styled_content)
        
        editor.text = content
        self._styled_content = styled_content
    
    def _get_token_style(self, token_type: str) -> str:
        styles = {
            "Keyword": "bold green",
            "Comment": "italic dim",
            "String": "yellow",
            "Number": "cyan",
            "Operator": "magenta",
            "Punctuation": "white",
            "Identifier": "",
        }
        return styles.get(token_type, "")


# --------------------------------------------------
# File Open Screen
# --------------------------------------------------
class FileOpenScreen(Screen):

    def compose(self) -> ComposeResult:
        yield Label("Enter file path:", classes="title")
        yield Input(placeholder="path/to/source.sea", id="file_input")
        yield Button("Open", id="confirm_btn", variant="primary")
        yield Button("Cancel", id="cancel_btn", variant="error")

    def on_button_pressed(self, event: Button.Pressed):
        if event.button.id == "confirm_btn":
            file_input = self.query_one("#file_input", Input)
            path = file_input.value.strip()
            if path:
                self.dismiss(path)
            else:
                self.dismiss(None)
        elif event.button.id == "cancel_btn":
            self.dismiss(None)

    def on_input_submitted(self, event: Input.Submitted):
        path = event.value.strip()
        if path:
            self.dismiss(path)
        else:
            self.dismiss(None)


# --------------------------------------------------
# File New Screen
# --------------------------------------------------
class FileNewScreen(Screen):

    def compose(self) -> ComposeResult:
        yield Label("Enter new file path:", classes="title")
        yield Input(placeholder="path/to/new_file.sea", id="file_input")
        yield Button("Create", id="confirm_btn", variant="success")
        yield Button("Cancel", id="cancel_btn", variant="error")

    def on_button_pressed(self, event: Button.Pressed):
        if event.button.id == "confirm_btn":
            file_input = self.query_one("#file_input", Input)
            path = file_input.value.strip()
            if path:
                self.dismiss(path)
            else:
                self.dismiss(None)
        elif event.button.id == "cancel_btn":
            self.dismiss(None)

    def on_input_submitted(self, event: Input.Submitted):
        path = event.value.strip()
        if path:
            self.dismiss(path)
        else:
            self.dismiss(None)


# --------------------------------------------------
# Run
# --------------------------------------------------
if __name__ == "__main__":
    zig_binary = sys.argv[1] if len(sys.argv) > 1 else None
    app = SeaPlusCompilerApp(zig_binary_path=zig_binary)
    app.install_screen(FileOpenScreen, name="open")
    app.install_screen(FileNewScreen, name="new")
    app.run()
