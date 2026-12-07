#!/usr/bin/env bash
set -euo pipefail

dir="${1:-$PWD}"
url="$(git -C "$dir" remote get-url origin 2>/dev/null || true)"

if [[ -z "$url" ]]; then
    if [[ -n "${TMUX:-}" ]]; then
        tmux display-message "No git origin remote found"
    else
        echo "No git origin remote found" >&2
    fi
    exit 0
fi

# Convert SSH / git+ssh URLs to HTTPS and strip trailing .git
if [[ "$url" == ssh://git@* ]]; then
    url="https://${url#ssh://git@}"
elif [[ "$url" == git@*:* ]]; then
    url="${url#git@}"
    url="https://${url/:/\/}"
fi
url="${url%.git}"

case "$(uname -s)" in
    Darwin) open "$url" ;;
    Linux)  xdg-open "$url" >/dev/null 2>&1 & ;;
    *)
        echo "Unsupported OS: $(uname -s)" >&2
        exit 1
        ;;
esac
