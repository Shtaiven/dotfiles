# Portable tool inits — sourced by both bash and zsh
# shellcheck shell=bash

# Detect current shell once
if [ -n "$ZSH_VERSION" ]; then _shell=zsh; elif [ -n "$BASH_VERSION" ]; then _shell=bash; fi

# Cache helper: run a command once and source the output, re-running if the binary changes.
# Usage: _eval_cached <binary> <cache_key> <cmd [args...]>
_eval_cached() {
	local _bin="$1" _key="$2"; shift 2
	command -v "$_bin" >/dev/null 2>&1 || return
	local _cache="${XDG_CACHE_HOME:-$HOME/.cache}/$_key"
	if [ ! -f "$_cache" ] || [ "$(command -v "$_bin")" -nt "$_cache" ]; then
		mkdir -p "${_cache%/*}"
		"$@" >|"$_cache" 2>/dev/null
	fi
	. "$_cache"
}

# bat as manpager
if command -v bat >/dev/null 2>&1; then
	# shellcheck disable=SC2089,SC2090
	export MANPAGER="sh -c 'col -bx | bat -l man -p'"
	export MANROFFOPT="-c"
elif command -v batcat >/dev/null 2>&1; then
	# shellcheck disable=SC2089,SC2090
	export MANPAGER="sh -c 'col -bx | batcat -l man -p'"
	export MANROFFOPT="-c"
fi

# fd / fzf
if command -v fd >/dev/null 2>&1; then
	export FZF_CTRL_T_COMMAND="fd --hidden --exclude \".git\" . $HOME"
	export FZF_ALT_C_COMMAND="fd -t d --hidden --exclude \".git\" . $HOME"

	_fzf_compgen_path() {
		fd --type f --hidden --follow --exclude .git . "$1"
	}
	_fzf_compgen_dir() {
		fd --type d . "$1"
	}
fi

# fzf shell integration (key bindings + completion fallback)
# Must run before carapace so carapace's complete -D takes precedence when present
if command -v fzf >/dev/null 2>&1; then
	export FZF_DEFAULT_OPTS="--color=16 --border=rounded"
	export FZF_ALT_C_OPTS="--preview 'ls -la {}'"

	# preview for CTRL+T file browsing (images via wezterm imgcat, text via bat)
	if command -v bat >/dev/null 2>&1; then _bat=bat
	elif command -v batcat >/dev/null 2>&1; then _bat=batcat
	else _bat=""; fi

	if command -v wezterm >/dev/null 2>&1 && [ -n "$_bat" ]; then
		# shellcheck disable=SC2089,SC2090
		export FZF_CTRL_T_OPTS="--preview '
			case {} in
				*.png|*.jpg|*.jpeg|*.gif|*.bmp|*.webp|*.svg|*.ico|*.tiff|*.tif)
					wezterm imgcat --width 60 {} 2>/dev/null || $_bat --color=always --plain {} ;;
				*) $_bat --color=always --plain {} ;;
			esac'"
	elif [ -n "$_bat" ]; then
		# shellcheck disable=SC2089,SC2090
		export FZF_CTRL_T_OPTS="--preview '$_bat --color=always --plain {}'"
	fi
	unset _bat

	_eval_cached fzf "fzf_init.$_shell" fzf "--$_shell"
fi

# rgf — interactive ripgrep + fzf with bat preview
if command -v rg >/dev/null 2>&1 && command -v fzf >/dev/null 2>&1; then
	rgf() {
		local _preview
		if command -v bat >/dev/null 2>&1; then
			_preview='bat --color=always --plain --highlight-line {2} {1}'
		elif command -v batcat >/dev/null 2>&1; then
			_preview='batcat --color=always --plain --highlight-line {2} {1}'
		else
			_preview='sed -n {2}p {1}'
		fi
		rg --color=always --line-number --no-heading "${@:-}" |
			fzf --ansi \
				--delimiter=: \
				--preview "$_preview" \
				--preview-window 'up,60%,border-bottom,+{2}+3/3,~3'
	}
