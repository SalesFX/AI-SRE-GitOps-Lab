#!/usr/bin/env bash
set -euo pipefail

cd "${HARBOR_HOME:-$HOME/ai-sre-harbor}"

cp harbor.yml.tmpl harbor.yml

sed -i 's/^hostname:.*/hostname: harbor.local/' harbor.yml
sed -i '0,/  port: 80/s//  port: 8088/' harbor.yml
sed -i "s#^data_volume: .*#data_volume: $HOME/ai-sre-harbor/data#" harbor.yml
sed -i "s#location: /var/log/harbor#location: $HOME/ai-sre-harbor/logs#" harbor.yml

python3 - <<'PY'
from pathlib import Path

path = Path("harbor.yml")
text = path.read_text()
start = text.index("# https related config")
end = text.index("# # Harbor will set ipv4", start)
replacement = "# https intentionally disabled for this local lab.\n"
path.write_text(text[:start] + replacement + text[end:])
PY

./install.sh
