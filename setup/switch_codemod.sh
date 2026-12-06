set -euo pipefail

if [ ! -d source ]; then
	echo "Run from the repository root (folder 'source' not found)." >&2
	exit 1
fi

SKIP='source/backend/FS.hx|source/backend/PlatformUtil.hx|source_html5/'

files=$(grep -rlE 'FileSystem\.|File\.(getContent|getBytes|saveContent|saveBytes)|BitmapData\.fromFile|Sound\.fromFile' source --include='*.hx' | grep -Ev "$SKIP" || true)

if [ -z "$files" ]; then
	echo "Nothing to change."
	exit 0
fi

count=0
for f in $files; do
	before=$(md5sum "$f" | cut -d' ' -f1)

	sed -i -E \
		-e 's/\bFileSystem\.exists\(/FS.exists(/g' \
		-e 's/\bFileSystem\.isDirectory\(/FS.isDirectory(/g' \
		-e 's/\bFileSystem\.readDirectory\(/FS.readDirectory(/g' \
		-e 's/\bFileSystem\.createDirectory\(/FS.createDirectory(/g' \
		-e 's/\bFile\.getContent\(/FS.getContent(/g' \
		-e 's/\bFile\.getBytes\(/FS.getBytes(/g' \
		-e 's/\bFile\.saveContent\(/FS.saveContent(/g' \
		-e 's/\bFile\.saveBytes\(/FS.saveBytes(/g' \
		-e 's/\bBitmapData\.fromFile\(/FS.loadBitmap(/g' \
		-e 's/\bSound\.fromFile\(/FS.loadSound(/g' \
		"$f"

	after=$(md5sum "$f" | cut -d' ' -f1)
	if [ "$before" != "$after" ]; then
		count=$((count + 1))
		echo "changed: $f"
	fi
done

if [ -f source/import.hx ] && ! grep -q 'import backend.FS;' source/import.hx; then
	printf '\nimport backend.FS;\n' >> source/import.hx
	echo "added 'import backend.FS;' to source/import.hx"
elif [ ! -f source/import.hx ]; then
	echo "WARNING: source/import.hx does not exist; add 'import backend.FS;' to the changed files." >&2
fi

echo
echo "$count file(s) changed."
echo
echo "Still need manual review (not touched by the script):"
grep -rnE 'File\.(write|append|read)\(|FileSystem\.(rename|deleteFile|deleteDirectory|stat|fullPath|absolutePath)\(' source --include='*.hx' \
	| grep -Ev "$SKIP" || echo "  (none)"
