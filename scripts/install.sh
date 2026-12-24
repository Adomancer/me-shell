#!/usr/bin/env bash
# Install me-shell dalam satu baris (Arch / Fedora):
#   curl -fsSL https://raw.githubusercontent.com/Adomancer/me-shell/main/scripts/install.sh | bash
# Dari repo yang sudah di-clone: bash scripts/install.sh
# Semua langkahnya ada di scripts/me-shell (perintah "install").
set -euo pipefail

DATA="${XDG_DATA_HOME:-$HOME/.local/share}/me-shell"

# Bahasa sistem, kecuali me-shell sudah punya setting (aturan lengkapnya di scripts/me-shell)
settings="${XDG_CONFIG_HOME:-$HOME/.config}/me-shell/config.json"
if [ -f "$settings" ]; then
    if grep -q '"language": *"en"' "$settings"; then ui=en; else ui=id; fi
else
    case "${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}" in id* | in_*) ui=id ;; *) ui=en ;; esac
fi
say() { if [ "$ui" = en ]; then echo "  $2"; else echo "  $1"; fi; }

# Dijalankan dari dalam repo: langsung pakai repo itu
here="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || true)"
if [ -n "$here" ] && [ -f "$here/me-shell" ] && [ -f "$here/../shell.qml" ]; then
    exec bash "$here/me-shell" install "$@"
fi

# Lewat curl: clone dulu (butuh git)
if ! command -v git >/dev/null; then
    say "Memasang git dulu..." "Installing git first..."
    if command -v pacman >/dev/null; then
        sudo pacman -S --needed --noconfirm git
    elif command -v dnf >/dev/null; then
        sudo dnf install -y git
    else
        say "Pasang git dulu, lalu jalankan ulang." "Install git first, then run this again." >&2
        exit 1
    fi
fi

say "Mengambil me-shell..." "Getting me-shell..."
if [ -d "$DATA/.git" ]; then
    git -C "$DATA" pull -q --ff-only
else
    git clone -q --depth 1 https://github.com/Adomancer/me-shell "$DATA"
fi

exec bash "$DATA/scripts/me-shell" install "$@"
