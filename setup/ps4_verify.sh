set -euo pipefail

if [ "$#" -lt 1 ]; then
	echo "usage: bash setup/ps4_verify.sh eboot.bin|file.pkg" >&2
	exit 2
fi

file="$1"
min="${PS4_MIN_BYTES:-1048576}"

if [ ! -f "$file" ]; then
	echo "::error::file not found: $file"
	exit 1
fi

total=$(stat -c %s "$file")

if [ "$total" -lt "$min" ]; then
	echo "::error::$file is only $total bytes (minimum $min)"
	exit 1
fi

magic=$(od -An -tx1 -N4 "$file" | tr -d ' \n')

case "$file" in
	*.pkg)
		if [ "$magic" != "7f434e54" ]; then
			echo "::error::PKG magic (7f434e54) missing in $file, found $magic"
			exit 1
		fi
		;;
	*)
		if [ "$magic" != "4f153d1d" ]; then
			echo "::error::SELF magic (4f153d1d) missing in $file, found $magic"
			exit 1
		fi
		;;
esac

echo "$file ok ($total bytes, magic $magic)"
