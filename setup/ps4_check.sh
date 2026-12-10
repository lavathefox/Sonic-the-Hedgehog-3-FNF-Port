set -euo pipefail

if [ ! -d source ] || [ ! -f project.xml ]; then
	echo "Run from the repository root (source/ and project.xml not found)." >&2
	exit 1
fi

fail=0

err() {
	echo "::error::$1"
	fail=$((fail + 1))
}

. ps4/ps4_config.env

if ! [[ "$PS4_TITLE_ID" =~ ^[A-Z]{4}[0-9]{5}$ ]]; then
	err "PS4_TITLE_ID '$PS4_TITLE_ID' must be 4 letters + 5 digits"
fi

if ! [[ "$PS4_CONTENT_ID" =~ ^[A-Z]{2}[0-9]{4}-[A-Z]{4}[0-9]{5}_00-[A-Z0-9]{16}$ ]]; then
	err "PS4_CONTENT_ID '$PS4_CONTENT_ID' does not match XXNNNN-TITLEID_00-LABEL16CHARS0000"
fi

case "$PS4_CONTENT_ID" in
	*"-$PS4_TITLE_ID"_00-*) ;;
	*) err "PS4_CONTENT_ID does not contain PS4_TITLE_ID" ;;
esac

xml_title="$(grep -oE 'name="PS4_TITLE_ID" value="[^"]+"' project.xml | sed -E 's/.*value="([^"]+)"/\1/')"
xml_content="$(grep -oE 'name="PS4_CONTENT_ID" value="[^"]+"' project.xml | sed -E 's/.*value="([^"]+)"/\1/')"

[ "$xml_title" = "$PS4_TITLE_ID" ] || err "PS4_TITLE_ID differs between project.xml ($xml_title) and ps4/ps4_config.env ($PS4_TITLE_ID)"
[ "$xml_content" = "$PS4_CONTENT_ID" ] || err "PS4_CONTENT_ID differs between project.xml ($xml_content) and ps4/ps4_config.env ($PS4_CONTENT_ID)"

xml_file="$(grep -oE '<app [^>]*file="[^"]+"' project.xml | sed -E 's/.*file="([^"]+)"/\1/' | sed -n '1p')"
[ "$xml_file" = "$PS4_ELF_NAME" ] || err "PS4_ELF_NAME '$PS4_ELF_NAME' differs from the app file name in project.xml ('$xml_file')"

icon="ps4/sce_sys/icon0.png"

if [ ! -f "$icon" ]; then
	err "$icon is missing"
else
	sig="$(od -An -tx1 -N8 "$icon" | tr -d ' \n')"
	width="$(od -An -tu1 -j16 -N4 "$icon" | awk '{print $1*16777216+$2*65536+$3*256+$4}')"
	height="$(od -An -tu1 -j20 -N4 "$icon" | awk '{print $1*16777216+$2*65536+$3*256+$4}')"
	[ "$sig" = "89504e470d0a1a0a" ] || err "$icon is not a PNG"
	[ "$width" = "512" ] && [ "$height" = "512" ] || err "$icon must be 512x512 (found ${width}x${height})"
fi

for file in setup/ps4/orbis_env.sh setup/ps4/smoke/main.cpp setup/ps4_toolchain.sh setup/ps4_lua.sh setup/ps4_smoke.sh setup/ps4_package.sh setup/ps4_verify.sh; do
	[ -f "$file" ] || err "$file is missing"
done

if grep -rnE '^package[[:space:]]+([A-Za-z0-9_]+\.)*ps4(\.|;)' source --include='*.hx' > /dev/null 2>&1; then
	err "a package named 'ps4' exists, which clashes with the ps4 build flag"
fi

bash setup/switch_check.sh

if [ -n "${OO_PS4_TOOLCHAIN:-}" ]; then
	. setup/ps4/orbis_env.sh
	[ -n "$ORBIS_FSELF_TOOL" ] || err "create-fself/create-eboot not found in $ORBIS_BIN_DIR"
	[ -x "$ORBIS_GP4_TOOL" ] || err "create-gp4 not found in $ORBIS_BIN_DIR"
	[ -f "$OO_PS4_TOOLCHAIN/link.x" ] || err "link.x not found in $OO_PS4_TOOLCHAIN"
	[ -f "$ORBIS_CRT" ] || err "crt1.o not found in $OO_PS4_TOOLCHAIN/lib"
	for tool in "$ORBIS_CC" "$ORBIS_CXX" "$ORBIS_LD" "$ORBIS_AR"; do
		command -v "$tool" > /dev/null 2>&1 || err "$tool is not installed"
	done
else
	echo "::warning::OO_PS4_TOOLCHAIN is not set, skipping toolchain checks"
fi

if [ "$fail" -gt 0 ]; then
	echo "$fail problem(s) found"
	exit 1
fi

echo "ps4 checks passed"
