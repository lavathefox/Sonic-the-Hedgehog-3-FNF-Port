set -euo pipefail

if [ "$#" -lt 1 ]; then
	echo "usage: bash setup/switch_verify.sh file.nro" >&2
	exit 2
fi

nro="$1"

if [ ! -f "$nro" ]; then
	echo "::error::file not found: $nro"
	exit 1
fi

total=$(stat -c %s "$nro")

if [ "$total" -lt 1048576 ]; then
	echo "::error::$nro is only $total bytes"
	exit 1
fi

magic=$(dd if="$nro" bs=4 skip=16 count=1 iflag=skip_bytes 2>/dev/null | tr -d '\0')

if [ "$magic" != "NRO0" ]; then
	echo "::error::NRO0 header missing in $nro"
	exit 1
fi

image=$(od -An -t u4 -j 24 -N 4 "$nro" | tr -d ' ')

if [ "$image" -ge "$total" ]; then
	echo "::error::$nro has no asset section, romfs was not packaged and the game closes on launch"
	exit 1
fi

aset=$(dd if="$nro" bs=4 skip="$image" count=1 iflag=skip_bytes 2>/dev/null | tr -d '\0')

if [ "$aset" != "ASET" ]; then
	echo "::error::ASET header missing in $nro"
	exit 1
fi

icon=$(od -An -t u8 -j $((image + 16)) -N 8 "$nro" | tr -d ' ')
nacp=$(od -An -t u8 -j $((image + 32)) -N 8 "$nro" | tr -d ' ')
romfs=$(od -An -t u8 -j $((image + 48)) -N 8 "$nro" | tr -d ' ')

icon=${icon:-0}
nacp=${nacp:-0}
romfs=${romfs:-0}

if [ "$romfs" -eq 0 ]; then
	echo "::error::empty romfs in $nro"
	exit 1
fi

if [ "$nacp" -eq 0 ]; then
	echo "::warning::$nro has no NACP"
fi

if [ "$icon" -eq 0 ]; then
	echo "::warning::$nro has no icon"
fi

echo "ok: $nro | total $total | romfs $romfs | icon $icon | nacp $nacp"