fi

# tmux wrapper: restore terminal state after tmux exits
if command -v tmux >/dev/null 2>&1; then
	tmux() {
		command tmux "$@"
		stty sane 2>/dev/null
	}

	# ssht — ssh with tmux config copied to remote (plugins stripped)
	ssht() {
		if [ "$1" = "--help" ] || [ "$1" = "-h" ]; then
			echo "usage: ssht [-h] user@host

SSH into a remote host and attach to (or create) a tmux session using
your local tmux config. TPM plugins are stripped before copying so the
remote does not attempt to bootstrap the plugin manager.

positional arguments:
  user@host     host to connect to

options:
  -h, --help    show this help message and exit"
			return 0
		fi
		if [ -z "$1" ]; then
			echo "usage: ssht [-h] user@host" >&2
			return 1
		fi
		local config hash remote_conf
		# Bail early if host is unreachable
		ssh -o ConnectTimeout=5 "$1" true || return 1
		config=$(sed '/# plugins (TPM)/,$d' "$HOME/.tmux.conf")
		hash=$(printf '%s' "$config" | sha1sum | cut -c1-8)
		remote_conf="/tmp/.tmux-${hash}.conf"
		# shellcheck disable=SC2029
		ssh "$1" "test -f $remote_conf" ||
			printf '%s' "$config" | ssh "$1" "cat > $remote_conf" || return 1
		ssh -t "$1" "tmux -f $remote_conf new-session -A -s main"
	}
fi

# distant-install — install distant on a remote host for distant.nvim
# Usage: distant-install [--online] user@host
distant-install() {
	local online=0 host
	if [ "$1" = "--help" ] || [ "$1" = "-h" ]; then
		echo "usage: distant-install [-h] [--online] user@host

Install the distant server binary on a remote host for use with distant.nvim.
Run once per remote, then use :DistantLaunch user@host from nvim to connect.

By default, detects the remote OS/arch, downloads the correct prebuilt binary
locally, and copies it via scp (the remote needs no internet). Supports x86_64
and aarch64 on Linux and macOS. Use --online to run the official install script
on the remote instead.

positional arguments:
  user@host        host to install on

options:
  -h, --help       show this help message and exit
  --online         run the official install script on the remote (requires
                   internet on remote; supports all architectures)"
		return 0
	fi
	if [ "$1" = "--online" ]; then
		online=1
		shift
	fi
	host="$1"
	if [ -z "$host" ]; then
		echo "usage: distant-install [-h] [--online] user@host" >&2
		return 1
	fi

	if [ "$online" = 1 ]; then
		ssh "$host" "curl -L https://sh.distant.dev | sh"
		return
	fi

	local os arch triple tmpfile
	os=$(ssh "$host" "uname -s") || return 1
	os=$(printf '%s' "$os" | tr '[:upper:]' '[:lower:]')
	arch=$(ssh "$host" "uname -m") || return 1
	case "$arch" in
	x86_64) arch="x86_64" ;;
	aarch64 | arm64) arch="aarch64" ;;
	*)
		echo "distant-install: $arch has no prebuilt binary — try: distant-install --online $host" >&2
		return 1
		;;
	esac
	case "$os" in
	linux) triple="${arch}-unknown-linux-musl" ;;
	darwin) triple="${arch}-apple-darwin" ;;
	*)
		echo "distant-install: unsupported OS: $os — try: distant-install --online $host" >&2
		return 1
		;;
	esac
	tmpfile=$(mktemp)
	curl -fsSL "https://github.com/chipsenkbeil/distant/releases/latest/download/distant-${triple}" -o "$tmpfile" || {
		rm -f "$tmpfile"
		return 1
	}
	local remote_bin
	remote_bin=$(ssh "$host" 'echo $HOME/.local/bin') || { rm -f "$tmpfile"; return 1; }
	# shellcheck disable=SC2029
	ssh "$host" "mkdir -p '$remote_bin'; pkill -f distant 2>/dev/null; rm -f '$remote_bin/distant'" || true
	scp "$tmpfile" "$host:$remote_bin/distant" || { rm -f "$tmpfile"; return 1; }
	rm -f "$tmpfile"
	# shellcheck disable=SC2029
	ssh "$host" "chmod +x '$remote_bin/distant'"
	echo "distant installed on $host ($remote_bin/distant)"
}

