#!/usr/bin/env bash
set -e

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

SKIP=(".git" "install.sh")

linked_count=0
skipped_dir_count=0
skipped_other_count=0
skipped_dirs=()

log() { echo "[dotfiles] $*"; }

is_skipped() {
    local name="$1"
    for s in "${SKIP[@]}"; do
        [[ "$name" == "$s" ]] && return 0
    done
    return 1
}

link() {
    local src="$1"
    local dest="$2"

    if [[ -L "$dest" ]]; then
        log "replacing symlink: $dest"
        rm -f "$dest"
    elif [[ -e "$dest" ]]; then
        if [[ -d "$dest" ]]; then
            log "skipping real directory: $dest"
            ((skipped_dir_count += 1))
            skipped_dirs+=("$dest")
            return
        fi
        log "removing file: $dest"
        rm -f "$dest"
    fi

    mkdir -p "$(dirname "$dest")"
    ln -s "$src" "$dest"
    ((linked_count += 1))
    log "linked $dest -> $src"
}

# .zshrc -> ~/
if [[ -f "$DOTFILES_DIR/.zshrc" ]]; then
    link "$DOTFILES_DIR/.zshrc" "$HOME/.zshrc"
fi

# .config/*
if [[ -d "$DOTFILES_DIR/.config" ]]; then
    for item in "$DOTFILES_DIR/.config"/*; do
        [[ -e "$item" ]] || continue

        name="$(basename "$item")"

        if [[ -d "$item" ]]; then
            link "$item" "$HOME/.config/$name"
        else
            log "skipping non-directory config item: $item"
            ((skipped_other_count += 1))
        fi
    done
fi

# root-level dotfiles
for item in "$DOTFILES_DIR"/.[!.]* "$DOTFILES_DIR"/*; do
    [[ -e "$item" ]] || continue

    name="$(basename "$item")"

    is_skipped "$name" && continue
    [[ "$name" == ".config" || "$name" == ".zshrc" ]] && continue

    link "$item" "$HOME/$name"
done

# OS-specific ghostty config
ghostty_dir="$DOTFILES_DIR/.config/ghostty"
if [[ -d "$ghostty_dir" ]]; then
    case "$(uname -s)" in
        Darwin) link "$ghostty_dir/macos.conf" "$ghostty_dir/os.conf" ;;
        Linux)  link "$ghostty_dir/linux.conf" "$ghostty_dir/os.conf" ;;
    esac
fi

log "--- overview ---"
log "symlinks created: $linked_count"
log "skipped (existing directory): $skipped_dir_count"
if (( skipped_dir_count > 0 )); then
    for d in "${skipped_dirs[@]}"; do
        log "  - $d"
    done
fi
if (( skipped_other_count > 0 )); then
    log "skipped (non-directory in .config): $skipped_other_count"
fi
log "done"
