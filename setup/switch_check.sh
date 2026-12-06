set -euo pipefail

if [ ! -d source ]; then
	echo "Rode na raiz do repositorio (pasta 'source' nao encontrada)." >&2
	exit 1
fi

bad=0

while IFS= read -r file; do
	case "$(basename "$file")" in
		import.hx) continue ;;
	esac

	case "$file" in
		source/funkin/*) rel="${file#source/funkin/}" ;;
		*) rel="${file#source/}" ;;
	esac

	dir=$(dirname "$rel")
	if [ "$dir" = "." ]; then
		expected=""
	else
		expected=$(echo "$dir" | tr '/' '.')
	fi

	declared=$(grep -m1 -E '^package[[:space:]]*[A-Za-z0-9_.]*[[:space:]]*;' "$file" | sed -E 's/^package[[:space:]]*([A-Za-z0-9_.]*)[[:space:]]*;.*/\1/' || true)

	if [ "$declared" != "$expected" ]; then
		echo "::warning file=$file::package '$declared' nao bate com a pasta '$expected'"
		bad=$((bad + 1))
	fi
done < <(find source -name '*.hx' | sort)

if grep -rnE '^package[[:space:]]+([A-Za-z0-9_]+\.)*switch(\.|;)' source --include='*.hx' > /dev/null 2>&1; then
	echo "::warning::existe package com o nome 'switch', que e palavra reservada do Haxe"
fi

echo "$bad arquivo(s) com package fora da pasta"
