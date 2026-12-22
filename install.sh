#!/usr/bin/env bash
# Install these dots on a new machine (CachyOS / Arch), or bring one up to date.
#
#   New machine, nothing cloned yet:
#     curl -fsSLo /tmp/install.sh https://raw.githubusercontent.com/kacper-jablonski-dev/hyprland-qml-dots/main/install.sh
#     bash /tmp/install.sh     (fish has no <(...); piping into bash breaks its questions)
#   From a clone:
#     ./install.sh
#
# Safe to run again: packages use --needed, files that would be replaced are
# backed up first, and chezmoi only touches what differs. Plasma is not touched.
set -euo pipefail

REPO_SSH="git@github.com:kacper-jablonski-dev/hyprland-qml-dots.git"
REPO_HTTPS="https://github.com/kacper-jablonski-dev/hyprland-qml-dots.git"
SRC="$HOME/.local/share/chezmoi"

say()  { printf '\n\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*"; }
ask()  { local a; read -rp "$1 [y/N] " a; [[ $a == [yY]* ]]; }

[[ $EUID -ne 0 ]] || { echo "Run as your user, not root (sudo is asked for when needed)."; exit 1; }
command -v pacman >/dev/null || { echo "This script expects pacman (CachyOS / Arch)."; exit 1; }

# 1. Tools the rest needs
say "Installing git and chezmoi"
sudo pacman -S --needed --noconfirm git chezmoi

# 2. Clone the repo into chezmoi's source dir (SSH if GitHub knows this machine's key)
if [[ -d $SRC/.git ]]; then
    say "Repo already at $SRC"
    if ! chezmoi execute-template '{{ .machine }}' >/dev/null 2>&1; then
        say "No machine type set yet: asking once"
        chezmoi init
    fi
else
    if ssh -T -o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=accept-new git@github.com 2>&1 \
        | grep -q "successfully authenticated"; then
        url=$REPO_SSH
    else
        url=$REPO_HTTPS
        warn "No GitHub SSH key on this machine: cloning over HTTPS (read-only)."
        warn "To push from here later: add a key to GitHub, then"
        warn "  git -C $SRC remote set-url origin $REPO_SSH"
    fi
    say "Cloning $url"
    chezmoi init "$url"      # asks: desktop or laptop (guess: laptop if there is a battery)
fi

machine=$(chezmoi execute-template '{{ .machine }}')
say "Machine type: $machine"

# 3. Packages: common + this machine's list (comments and blank lines skipped)
pkglist() { for f in "$@"; do [[ -f $f ]] && grep -hv '^\s*#' "$f"; done | awk 'NF {print $1}'; }

mapfile -t pkgs < <(pkglist "$SRC/packages/common.txt" "$SRC/packages/$machine.txt")
say "Installing ${#pkgs[@]} packages (already installed ones are skipped)"
sudo pacman -S --needed "${pkgs[@]}"

mapfile -t aur < <(pkglist "$SRC/packages/aur.txt")
if ((${#aur[@]})); then
    if command -v paru >/dev/null; then
        say "AUR packages: ${aur[*]}"
        paru -S --needed "${aur[@]}"
    else
        warn "paru not found; install these yourself: ${aur[*]}"
    fi
fi

# 4. Apply. Existing files that differ from the repo are listed, backed up and
#    only replaced after a yes (on a machine with local edits not yet re-added,
#    answer no and run `chezmoi re-add` first).
mapfile -t differ < <(chezmoi status | awk '{print $NF}' | while read -r rel; do
    [[ -e $HOME/$rel ]] && echo "$rel"; done)
if ((${#differ[@]})); then
    say "These existing files differ from the repo:"
    printf '    ~/%s\n' "${differ[@]}"
    if ask "Replace them with the repo version (a backup is kept)?"; then
        backup="$HOME/.local/state/dots-backup/$(date +%Y%m%d-%H%M%S)"
        for rel in "${differ[@]}"; do
            mkdir -p "$backup/$(dirname "$rel")"
            cp -a "$HOME/$rel" "$backup/$rel"
        done
        say "Backup: $backup"
        chezmoi apply --force
    else
        say "Applying only files that do not exist yet"
        for rel in $(chezmoi status | awk '{print $NF}'); do
            [[ -e $HOME/$rel ]] || chezmoi apply "$HOME/$rel"
        done
    fi
else
    say "Applying the dots"
    chezmoi apply --force
fi

# 5. Things that are not in the repo on purpose
priv="$HOME/.config/quickshell/private.json"
if [[ ! -f $priv ]]; then
    install -Dm600 /dev/stdin "$priv" <<'JSON'
{
  "weather": { "apiKey": "", "city": "", "units": "metric" }
}
JSON
    warn "Created $priv: fill in the OpenWeatherMap key and city for the weather pill."
fi

mkdir -p "$HOME/Pictures/Wallpapers"

if command -v ya >/dev/null && [[ -f $HOME/.config/yazi/package.toml ]]; then
    say "Yazi plugins"
    ya pkg install || warn "ya pkg install failed; run it again later"
fi

if [[ $machine == laptop ]] && ! systemctl is-enabled --quiet bluetooth.service 2>/dev/null; then
    ask "Enable Bluetooth (bluetooth.service)?" && sudo systemctl enable --now bluetooth.service
fi

# Power profiles on the dashboard need the daemon running (KDE uses the same one)
if ! systemctl is-active --quiet power-profiles-daemon.service 2>/dev/null; then
    ask "Enable power profiles (power-profiles-daemon.service)?" && sudo systemctl enable --now power-profiles-daemon.service
fi

say "Done. Next:"
cat <<MSG
  - Log out and pick "Hyprland (uwsm-managed)" in the login screen (Plasma stays as it was).
  - Put wallpapers in ~/Pictures/Wallpapers and choose one with Super+W (sets the colours).
  - Calendar: run 'gcalcli init' once to sign in to Google.
  - Laptop: tune ~/.config/hypr/hosts/laptop.lua (edit it in $SRC, or edit live + 'chezmoi re-add').
  - Later updates from GitHub: 'chezmoi update'; new packages: run this script again.
MSG
