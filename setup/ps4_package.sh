set -euo pipefail

if [ "$#" -lt 3 ]; then
	echo "usage: bash setup/ps4_package.sh bin_dir app_name out_dir" >&2
	exit 2
fi

bin="$1"
app="$2"
out="$3"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

. "$root/ps4/ps4_config.env"
. "$root/setup/ps4/orbis_env.sh"

elf=""
for candidate in "$bin/$PS4_ELF_NAME" "$bin/$PS4_ELF_NAME.elf"; do
	if [ -f "$candidate" ]; then
		elf="$candidate"
		break
	fi
done

if [ -z "$elf" ]; then
	elf="$(find "$bin" -maxdepth 1 -type f -name '*.elf' | sort | sed -n '1p')"
fi

if [ -z "$elf" ]; then
	echo "::error::no ELF named $PS4_ELF_NAME in $bin"
	ls -la "$bin" || true
	exit 1
fi

if [ ! -d "$bin/assets" ]; then
	echo "::error::$bin/assets not found, the game would close on launch"
	exit 1
fi

mkdir -p "$out"
out="$(cd "$out" && pwd)"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT

mkdir -p "$stage/sce_sys"
cp "$root/ps4/sce_sys/icon0.png" "$stage/sce_sys/icon0.png"
cp -a "$bin/assets" "$stage/assets"

if [ -f "$bin/modsList.txt" ]; then
	cp "$bin/modsList.txt" "$stage/modsList.txt"
fi

sfo="$stage/sce_sys/param.sfo"

orbis_pkgtool sfo_new "$sfo"
orbis_pkgtool sfo_setentry "$sfo" APP_TYPE --type Integer --maxsize 4 --value 0
orbis_pkgtool sfo_setentry "$sfo" APP_VER --type Utf8 --maxsize 8 --value "$PS4_APP_VER"
orbis_pkgtool sfo_setentry "$sfo" ATTRIBUTE --type Integer --maxsize 4 --value 0
orbis_pkgtool sfo_setentry "$sfo" CATEGORY --type Utf8 --maxsize 4 --value "gd"
orbis_pkgtool sfo_setentry "$sfo" CONTENT_ID --type Utf8 --maxsize 48 --value "$PS4_CONTENT_ID"
orbis_pkgtool sfo_setentry "$sfo" DOWNLOAD_DATA_SIZE --type Integer --maxsize 4 --value 0
orbis_pkgtool sfo_setentry "$sfo" FORMAT --type Utf8 --maxsize 4 --value "obs"
orbis_pkgtool sfo_setentry "$sfo" PARENTAL_LEVEL --type Integer --maxsize 4 --value 1
orbis_pkgtool sfo_setentry "$sfo" SYSTEM_VER --type Integer --maxsize 4 --value 0
orbis_pkgtool sfo_setentry "$sfo" TITLE --type Utf8 --maxsize 128 --value "$PS4_TITLE"
orbis_pkgtool sfo_setentry "$sfo" TITLE_ID --type Utf8 --maxsize 12 --value "$PS4_TITLE_ID"
orbis_pkgtool sfo_setentry "$sfo" VERSION --type Utf8 --maxsize 8 --value "$PS4_VERSION"

orbis_fself -in="$elf" -out="$stage/eboot.oelf" --eboot "$stage/eboot.bin" --paramsfo "$sfo" $ORBIS_FSELF_EXTRA
rm -f "$stage/eboot.oelf"

bash "$root/setup/ps4_verify.sh" "$stage/eboot.bin"

cd "$stage"

if find . -type f | grep -q ' '; then
	echo "::error::file names with spaces are not supported by create-gp4"
	find . -type f | grep ' ' | head -20
	exit 1
fi

files="$(find . -type f | sed 's|^\./||' | sort | tr '\n' ' ')"

"$ORBIS_GP4_TOOL" -out "$stage/pkg.gp4" --content-id "$PS4_CONTENT_ID" --files "$files"

mkdir -p "$stage/_pkg"
orbis_pkgtool pkg_build "$stage/pkg.gp4" "$stage/_pkg"

pkg="$(find "$stage/_pkg" -maxdepth 1 -name '*.pkg' | sort | sed -n '1p')"

if [ -z "$pkg" ]; then
	echo "::error::pkg_build did not produce a .pkg"
	find "$stage/_pkg" | head -20
	exit 1
fi

cp "$pkg" "$out/$app-ps4.pkg"
bash "$root/setup/ps4_verify.sh" "$out/$app-ps4.pkg"

rm -f "$stage/pkg.gp4"
rm -rf "$stage/_pkg"
zip -qr "$out/$app-ps4-loose.zip" eboot.bin sce_sys assets $( [ -f modsList.txt ] && echo modsList.txt )

echo "packages written to $out"
