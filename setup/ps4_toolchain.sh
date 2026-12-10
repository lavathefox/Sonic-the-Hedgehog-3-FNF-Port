set -euo pipefail

dest="${1:-$HOME/openorbis}"
repo="${OO_REPO:-OpenOrbis/OpenOrbis-PS4-Toolchain}"
tag="${OO_TAG:-latest}"

mkdir -p "$dest"
dest="$(cd "$dest" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

auth=()
if [ -n "${GITHUB_TOKEN:-}" ]; then
	auth=(-H "Authorization: Bearer $GITHUB_TOKEN")
fi

list_api="https://api.github.com/repos/$repo/releases?per_page=15"
fetched=0

if [ "$tag" != "latest" ]; then
	if curl -fsSL --retry 2 "${auth[@]}" -H "Accept: application/vnd.github+json" "https://api.github.com/repos/$repo/releases/tags/$tag" -o "$work/release.json"; then
		fetched=1
	else
		echo "::warning::release '$tag' does not exist in $repo, using the newest release with a Linux archive instead"
	fi
fi

if [ "$fetched" = "0" ]; then
	curl -fsSL --retry 3 "${auth[@]}" -H "Accept: application/vnd.github+json" "$list_api" -o "$work/release.json" || {
		echo "::error::could not read $list_api" >&2
		exit 1
	}
fi

python3 - "$work/release.json" > "$work/asset.txt" <<'PY'
import json, sys

data = json.load(open(sys.argv[1]))
releases = data if isinstance(data, list) else [data]

def archives_of(release):
    return [a for a in release.get("assets", []) if a["name"].lower().endswith((".tar.gz", ".tgz", ".zip", ".tar.xz"))]

def score(a):
    n = a["name"].lower()
    s = 0
    if "linux" in n:
        s += 10
    if "windows" in n or "win" in n.split("-") or "macos" in n or "mac" in n or "osx" in n:
        s -= 20
    if "source" in n or "src" in n:
        s -= 5
    if n.endswith((".exe", ".pkg", ".msi")):
        s -= 50
    return s

data = None
ranked = []
for minimum in (1, 0):
    for release in releases:
        if release.get("draft"):
            continue
        candidates = sorted(archives_of(release), key=score, reverse=True)
        if candidates and score(candidates[0]) >= minimum:
            data = release
            ranked = candidates
            break
    if ranked:
        break

if not ranked:
    sys.stderr.write("no release with a Linux archive found\n")
    for release in releases:
        sys.stderr.write("  " + str(release.get("tag_name")) + ": " + ", ".join(a["name"] for a in release.get("assets", [])) + "\n")
    sys.exit(1)

best = ranked[0]
print(data.get("tag_name", ""))
print(best["name"])
print(best["browser_download_url"])
PY

tag_found="$(sed -n '1p' "$work/asset.txt")"
name="$(sed -n '2p' "$work/asset.txt")"
url="$(sed -n '3p' "$work/asset.txt")"

echo "OpenOrbis release $tag_found, asset $name, $url"
curl -fsSL --retry 3 -L "$url" -o "$work/$name"

mkdir -p "$work/extract"
case "$name" in
	*.zip) unzip -q "$work/$name" -d "$work/extract" ;;
	*.tar.xz) tar -xJf "$work/$name" -C "$work/extract" ;;
	*) tar -xzf "$work/$name" -C "$work/extract" ;;
esac

root=""
while IFS= read -r candidate; do
	dir="$(dirname "$(dirname "$(dirname "$candidate")")")"
	if [ -d "$dir/include" ]; then
		root="$dir"
		break
	fi
done < <(find "$work/extract" -type f \( -name create-fself -o -name create-eboot \) -path '*/bin/linux/*' | sort)

if [ -z "$root" ]; then
	echo "::error::could not find bin/linux/create-fself (or create-eboot) with an include folder in $name" >&2
	find "$work/extract" -maxdepth 3 | head -40 >&2
	exit 1
fi

rm -rf "$dest/toolchain"
mkdir -p "$dest/toolchain"
cp -a "$root"/. "$dest/toolchain"/
chmod +x "$dest"/toolchain/bin/linux/* 2>/dev/null || true

for required in include lib bin/linux; do
	if [ ! -d "$dest/toolchain/$required" ]; then
		echo "::error::toolchain is missing $required" >&2
		exit 1
	fi
done

echo "OO_PS4_TOOLCHAIN=$dest/toolchain"

if [ -n "${GITHUB_ENV:-}" ]; then
	echo "OO_PS4_TOOLCHAIN=$dest/toolchain" >> "$GITHUB_ENV"
	echo "OO_PS4_TOOLCHAIN_TAG=$tag_found" >> "$GITHUB_ENV"
fi
