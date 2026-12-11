set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fail=0

need() {
	if [ ! -f "$root/$1" ]; then
		echo "::error::missing $1"
		fail=1
	fi
}

has() {
	if ! grep -q -- "$2" "$root/$1" 2> /dev/null; then
		echo "::error::$1 does not contain $2"
		fail=1
	fi
}

for f in SwitchHid SwitchInput SwitchPads SwitchConfig SwitchInputDebug SwitchRuntime; do
	need "source/funkin/backend/nx/$f.hx"
done

need "setup/switch/emulator.json"
need "setup/switch/EDEN.txt"
need "setup/switch_package.sh"
need "setup/switch_verify.sh"

has "source/funkin/backend/nx/SwitchHid.hx" "padInitializeWithMask"
has "source/funkin/backend/nx/SwitchHid.hx" "padUpdate"
has "source/funkin/backend/nx/SwitchHid.hx" "padGetButtons"
has "source/funkin/backend/nx/SwitchInput.hx" "SwitchHid.update"
has "source/funkin/backend/nx/SwitchInput.hx" "rawCheck"
has "source/funkin/backend/nx/SwitchConfig.hx" "inputBackend"
has "setup/switch/emulator.json" "inputBackend"

if grep -n '^[[:space:]]*\(//\|/\*\)' "$root"/source/funkin/backend/nx/Switch*.hx > /dev/null 2>&1; then
	echo "::warning::comments found in the Switch input sources"
fi

if [ "$fail" -ne 0 ]; then
	exit 1
fi

echo "input layer files ok"
