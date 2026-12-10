set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
. "$root/setup/ps4/orbis_env.sh"

out="${1:-$root/export/ps4-deps}"
version="5.1.5"
sha256="${LUA_SHA256:-2640fc56a795f29d28ef15e13c34a47e223960b0240e8cb0a82d9b0738695333}"

mkdir -p "$out/lib" "$out/include"
out="$(cd "$out" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

curl -fsSL "https://www.lua.org/ftp/lua-$version.tar.gz" -o "$work/lua.tar.gz"
echo "$sha256  $work/lua.tar.gz" | sha256sum -c -
tar -xzf "$work/lua.tar.gz" -C "$work"

src="$work/lua-$version/src"
mkdir -p "$work/obj"

for name in lapi lcode ldebug ldo ldump lfunc lgc llex lmem lobject lopcodes lparser lstate lstring ltable ltm lundump lvm lzio lauxlib lbaselib ldblib liolib lmathlib loslib ltablib lstrlib loadlib linit; do
	$ORBIS_CC $ORBIS_CFLAGS -O2 -w -c "$src/$name.c" -o "$work/obj/$name.o"
done

rm -f "$out/lib/liblua5.1.a"
$ORBIS_AR rcs "$out/lib/liblua5.1.a" "$work/obj"/*.o

cp "$src/lua.h" "$src/luaconf.h" "$src/lualib.h" "$src/lauxlib.h" "$work/lua-$version/etc/lua.hpp" "$out/include/"

echo "liblua5.1.a written to $out/lib"

if [ -n "${GITHUB_ENV:-}" ]; then
	echo "ORBIS_DEPS=$out" >> "$GITHUB_ENV"
fi
