set -euo pipefail

if [ "$#" -lt 3 ]; then
	echo "usage: bash setup/switch_package.sh bin_dir app_name out_dir" >&2
	exit 2
fi

bin="$1"
app="$2"
out="$3"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
nro="$(find "$bin" -maxdepth 1 -name '*.nro' | sort | sed -n '1p')"

if [ -z "$nro" ]; then
	echo "::error::no .nro in $bin"
	exit 1
fi

mkdir -p "$out"
out="$(cd "$out" && pwd)"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT

pack() {
	local name="$1"
	local config="$2"
	local readme="$3"
	local data="$stage/$name/switch/$app"

	mkdir -p "$data/mods" "$data/saves" "$data/crash" "$data/logs" "$data/shaderCrashes"
	cp "$nro" "$data/$app.nro"

	if [ -n "$config" ] && [ -f "$config" ]; then
		cp "$config" "$data/switch_config.json"
	fi

	if [ -n "$readme" ] && [ -f "$readme" ]; then
		cp "$readme" "$stage/$name/README-EDEN.txt"
	fi

	(cd "$stage/$name" && zip -qr "$out/$name.zip" .)
}

pack "$app-switch" "" ""
pack "$app-switch-emulator" "$root/setup/switch/emulator.json" "$root/setup/switch/EDEN.txt"

echo "packages written to $out"
