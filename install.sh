#!/bin/bash

# ============================================
# Dotfiles Installation Script
# ============================================

set -e

DOTFILES_DIR="$HOME/dotfiles"
CONFIG_DIR="$HOME/.config"
LOCAL_BIN_DIR="$HOME/.local/bin"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_status() { echo -e "${BLUE}[INFO]${NC} $1"; }
print_success() { echo -e "${GREEN}[OK]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[WARN]${NC} $1"; }
print_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# ============================================
# 1. Install packages (shadow CLI/Wayland/docs tools, no GUI user apps)
# ============================================
install_packages() {
    print_status "Installing shadow CLI, Wayland & agent tools..."

    # Detect package manager
    if command -v apt &> /dev/null; then
        PKG_MANAGER="apt"
        sudo apt update
        INSTALL_CMD="sudo apt install -y"
    elif command -v dnf &> /dev/null; then
        PKG_MANAGER="dnf"
        INSTALL_CMD="sudo dnf install -y"
    elif command -v pacman &> /dev/null; then
        PKG_MANAGER="pacman"
        INSTALL_CMD="sudo pacman -S --noconfirm --needed"
    else
        print_error "Package manager not supported"
        exit 1
    fi

    print_status "Detected package manager: $PKG_MANAGER"

    # Core shell, Neovim & dev plumbing (invisible dependencies)
    CORE_PACKAGES=(
        zsh
        neovim
        tmux
        btop
        bat
        eza          # ls aliases in .zshrc
        fd-find      # used by rofi-files (Arch: fd)
        fzf
        ripgrep
        zoxide
        tree         # used by FZF_ALT_C_OPTS in .zshrc
        jq
        stow
        git
        gh           # GitHub CLI (Arch: github-cli)
        curl
        wget
        unzip
        gcc          # needed by Neovim/Treesitter parsers
        make
        keychain     # SSH/GPG agent helper
        yazi
        direnv       # per-directory env isolation (AWS_PROFILE / Odoo / PG)
        postgresql   # psql client (apt: postgresql-client)
    )

    # Wayland / Sway & script plumbing (excludes obvious GUI apps like Discord/Spotify/Zathura)
    WAYLAND_PACKAGES=(
        sway
        waybar
        rofi
        dunst
        grim         # Wayland screenshots
        slurp        # Wayland region selection
        swappy       # screenshot annotation editor
        imv          # used by screenshot-freeze to freeze screen
        wl-clipboard # wl-copy / wl-paste
        libnotify    # notify-send used by sway & scripts
        playerctl
        pavucontrol
        swayidle
        swaylock
    )

    # Document compilation & visual inspection tools for agents
    DOCS_PACKAGES=(
        poppler-utils # pdftoppm, pdfinfo (PDF -> PNG inspection for agents)
        pandoc-cli    # document conversion (apt/pacman: pandoc)
        d2            # .d2 -> .svg/.png diagram compiler
        uv            # fast Python tool/env manager
    )

    PACKAGES=("${CORE_PACKAGES[@]}" "${WAYLAND_PACKAGES[@]}" "${DOCS_PACKAGES[@]}")

    # Map package names that differ outside Fedora
    resolve_pkg_name() {
        local pkg="$1"
        if [ "$PKG_MANAGER" = "pacman" ]; then
            case "$pkg" in
                fd-find) echo "fd" ;;
                pandoc-cli) echo "pandoc" ;;
                gh) echo "github-cli" ;;
                poppler-utils) echo "poppler" ;;
                *) echo "$pkg" ;;
            esac
        elif [ "$PKG_MANAGER" = "apt" ]; then
            case "$pkg" in
                pandoc-cli) echo "pandoc" ;;
                postgresql) echo "postgresql-client" ;;
                *) echo "$pkg" ;;
            esac
        else
            echo "$pkg"
        fi
    }

    for raw_pkg in "${PACKAGES[@]}"; do
        pkg=$(resolve_pkg_name "$raw_pkg")
        print_status "Installing $pkg..."
        $INSTALL_CMD "$pkg" &> /dev/null || print_warning "Failed to install $pkg (may need manual install)"
    done

    print_success "Repo packages processed"
}

