set -euo pipefail

BIN="${1:-export/release/html5/bin}"
VERSION="0.1.4"
URL="https://cdn.jsdelivr.net/npm/fengari-web@${VERSION}/dist/fengari-web.js"

if [ ! -f "$BIN/index.html" ]; then
  echo "index.html not found in $BIN" >&2
  exit 1
fi

if grep -q 'fengari-web.js' "$BIN/index.html"; then
  echo "fengari is already in index.html"
  exit 0
fi

curl -fsSL --retry 3 "$URL" -o "$BIN/fengari-web.js"

if [ ! -s "$BIN/fengari-web.js" ]; then
  echo "download of fengari-web.js came back empty" >&2
  exit 1
fi

python3 - "$BIN/index.html" <<'EOF'
import re
import sys

path = sys.argv[1]
html = open(path, encoding="utf-8").read()
tag = '<script src="fengari-web.js"></script>'

m = re.search(r"<script", html, re.I) or re.search(r"</head>", html, re.I)
if not m:
    sys.exit("no <script> or </head> in index.html")

html = html[:m.start()] + tag + "\n\t" + html[m.start():]
open(path, "w", encoding="utf-8").write(html)
print("fengari tag added to " + path)
EOF
