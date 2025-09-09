# <center>My NeoVim Configuration</center>

A comprehensive Neovim configuration optimized for modern development with extensive language support, AI integration, and productivity features.

![Neovim](https://img.shields.io/badge/NeoVim-%23057C55.svg?style=for-the-badge&logo=neovim&logoColor=white)
![Vim](https://img.shields.io/badge/VIM-%2311AB00.svg?style=for-the-badge&logo=vim&logoColor=white)

## 🚀 Features

### 🎨 **Enhanced Editor Experience**
- **True Color Support**: Beautiful color schemes (Kanagawa, Catppuccin, Tokyo Night)
- **Status Line**: vim-airline with git integration
- **Buffer Management**: Advanced tabline and buffer navigation
- **File Icons**: DevIcons for enhanced file tree visualization
- **Syntax Highlighting**: vim-polyglot for comprehensive language support
- **Auto-completion**: CoC (Conquer of Completion) with LSP integration
- **Snippets**: UltiSnips with custom snippet library
- **Formatting**: Auto-formatting with Prettier and language-specific formatters

### 🤖 **AI Integration**
- **GitHub Copilot**: AI-powered code completion
- **GPT.nvim**: Custom AI assistant with Qwen integration
- **Visual AI Prompts**: Context-aware AI assistance for:
  - Code explanation and refinement
  - Grammar correction
  - Translation (EN/CN)
  - Content refinement
  - Academic paper polishing

### 🔍 **Search & Navigation**
- **Fuzzy Finding**: fzf with ripgrep integration
- **File Search**: Advanced file and content search
- **Git Integration**: Fugitive, GitGutter, and git blame
- **Quick Navigation**: EasyMotion for rapid cursor movement
- **Project Management**: vim-rooter for automatic project root detection

### 🛠️ **Development Tools**
- **Debugging**: Vimspector with Python debugging support
- **Terminal**: Floating terminals with multiple shells
- **File Management**: Ranger file manager integration
- **Git Workflow**: Complete git integration with lazygit support
- **Code Analysis**: LSP diagnostics and quick fixes
- **Build & Run**: One-click compilation and execution

### 📝 **Enhanced Editing**
- **Multiple Cursors**: Visual multi-cursor editing
- **Surround Operations**: vim-surround for bracket/quote management
- **Text Objects**: Advanced text manipulation
- **Auto-pairs**: Automatic bracket and quote pairing
- **Comment Management**: Easy commenting/uncommenting
- **Table Mode**: Advanced table editing for markdown and LaTeX

## 📦 Installation

### Prerequisites
```bash
# System dependencies
sudo pacman -S neovim nodejs npm ripgrep ranger fzf figlet xclip

# Python dependencies
pip install pynvim debugpy

# Neovim node.js support
npm install -g neovim

# Optional: Nerd fonts for better icons
# Install from your system package manager or download from https://www.nerdfonts.com/
```

### Quick Install
```bash
# Backup existing configuration
mv ~/.config/nvim ~/.config/nvim.backup

# Clone this configuration
git clone <your-repo-url> ~/.config/nvim

# Open Neovim (plugins will auto-install)
nvim
```

### Post-Installation Setup
1. **Run health check**: `:checkhealth`
2. **Install missing LSP servers**: `:CocInstall coc-pyright coc-tsserver coc-html`
3. **Setup Copilot**: `:Copilot setup` and authenticate
4. **Configure machine-specific settings**: Edit `~/.config/nvim/_machine_specific.vim`

## ⌨️ Key Mappings

### **Leader Key: `<Space>`**

#### **File & Buffer Management**
- `<Space> f` - Find files (FZF)
- `<Space> b` - Show open buffers
- `<Space> o` - Open Ranger file manager
- `<Space> O` - Open Ranger in new tab
- `<Space> h` - File history
- `<Space> l` - Search lines in current buffer
- `<Space> q` - Close current buffer
- `[` / `]` - Previous/Next buffer

#### **Search & Navigation**
- `<Space> s /` - Search history
- `<Space> s f` - Search files
- `<Space> s t` - Search text with ripgrep
- `<Space> s g` - Search git files
- `<Space> s h` - Search command history
- `<Space> s c` - Search commits
- `<Space> s b` - Search current buffer lines

#### **Git Operations**
- `<Space> g s` - Git status
- `<Space> g a` - Add all files
- `<Space> g A` - Add current file
- `<Space> g c` - Commit with message
- `<Space> g p` - Push changes
- `<Space> g P` - Pull changes
- `<Space> g d` - Git diff
- `<Space> g l` - Git log
- `<Space> g b` - Git blame
- `<Space> g j` - Next git hunk
- `<Space> g k` - Previous git hunk

#### **Code Actions (LSP)**
- `<Space> j d` - Show documentation
- `<Space> j r` - Rename symbol
- `<Space> j a` - Code actions
- `<Space> j f` - Format code
- `<Space> j n` - Next diagnostic
- `<Space> j p` - Previous diagnostic
- `<Space> j .` - Open CoC configuration

#### **AI Assistant**
- `<Space> c q` - Qwen3 prompt
- `<Space> c t` - Qwen3 thinking prompt
- `<Space> c c` - Code assistant

#### **Debugging**
- `<Space> d l` - Launch debugger
- `<Space> d b` - Toggle breakpoint
- `<Space> d c` - Continue execution
- `<Space> d s` - Step into
- `<Space> d o` - Step over
- `<Space> d S` - Step out
- `<Space> d r` - Restart debugger

#### **Window Management**
- `<Space> w =` - Balance windows
- `<Space> w w` - Toggle window maximization
- `<Space> w r` - Split window right
- `<Space> w b` - Split window below
- `<Space> w h` - Convert to horizontal split
- `<Space> w v` - Convert to vertical split

#### **Terminal Management**
- `<Space> T t` - Toggle floating terminal
- `<Space> T f` - New FZF terminal
- `<Space> T h` - New htop terminal
- `<Space> T p` - New Python terminal
- `<Space> T r` - New Ranger terminal

#### **Utilities**
- `<Space> u` - Toggle undo tree
- `<Space> y` - Yank history
- `<Space> n` - Snippets
- `<Space> z` - Zen mode (Goyo)
- `<Space> ;` - Command search
- `\` - Format code with ruff
- `|` - Fix code with ruff

### **Insert Mode Mappings**
- `<C-j>` / `<C-k>` - Navigate completion menu
- `<C-space>` - Trigger completion
- `<C-s>` - Save file
- `<C-q>` - Quit Neovim
- `<C-h>` / `<C-j>` / `<C-k>` / `<C-l>` - Navigate windows

### **Visual Mode Mappings**
- `<C-g> p` - AI prompt for selection
- `<C-g> t` - Translate selection
- `<C-g> g` - Grammar correction
- `<C-g> r` - Content refinement
- `<C-g> c` - Code refinement
- `<C-g> k` - Code explanation
- `J` / `K` - Move selected lines up/down
- `<` / `>` - Indent/outdent and reselect

### **Normal Mode Mappings**
- `H` / `L` - Go to start/end of line
- `J` / `K` - Move 5 lines down/up
- `W` / `B` - Move 5 words forward/backward
- `U` - Redo
- `zz` - Jump to next placeholder
- `,.` - Insert placeholder
- `zx` - Clear search highlight
- `<C-R>` - Compile and run current file

## 🤖 AI Integration Features

### **GPT.nvim Commands**
- `:QwenPrompt` - General AI assistance
- `:QwenThinkPrompt` - AI with thinking process
- `:QwenCodePrompt` - Code-specific AI assistance

### **Visual Mode AI Actions**
- `<C-g> p` - Custom prompt for selection
- `<C-g> P` - Custom prompt with thinking
- `<C-g> t` - Translate (EN ↔ CN)
- `<C-g> g` - Grammar correction
- `<C-g> m` - Prompt engineering
- `<C-g> r` - Content refinement (Chinese)
- `<C-g> R` - Academic paper refinement (English)
- `<C-g> c` - Code refinement (Chinese)
- `<C-g> C` - Code refinement with thinking
- `<C-g> k` - Code explanation (Chinese)

## 🐍 Python Development

### **Features**
- **LSP Support**: PyRight for intelligent code completion
- **Debugging**: Vimspector with debugpy integration
- **Formatting**: Auto-formatting with ruff
- **Virtual Environments**: Support for multiple Python environments
- **Testing**: Integrated test runner support

### **Key Commands**
- `<C-R>` - Run Python script in split terminal
- `<Space> j r` - Rename Python symbols
- `<Space> j f` - Format Python code
- `<Space> d l` - Launch Python debugger
- `<Space> T p` - Open Python terminal

## 🌐 Web Development

### **JavaScript/TypeScript**
- **LSP**: CoC tsserver with IntelliSense
- **Formatting**: Prettier integration
- **Linting**: ESLint support
- **Debugging**: Node.js debugging support

### **HTML/CSS**
- **Emmet**: Abbreviation expansion
- **Live Preview**: Markdown and HTML preview
- **Auto-close**: Automatic tag closing

## 📚 LaTeX Support

### **Features**
- **Compilation**: VimTeX integration
- **Live Preview**: PDF preview with SyncTeX
- **Navigation**: TOC and label navigation
- **Syntax**: Enhanced LaTeX syntax highlighting

### **Key Commands**
- `<C-R>` - Compile LaTeX document
- `:VimtexCompile` - Start compilation
- `:VimtexStop` - Stop compilation
- `:VimtexView` - View PDF

## 🔧 Plugin Management

### **vim-plug Commands**
- `:PlugInstall` - Install plugins
- `:PlugUpdate` - Update plugins
- `:PlugClean` - Remove unused plugins
- `:PlugStatus` - Check plugin status

### **CoC Extensions**
- `:CocInstall <extension>` - Install CoC extension
- `:CocUninstall <extension>` - Remove extension
- `:CocList extensions` - List installed extensions
- `:CocUpdate` - Update CoC extensions

## 🎯 Custom Functions

### **Compile & Run (`<C-R>`)**
Automatically detects file type and runs appropriate command:
- **Python**: Runs in split terminal
- **C/C++**: Compiles and executes
- **JavaScript**: Runs with Node.js
- **Go**: Runs with `go run`
- **LaTeX**: Compiles with VimTeX
- **Markdown**: Opens live preview

### **Placeholder System**
- `zz` - Jump to next `<++>` placeholder
- `,.` - Insert `<++>` placeholder
- Used for template filling and rapid editing

## 🎨 Color Schemes

Available themes:
- **Kanagawa** (default)
- **Catppuccin**
- **Tokyo Night**
- **Gruvbox**
- **Dracula**
- **Molokai**

Switch themes by editing `init.vim` and changing the `color` command.

## 🛠️ Terminal Integration

### **Floating Terminals**
- `<F1>` - Toggle terminal
- `<F2>` - Next terminal
- `<F3>` - Previous terminal
- `<F4>` - New terminal

### **Terminal Navigation**
- `<C-h>` / `<C-j>` / `<C-k>` / `<C-l>` - Navigate between terminal and windows
- `<C-n>` - Exit terminal mode

## 📊 Productivity Features

### **Undo Tree**
- `<Space> u` - Toggle undo tree visualization
- Visual undo/redo history with branching support

### **Multiple Cursors**
- `<C-n>` - Add cursor to next match
- `<C-p>` - Remove cursor
- `<C-x>` - Skip match

### **Auto-pairs**
- Automatic bracket and quote pairing
- Smart handling of nested brackets

### **Comments**
- `gcc` - Comment/uncomment line
- `gc` + motion - Comment/uncomment selection
- `gbc` - Comment/uncomment block

## 🐛 Troubleshooting

### **Common Issues**
1. **Plugin installation fails**: Check internet connection and run `:PlugInstall`
2. **LSP not working**: Install language servers with `:CocInstall`
3. **Python path issues**: Edit `_machine_specific.vim`
4. **Copilot not working**: Run `:Copilot setup` and authenticate
5. **Colors look wrong**: Ensure terminal supports true color

### **Health Check**
Run `:checkhealth` to diagnose common issues and get recommendations.

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## 📄 License

This configuration is licensed under the MIT License - see the LICENSE file for details.

## 🙏 Acknowledgments

- **vim-plug** - Plugin manager
- **CoC** - LSP client
- **fzf** - Fuzzy finder
- **vim-airline** - Status line
- **vim-polyglot** - Language support
- **UltiSnips** - Snippet engine
- **VimTeX** - LaTeX support
- **And many more plugin authors!**

---

**Made with ❤️ for efficient development**

For the latest updates and feature requests, please visit the [repository](<your-repo-url>).
