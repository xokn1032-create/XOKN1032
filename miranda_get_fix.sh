cd /root

python3 - <<'PY'
from pathlib import Path

p = Path("miranda_get.sh")
s = p.read_text()

s = s.replace(r"\u002F", "/")

p.write_text(s)

print("URL encoding fixed!")
PY