# nnn
if command -v nnn >/dev/null 2>&1; then
	export NNN_FIFO="${NNN_FIFO:-/tmp/nnn.fifo}"
	export NNN_PLUG='p:preview-tui'
	alias nnn='nnn -d -e -C'
fi

# yazi: `y` opens it and cds to its last directory on quit (plain `yazi` doesn't)
if command -v yazi >/dev/null 2>&1; then
	y() {
		local tmp cwd
		tmp=$(mktemp -t yazi-cwd.XXXXXX)
		command yazi "$@" --cwd-file="$tmp"
		IFS= read -r -d '' cwd <"$tmp"
		if [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
			builtin cd -- "$cwd" || echo "y: can't cd to $cwd" >&2
		fi
		rm -f -- "$tmp"
	}
fi

# default prompt (ubuntu-style) as fallback before starship
if [ -n "$BASH_VERSION" ]; then
	PS1='\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]\$ '
elif [ -n "$ZSH_VERSION" ]; then
	PS1='%F{green}%B%n@%m%b%f:%F{blue}%B%~%b%f%# '
fi

# starship
_eval_cached starship "starship_init.$_shell" starship init "$_shell"

# zoxide
export _ZO_FZF_OPTS="${_ZO_FZF_OPTS:---select-1 --exit-0 --height=40% --reverse --no-sort} --color=16 --border=rounded"
_eval_cached zoxide "zoxide_init.$_shell" zoxide init "$_shell"

# dots completion
_eval_cached dots "dots_completion.$_shell" dots completion "$_shell"

# carapace
_eval_cached carapace "carapace_init.$_shell" carapace _carapace "$_shell"

# pixi — carapace ships a first-class pixi completer that resolves task, environment
# and package names from the workspace, which pixi's own clap-generated script cannot
# do. So only fall back to pixi's own when carapace is absent: sourcing it costs ~75ms
# per shell (>500KB) for a strictly less capable result.
if ! command -v carapace >/dev/null 2>&1; then
	_eval_cached pixi "pixi_completion.$_shell" pixi completion --shell "$_shell"
fi

unset _shell

# conda
if command -v conda >/dev/null 2>&1; then
	eval "$(conda config --set changeps1 False)"
fi

# nvm (lazy-loaded)
export NVM_DIR="$HOME/.nvm"
if [ -s "$NVM_DIR/nvm.sh" ]; then
	nvm() {
		unset -f nvm node npm npx
		. "$NVM_DIR/nvm.sh"
		nvm "$@"
	}
	node() {
		unset -f nvm node npm npx
		. "$NVM_DIR/nvm.sh"
		node "$@"
	}
	npm() {
		unset -f nvm node npm npx
		. "$NVM_DIR/nvm.sh"
		npm "$@"
	}
	npx() {
		unset -f nvm node npm npx
		. "$NVM_DIR/nvm.sh"
		npx "$@"
	}
	# First Tab on nvm loads nvm too, so version/alias completion works before first use
	if [ -n "$BASH_VERSION" ] && [ -s "$NVM_DIR/bash_completion" ]; then
		_nvm_lazy_complete() {
			if ! command -v nvm_ls >/dev/null 2>&1; then
				unset -f nvm node npm npx
				. "$NVM_DIR/nvm.sh"
			fi
			unset -f _nvm_lazy_complete
			. "$NVM_DIR/bash_completion"
			__nvm "$@"
		}
		complete -o default -F _nvm_lazy_complete nvm
	fi
fi
