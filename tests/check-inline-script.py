from html.parser import HTMLParser
from pathlib import Path
import subprocess
import tempfile

class Validator(HTMLParser):
    def error(self, message):
        raise AssertionError(message)

html = Path("index.html").read_text(encoding="utf-8")
Validator().feed(html)
scripts = []
pos = 0
while True:
    start = html.find("<script>", pos)
    if start < 0:
        break
    end = html.find("</script>", start)
    if end < 0:
        raise SystemExit("Unclosed inline script")
    scripts.append(html[start + 8:end])
    pos = end + 9
if not scripts:
    raise SystemExit("No inline application script found")
with tempfile.NamedTemporaryFile("w", suffix=".js", encoding="utf-8", delete=False) as f:
    f.write("\n".join(scripts))
    name = f.name
subprocess.run(["node", "--check", name], check=True)
print("ClassPilot HTML and inline JavaScript syntax checks passed.")
