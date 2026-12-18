"""One consolidated lookup for missing Transfermarkt IDs through Wikidata's public RDF endpoint."""

import csv
import json
import os
import re
import urllib.parse
import urllib.request
from pathlib import Path

root = Path(
    os.environ.get(
        "PA_SOURCE", Path.home() / "Downloads/PLEIN-AXE-Photos-Joueurs-3D/PLEIN-AXE"
    )
)
out = Path("build/Atelier250")
uids = [
    r["Identifiant"]
    for r in csv.DictReader(
        (root / "Sans-photo.csv").open(encoding="utf-8-sig"), delimiter=";"
    )
]
assert all(re.fullmatch(r"J\d+", i) for i in uids)
# Group in a single request to avoid one network call per player.
query = (
    "SELECT ?id ?person ?photo WHERE { VALUES ?id { "
    + " ".join('"' + i[1:] + '"' for i in uids)
    + " } ?person wdt:P2446 ?id . OPTIONAL { ?person wdt:P18 ?photo } }"
)
url = "https://query.wikidata.org/sparql?" + urllib.parse.urlencode(
    {"query": query, "format": "json"}
)
req = urllib.request.Request(
    url,
    headers={
        "User-Agent": "PleinAxeReferenceAudit/1.0 (Wikidata catalogue reconciliation)",
        "Accept": "application/sparql-results+json",
    },
)
with urllib.request.urlopen(req, timeout=60) as f:
    matches = json.load(f)["results"]["bindings"]
result = {key: [] for key in uids}
for hit in matches:
    result["J" + hit["id"]["value"]].append({k: v["value"] for k, v in hit.items()})
print(len(result), len(matches), sum("photo" in h for h in matches))
(out / "exact-wiki.json").write_text(
    json.dumps(result, ensure_ascii=False), encoding="utf-8"
)
