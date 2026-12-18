"""Only an unambiguous exact external ID, only height. No matching by name."""

import collections
import json
import re
import time
import urllib.parse
import urllib.request
from pathlib import Path

out = Path("build/Atelier250")
uids = sorted(
    r["id"]
    for r in json.loads((out / "audit.json").read_text(encoding="utf-8"))
    if r["images"] and re.fullmatch(r"J\d+", r["id"])
)
heights = collections.defaultdict(list)
for start in range(0, len(uids), 300):
    chunk = uids[start : start + 300]
    page = out / f"measure-{start}.json"
    if not page.exists():
        query = (
            "SELECT ?id ?person ?size WHERE { VALUES ?id { "
            + " ".join('"' + u[1:] + '"' for u in chunk)
            + " } ?person wdt:P2446 ?id ; wdt:P2048 ?size . }"
        )
        url = "https://query.wikidata.org/sparql?" + urllib.parse.urlencode(
            {"query": query, "format": "json"}
        )
        req = urllib.request.Request(
            url,
            headers={
                "User-Agent": "PleinAxeReferenceAudit/1.0 (Wikidata catalogue height reconciliation)",
                "Accept": "application/sparql-results+json",
            },
        )
        time.sleep(80)
        with urllib.request.urlopen(req, timeout=60) as f:
            res = json.load(f)["results"]["bindings"]
        page.write_text(json.dumps(res), encoding="utf-8")
    for r in json.loads(page.read_text(encoding="utf-8")):
        h = float(r["size"]["value"])
        cm = round(100 * h if 1.5 < h < 2.2 else h)
        if 160 <= cm <= 205:
            heights["J" + r["id"]["value"]].append([r["person"]["value"], cm])
    print(start, len(heights), flush=True)
    (out / "stature.json").write_text(
        json.dumps(
            {k: v[0] for k, v in heights.items() if len(v) == 1}, sort_keys=True
        ),
        encoding="utf-8",
    )
rows = {k: v[0] for k, v in heights.items() if len(v) == 1}
(out / "stature.json").write_text(json.dumps(rows, sort_keys=True), encoding="utf-8")
print(len(rows), len(uids))
