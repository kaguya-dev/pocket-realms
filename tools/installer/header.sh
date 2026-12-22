#!/bin/sh
# Pocket Realms installer for Arch and other 64-bit Linux PCs. The game is packed inside this file.
#   sh PocketRealms-install.sh              install or update, just for you (no root needed)
#   sh PocketRealms-install.sh --uninstall  remove it
set -eu
VERSION=@VERSION@
GODOT_SHA512=3b56f9fe8f0ea24c9af9ed820d6f7897664aef4aa0fba5fa8cfc2ed6022782bba1a7a1ca69b940e680b0e942b3e154c651db1609c9eb9c96f31f2fad8352193b
GODOT_URL=${GODOT_URL:-https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip}
DATA=${XDG_DATA_HOME:-$HOME/.local/share}
DIR=$DATA/pocket-realms
APP=$DATA/applications/pocket-realms.desktop
BIN=$HOME/.local/bin/pocket-realms
ENGINE=godot-4.8

say() { printf '\033[1;33m>\033[0m %s\n' "$1"; }
die() { printf '\033[1;31mError:\033[0m %s\n' "$1" >&2; exit 1; }
ask() { # yes/no question; "no" when nobody is there to answer
	[ -t 0 ] || return 1
	printf '\033[1;36m?\033[0m %s [y/N] ' "$1"; read -r reply
	case $reply in [yYsS]*) return 0 ;; *) return 1 ;; esac
}

if [ "${1:-}" = "--uninstall" ]; then
	rm -f "$APP" "$BIN" "$DIR/$ENGINE" "$DIR/PocketRealms.pck" "$DIR/icon.png"
	rm -rf "$DIR/licenses"
	rmdir "$DIR" 2>/dev/null || true
	say "Pocket Realms was removed."
	exit 0
fi

[ "$(id -u)" != 0 ] || die "Run this as your normal user, without sudo."
[ "$(uname -sm)" = "Linux x86_64" ] || die "This needs 64-bit Linux on an Intel or AMD processor."
command -v curl >/dev/null || die "curl is missing. Install it with: sudo pacman -S curl"

TMP=$(mktemp -d)
trap 'rm -rf "${TMP:?}"' EXIT
mkdir -p "$DIR" "$(dirname "$APP")" "$(dirname "$BIN")"

say "Installing Pocket Realms $VERSION"
START=$(awk '/^__GAME__$/ { print NR + 1; exit }' "$0")
tail -n +"$START" "$0" | tar -xz -C "$TMP" || die "This file is damaged. Download it again."

if [ ! -x "$DIR/$ENGINE" ]; then
	say "Downloading the Godot engine (65 MB, only the first time)"
	curl -fL --progress-bar -o "$TMP/godot.zip" "$GODOT_URL" || die "Download failed. Check your internet and run this again."
	echo "$GODOT_SHA512  $TMP/godot.zip" | sha512sum -c --quiet - || die "The Godot download doesn't match its official checksum. Nothing was installed."
	mkdir "$TMP/godot"
	if command -v bsdtar >/dev/null; then bsdtar -xf "$TMP/godot.zip" -C "$TMP/godot"
	elif command -v python3 >/dev/null; then python3 -I -m zipfile -e "$TMP/godot.zip" "$TMP/godot"
	else die "Install libarchive or python first."; fi
	chmod +x "$TMP/godot/Godot_v4.8-stable_linux.x86_64"
	mv "$TMP/godot/Godot_v4.8-stable_linux.x86_64" "$DIR/$ENGINE"
fi

cp "$TMP/PocketRealms.pck" "$DIR/PocketRealms.pck.new"
mv "$DIR/PocketRealms.pck.new" "$DIR/PocketRealms.pck"
cp "$TMP/icon.png" "$DIR/icon.png"
rm -rf "$DIR/licenses"
cp -r "$TMP/licenses" "$DIR/licenses"

cat > "$BIN" <<S
#!/bin/sh
exec "$DIR/$ENGINE" --main-pack "$DIR/PocketRealms.pck" "\$@"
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
