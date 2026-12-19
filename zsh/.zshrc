# ============================================
# PATH Configuration
# ============================================
export PATH=$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH
export PATH=$PATH:/usr/local/go/bin:$HOME/go/bin

# ============================================
# History Configuration
# ============================================
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000

# History options
setopt SHARE_HISTORY          # Share history between all sessions
setopt HIST_EXPIRE_DUPS_FIRST # Expire duplicate entries first
setopt HIST_IGNORE_DUPS       # Don't record duplicates
setopt HIST_IGNORE_ALL_DUPS   # Delete old duplicate entry
setopt HIST_FIND_NO_DUPS      # Don't display duplicates when searching
setopt HIST_IGNORE_SPACE      # Don't record entries starting with space
setopt HIST_SAVE_NO_DUPS      # Don't write duplicates to history file
setopt HIST_REDUCE_BLANKS     # Remove extra blanks from commands
setopt HIST_VERIFY            # Show command before executing from history
setopt INC_APPEND_HISTORY     # Add commands immediately (not at shell exit)

# ============================================
# Oh My Zsh Configuration
# ============================================
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME=""  # Disabled - using Starship

# Plugins
plugins=(
    git
    zsh-autosuggestions
    zsh-syntax-highlighting
)

source $ZSH/oh-my-zsh.sh

# ============================================
# General Options
# ============================================
setopt AUTO_CD              # cd by typing directory name
setopt CORRECT              # Spell correction for commands
setopt INTERACTIVE_COMMENTS # Allow comments in interactive shell
setopt NO_BEEP              # No beep on error

# ============================================
# Editor
# ============================================
export EDITOR='nvim'
export VISUAL='nvim'
export BROWSER='flatpak run app.zen_browser.zen'

# ============================================
# FZF and Zoxide
# ============================================
source <(fzf --zsh)
export FZF_DEFAULT_OPTS="--height 40% --layout=reverse --border"
export FZF_CTRL_T_OPTS="--preview 'bat --style=numbers --color=always --line-range :500 {} 2>/dev/null || cat {} 2>/dev/null'"
export FZF_ALT_C_OPTS="--preview 'tree -C {} 2>/dev/null | head -100'"
eval "$(zoxide init zsh)"

# ============================================
# Aliases
# ============================================
alias y="yazi"
alias pdf="zathura"
alias v="nvim"
alias lvim="NVIM_APPNAME=nvim-lazyvim nvim"
alias zen="flatpak run app.zen_browser.zen"

# ls improvements (if eza is installed)
if command -v eza &> /dev/null; then
    alias ls="eza --icons"
    alias ll="eza -la --icons"
    alias la="eza -a --icons"
    alias lt="eza --tree --level=2 --icons"
fi

# ============================================
# Functions
# ============================================
# Open man pages in Neovim
vman() {
    nvim -c "Man $*" -c "only"
}

# Interactive AWS Glue job log viewer (fzf + CloudWatch Logs tail)
# Uso: glue-logs [error|out|/grupo/custom]
glue-logs() {
    local mode="${1:-error}"
    local log_group
    case "$mode" in
        error) log_group="/aws-glue/jobs/error" ;;
        out|output) log_group="/aws-glue/jobs/output" ;;
        *) log_group="$mode" ;;
    esac

    local job run_line run_id
    job=$(aws glue get-jobs --query 'Jobs[].Name' --output text \
        | tr '\t' '\n' | sort \
        | fzf --prompt="Glue Job: ") || return 0
    [[ -n "$job" ]] || return 0

    run_line=$(aws glue get-job-runs --job-name "$job" --max-results 15 \
        --query 'JobRuns[].[StartedOn,JobRunState,Id]' --output text \
        | fzf --prompt="Run ($job): ") || return 0
    [[ -n "$run_line" ]] || return 0

    run_id=$(echo "$run_line" | awk '{print $NF}')
    echo "Streaming $log_group (prefix: $run_id)..."
    aws logs tail "$log_group" --log-stream-name-prefix "$run_id" --since 24h --follow
}

# direnv (aislamiento automático de AWS_PROFILE / Odoo / PostgreSQL por carpeta)
if command -v direnv &> /dev/null; then
    eval "$(direnv hook zsh)"
fi

# ============================================
# SDKMAN (must be at the end)
# ============================================
export SDKMAN_DIR="$HOME/.sdkman"
[[ -s "$HOME/.sdkman/bin/sdkman-init.sh" ]] && source "$HOME/.sdkman/bin/sdkman-init.sh"

# ============================================
# Starship Prompt (must be last)
# ============================================
eval "$(starship init zsh)"

# opencode
export PATH="$HOME/.opencode/bin:$PATH"

# Antigravity CLI
export PATH="$HOME/.local/bin:$PATH"

# Inicializar dircolors y personalizar carpetas con permisos especiales
eval "$(dircolors -b 2>/dev/null)"
# Pastilla gris carbón (#282828) usando el color nativo de directorio de cada tema (01;34)
export LS_COLORS="$LS_COLORS:ow=01;34;48;2;40;40;40:"


# Added by Antigravity CLI installer
export PATH="/home/pineda/.local/bin:$PATH"
