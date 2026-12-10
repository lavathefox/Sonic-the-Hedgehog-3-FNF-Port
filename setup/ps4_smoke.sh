set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
. "$root/setup/ps4/orbis_env.sh"

out="${1:-$root/export/ps4-smoke}"
mkdir -p "$out"
out="$(cd "$out" && pwd)"

$ORBIS_CXX $ORBIS_CXXFLAGS -c "$root/setup/ps4/smoke/main.cpp" -o "$out/main.o"
$ORBIS_LD $ORBIS_LDFLAGS "$ORBIS_CRT" "$out/main.o" $ORBIS_LIBS -o "$out/smoke.elf"

orbis_fself -in="$out/smoke.elf" -out="$out/smoke.oelf" --eboot "$out/eboot.bin" $ORBIS_FSELF_EXTRA

PS4_MIN_BYTES=1024 bash "$root/setup/ps4_verify.sh" "$out/eboot.bin"

echo "smoke test passed: $out/eboot.bin"
