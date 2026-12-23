# Portable login environment — sourced by both .profile and .zprofile
# Must be POSIX sh compliant
# shellcheck shell=sh

# Deduplicated PATH helpers (POSIX sh)
path_prepend() { case ":$PATH:" in *:"$1":*) ;; *) PATH="$1:$PATH" ;; esac }
path_append() { case ":$PATH:" in *:"$1":*) ;; *) PATH="$PATH:$1" ;; esac }

# Common PATH
[ -d "$HOME/.bun/bin" ] && path_prepend "$HOME/.bun/bin"
[ -d "$HOME/.opencode/bin" ] && path_prepend "$HOME/.opencode/bin"
[ -d "$HOME/.pixi/bin" ] && path_prepend "$HOME/.pixi/bin"
[ -d "$HOME/.local/bin" ] && path_prepend "$HOME/.local/bin"
[ -d "$HOME/local/bin" ] && path_prepend "$HOME/local/bin"
[ -d "$HOME/bin" ] && path_prepend "$HOME/bin"
[ -d "$HOME/.lmstudio/bin" ] && path_append "$HOME/.lmstudio/bin"
export PATH

# pnpm
if [ -d "$HOME/.local/share/pnpm" ]; then
	export PNPM_HOME="$HOME/.local/share/pnpm"
	path_prepend "$PNPM_HOME/bin"
	export PATH
fi

# Pager
export PAGER='less'
export LESS='-g -i -M -R -S -w -z-4'
if command -v lesspipe >/dev/null 2>&1; then
	export LESSOPEN="| lesspipe %s"
elif command -v lesspipe.sh >/dev/null 2>&1; then
	export LESSOPEN="| lesspipe.sh %s"
fi

# Editor
if command -v nvim >/dev/null 2>&1; then
	export EDITOR=nvim
	export VISUAL=nvim
else
	export EDITOR=vi
	export VISUAL=vi
fi

# pyenv
if [ -d "$HOME/.pyenv" ]; then
	export PYENV_ROOT="$HOME/.pyenv"
	path_prepend "$PYENV_ROOT/bin"
	command -v pyenv >/dev/null 2>&1 && eval "$(pyenv init --path)"
fi

# cargo
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"

# envman
[ -s "$HOME/.config/envman/load.sh" ] && . "$HOME/.config/envman/load.sh"
