#!/bin/sh
# Pocket Realms installer for Arch and other 64-bit Linux PCs. The game is packed inside this file.
#   sh PocketRealms-*-install.sh              install or update, just for you (no root needed)
#   sh PocketRealms-*-install.sh --uninstall  remove it. Your characters are kept
set -eu
VERSION=@VERSION@
DATA=${XDG_DATA_HOME:-$HOME/.local/share}
DIR=$DATA/pocket-realms
APP=$DATA/applications/pocket-realms.desktop
BIN=$HOME/.local/bin/pocket-realms
GAME=$DIR/PocketRealms.x86_64

say() { printf '\033[1;33m>\033[0m %s\n' "$1"; }
die() { printf '\033[1;31mError:\033[0m %s\n' "$1" >&2; exit 1; }
ask() { # yes/no question; "no" when nobody is there to answer
	[ -t 0 ] || return 1
	printf '\033[1;36m?\033[0m %s [y/N] ' "$1"; read -r reply
	case $reply in [yYsS]*) return 0 ;; *) return 1 ;; esac
}

if [ "${1:-}" = "--uninstall" ]; then
	rm -f "$APP" "$BIN" "$GAME" "$DIR/godot-4.8" "$DIR/PocketRealms.pck" "$DIR/icon.png"
	rm -rf "$DIR/licenses"
	rmdir "$DIR" 2>/dev/null || true
	say "Pocket Realms was removed. Your characters are still saved, in case you come back."
	exit 0
fi

[ "$(id -u)" != 0 ] || die "Run this as your normal user, without sudo."
[ "$(uname -sm)" = "Linux x86_64" ] || die "This needs 64-bit Linux on an Intel or AMD processor."
command -v xz >/dev/null || die "xz is missing. Install it with: sudo pacman -S xz"

TMP=$(mktemp -d)
trap 'rm -rf "${TMP:?}"' EXIT
mkdir -p "$DIR" "$(dirname "$APP")" "$(dirname "$BIN")"

say "Installing Pocket Realms $VERSION"
START=$(awk '/^__GAME__$/ { print NR + 1; exit }' "$0")
tail -n +"$START" "$0" | tar -xJ -C "$TMP" || die "This file is damaged. Download it again."

chmod +x "$TMP/PocketRealms.x86_64"
cp "$TMP/PocketRealms.x86_64" "$GAME.new"
mv "$GAME.new" "$GAME"
cp "$TMP/icon.png" "$DIR/icon.png"
rm -f "$DIR/godot-4.8" "$DIR/PocketRealms.pck"      # left by the installer of 0.3.0 and older
rm -rf "$DIR/licenses"
cp -r "$TMP/licenses" "$DIR/licenses"

cat > "$BIN" <<S
#!/bin/sh
exec "$GAME" "\$@"
S
chmod +x "$BIN"
cat > "$APP" <<S
[Desktop Entry]
Type=Application
Name=Pocket Realms
Comment=Co-op adventure for friends on the same network
Exec="$BIN"
Icon=$DIR/icon.png
Categories=Game;
Terminal=false
S

# Graphics: the game wants Vulkan and falls back to OpenGL without it.
if [ -z "$(ls /usr/share/vulkan/icd.d /etc/vulkan/icd.d 2>/dev/null | grep json || true)" ] && command -v pacman >/dev/null; then
	PKGS=vulkan-icd-loader
	for vendor in /sys/class/drm/card*/device/vendor; do
		case $(cat "$vendor" 2>/dev/null) in
			0x1002) PKGS="$PKGS vulkan-radeon" ;;
			0x8086) PKGS="$PKGS vulkan-intel" ;;
			0x10de) say "NVIDIA card found: make sure the nvidia-utils package is installed." ;;
		esac
	done
	if ask "No Vulkan graphics driver found. Install $PKGS now?"; then
		# shellcheck disable=SC2086
		sudo pacman -S --needed $PKGS || say "That didn't work. The game may still run, only slower."
	fi
fi

# Only the player who hosts needs open ports, and only for the home network.
if command -v ufw >/dev/null && systemctl is-active --quiet ufw 2>/dev/null; then
	DEV=$(ip -4 route show default | awk '{ for (i = 1; i < NF; i++) if ($i == "dev") { print $(i + 1); exit } }')
	NET=$(ip -4 route show dev "$DEV" scope link 2>/dev/null | awk '$1 ~ /\// { print $1; exit }')
	if [ -n "$NET" ] && ask "Your firewall blocks friends from joining games you host. Allow them from your home network ($NET)?"; then
		sudo ufw allow from "$NET" to any port 24565:24566 proto udp || say "The firewall wasn't changed."
	fi
fi

say "Done! Open Pocket Realms from your app menu, or run: $BIN"
exit 0
__GAME__