# ============================================
# 2. Install standalone shadow binaries (not in Fedora base repos)
# ============================================
install_standalone_tools() {
    mkdir -p "$LOCAL_BIN_DIR"
    export PATH="$LOCAL_BIN_DIR:/usr/local/bin:$PATH"

    # Starship prompt (used in .zshrc)
    if ! command -v starship &> /dev/null; then
        print_status "Installing starship..."
        curl -sS https://starship.rs/install.sh | sh -s -- -y || print_warning "Failed to install starship"
    else
        print_success "starship already installed"
    fi

    # uv fallback (if distro repo didn't provide it)
    if ! command -v uv &> /dev/null; then
        print_status "Installing uv..."
        curl -LsSf https://astral.sh/uv/install.sh | sh || print_warning "Failed to install uv"
    else
        print_success "uv already installed"
    fi

    # Tectonic LaTeX engine (used by agents to compile .tex -> .pdf)
    if ! command -v tectonic &> /dev/null; then
        print_status "Installing tectonic..."
        tmp_dir=$(mktemp -d)
        if (cd "$tmp_dir" && curl --proto '=https' --tlsv1.2 -fsSL https://drop-sh.fullyjustified.net | sh); then
            mv "$tmp_dir/tectonic" "$LOCAL_BIN_DIR/tectonic"
            chmod +x "$LOCAL_BIN_DIR/tectonic"
            print_success "tectonic installed in $LOCAL_BIN_DIR"
        else
            print_warning "Failed to install tectonic"
        fi
        rm -rf "$tmp_dir"
    else
        print_success "tectonic already installed"
    fi

    # Typst compiler (x86_64 Linux static binary)
    if ! command -v typst &> /dev/null; then
        print_status "Installing typst..."
        if [ "$(uname -m)" = "x86_64" ]; then
            tmp_dir=$(mktemp -d)
            if curl -fsSL "https://github.com/typst/typst/releases/latest/download/typst-x86_64-unknown-linux-musl.tar.xz" -o "$tmp_dir/typst.tar.xz" \
                && tar -xf "$tmp_dir/typst.tar.xz" -C "$tmp_dir"; then
                mv "$tmp_dir"/typst-x86_64-unknown-linux-musl/typst "$LOCAL_BIN_DIR/typst"
                chmod +x "$LOCAL_BIN_DIR/typst"
                print_success "typst installed in $LOCAL_BIN_DIR"
            else
                print_warning "Failed to install typst"
            fi
            rm -rf "$tmp_dir"
        else
            print_warning "Typst auto-install only configured for x86_64; install manually for $(uname -m)"
        fi
    else
        print_success "typst already installed"
    fi

    # pgcli (lightweight PostgreSQL CLI with autocompletion for Odoo 19)
    if ! command -v pgcli &> /dev/null && command -v uv &> /dev/null; then
        print_status "Installing pgcli via uv..."
        uv tool install pgcli || print_warning "Failed to install pgcli"
    elif command -v pgcli &> /dev/null; then
        print_success "pgcli already installed"
    fi
}

# ============================================
# 3. Install Oh My Zsh
# ============================================
install_oh_my_zsh() {
    if [ ! -d "$HOME/.oh-my-zsh" ]; then
        print_status "Installing Oh My Zsh..."
        sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
        print_success "Oh My Zsh installed"
    else
        print_warning "Oh My Zsh already installed"
    fi
}

# ============================================
# 4. Install Zsh plugins
# ============================================
install_zsh_plugins() {
    ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"

    # zsh-autosuggestions
    if [ ! -d "$ZSH_CUSTOM/plugins/zsh-autosuggestions" ]; then
        print_status "Installing zsh-autosuggestions..."
        git clone https://github.com/zsh-users/zsh-autosuggestions "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
    fi

    # zsh-syntax-highlighting
    if [ ! -d "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting" ]; then
        print_status "Installing zsh-syntax-highlighting..."
        git clone https://github.com/zsh-users/zsh-syntax-highlighting "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"
    fi

    print_success "Zsh plugins installed"
}

# ============================================
# 5. Install Ghostty (manual - not in base repos)
# ============================================
install_ghostty() {
    if ! command -v ghostty &> /dev/null; then
        print_warning "Ghostty not found. Install manually from: https://ghostty.org"
    else
        print_success "Ghostty already installed"
    fi
}

# ============================================
# 6. Create symlinks
# ============================================
create_symlinks() {
    print_status "Creating symlinks..."

    mkdir -p "$CONFIG_DIR" "$LOCAL_BIN_DIR"

    # Function to safely create symlink (idempotent)
    link_config() {
        local src="$1"
        local dest="$2"

        if [ -L "$dest" ] && [ "$(readlink -f "$dest")" = "$(readlink -f "$src")" ]; then
            print_success "Already linked: $dest -> $src"
            return
        fi

        if [ -e "$dest" ] || [ -L "$dest" ]; then
            print_warning "Backing up existing: $dest -> ${dest}.backup"
            mv "$dest" "${dest}.backup"
        fi

        ln -s "$src" "$dest"
        print_success "Linked: $dest -> $src"
    }

    # Zsh
    if [ -f "$DOTFILES_DIR/zsh/.zshrc" ]; then
        link_config "$DOTFILES_DIR/zsh/.zshrc" "$HOME/.zshrc"
    fi

    # Git config (goes in home)
    if [ -f "$DOTFILES_DIR/git/.gitconfig" ]; then
        link_config "$DOTFILES_DIR/git/.gitconfig" "$HOME/.gitconfig"
    fi

    # Configs with .config/<app> structure
    [ -d "$DOTFILES_DIR/nvim/.config/nvim" ] && link_config "$DOTFILES_DIR/nvim/.config/nvim" "$CONFIG_DIR/nvim"
    [ -d "$DOTFILES_DIR/ghostty/.config/ghostty" ] && link_config "$DOTFILES_DIR/ghostty/.config/ghostty" "$CONFIG_DIR/ghostty"
    [ -d "$DOTFILES_DIR/bat/.config/bat" ] && link_config "$DOTFILES_DIR/bat/.config/bat" "$CONFIG_DIR/bat"
    [ -d "$DOTFILES_DIR/btop/.config/btop" ] && link_config "$DOTFILES_DIR/btop/.config/btop" "$CONFIG_DIR/btop"
    [ -d "$DOTFILES_DIR/tmux/.config/tmux" ] && link_config "$DOTFILES_DIR/tmux/.config/tmux" "$CONFIG_DIR/tmux"
    [ -f "$DOTFILES_DIR/starship/.config/starship.toml" ] && link_config "$DOTFILES_DIR/starship/.config/starship.toml" "$CONFIG_DIR/starship.toml"
    [ -d "$DOTFILES_DIR/sway/.config/sway" ] && link_config "$DOTFILES_DIR/sway/.config/sway" "$CONFIG_DIR/sway"
    [ -d "$DOTFILES_DIR/waybar/.config/waybar" ] && link_config "$DOTFILES_DIR/waybar/.config/waybar" "$CONFIG_DIR/waybar"
    [ -d "$DOTFILES_DIR/dunst/.config/dunst" ] && link_config "$DOTFILES_DIR/dunst/.config/dunst" "$CONFIG_DIR/dunst"
    [ -d "$DOTFILES_DIR/mpd/.config/mpd" ] && link_config "$DOTFILES_DIR/mpd/.config/mpd" "$CONFIG_DIR/mpd"
    [ -d "$DOTFILES_DIR/rmpc/.config/rmpc" ] && link_config "$DOTFILES_DIR/rmpc/.config/rmpc" "$CONFIG_DIR/rmpc"
    [ -d "$DOTFILES_DIR/rofi/.config/rofi" ] && link_config "$DOTFILES_DIR/rofi/.config/rofi" "$CONFIG_DIR/rofi"
    [ -d "$DOTFILES_DIR/yazi/.config/yazi" ] && link_config "$DOTFILES_DIR/yazi/.config/yazi" "$CONFIG_DIR/yazi"
    [ -d "$DOTFILES_DIR/zathura/.config/zathura" ] && link_config "$DOTFILES_DIR/zathura/.config/zathura" "$CONFIG_DIR/zathura"

    # Custom scripts in ~/.local/bin
    if [ -d "$DOTFILES_DIR/scripts/.local/bin" ]; then
        for script in "$DOTFILES_DIR/scripts/.local/bin/"*; do
            [ -f "$script" ] || continue
            chmod +x "$script"
            link_config "$script" "$LOCAL_BIN_DIR/$(basename "$script")"
        done
    fi

    # Flat configs (direct folder in dotfiles)
    [ -d "$DOTFILES_DIR/i3" ] && link_config "$DOTFILES_DIR/i3" "$CONFIG_DIR/i3"
    [ -d "$DOTFILES_DIR/polybar" ] && link_config "$DOTFILES_DIR/polybar" "$CONFIG_DIR/polybar"
    [ -d "$DOTFILES_DIR/picom" ] && link_config "$DOTFILES_DIR/picom" "$CONFIG_DIR/picom"

    print_success "All symlinks created"
}

# ============================================
# 7. Set Zsh as default shell
# ============================================
set_default_shell() {
    if [ "$SHELL" != "$(which zsh)" ]; then
        print_status "Setting Zsh as default shell..."
        chsh -s "$(which zsh)"
        print_success "Zsh set as default shell (restart terminal to apply)"
    else
        print_success "Zsh is already the default shell"
    fi
}

# ============================================
# Main
# ============================================
main() {
    echo ""
    echo "╔════════════════════════════════════════╗"
    echo "║       Dotfiles Installation Script     ║"
    echo "╚════════════════════════════════════════╝"
    echo ""

    # Check if dotfiles dir exists
    if [ ! -d "$DOTFILES_DIR" ]; then
        print_error "Dotfiles directory not found at $DOTFILES_DIR"
        exit 1
    fi

    install_packages
    install_standalone_tools
    install_oh_my_zsh
    install_zsh_plugins
    install_ghostty
    create_symlinks
    set_default_shell

    echo ""
    print_success "Installation complete! 🎉"
    echo ""
    echo "Next steps:"
    echo "  1. Restart your terminal"
    echo "  2. Run 'nvim' and let Lazy.nvim install plugins"
    echo "  3. Install Ghostty / GUI apps (Zen, Zathura, Discord, Spotify) manually if needed"
    echo ""
}

# Run with confirmation
echo "This will install shadow CLI/Wayland tools and create symlinks."
echo "Existing configs will be backed up with .backup extension."
read -p "Continue? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    main
else
    echo "Aborted."
fi
