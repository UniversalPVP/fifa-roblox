"""Private research ledger. Never use a search hit or homonym as a face."""

import csv
import json
import os
import re
import time
import urllib.parse
import urllib.request
from pathlib import Path

base = Path(
    os.environ.get(
        "PA_SOURCE", Path.home() / "Downloads/PLEIN-AXE-Photos-Joueurs-3D/PLEIN-AXE"
    )
)
out = Path("build/Atelier250/research")
out.mkdir(parents=True, exist_ok=True)
rows = list(
    csv.DictReader((base / "Sans-photo.csv").open(encoding="utf-8-sig"), delimiter=";")
)


def query(endpoint, params):
    address = endpoint + "?" + urllib.parse.urlencode(dict(format="json", **params))
    request = urllib.request.Request(
        address,
        headers={
            "User-Agent": "PleinAxeReferenceAudit/1.0 (private football catalogue; Wikimedia search)"
        },
    )
    with urllib.request.urlopen(request, timeout=10) as data:
        return json.load(data)


def run(row):
    uid, name, long, club, _team, _pos = row.values()
    assert re.fullmatch(r"[JS][0-9-]+", uid)
    dst = out / (uid + ".json")
    if dst.exists() and not json.loads(dst.read_text(encoding="utf-8"))["errors"]:
        return
    result = {"id": uid, "queries": [], "candidates": [], "errors": []}

    def find(place, kwargs):
        result["queries"].append([place, kwargs])
        time.sleep(0.8)
        try:
            return query("https://" + place + "/w/api.php", kwargs)
        except Exception as e:
            if getattr(e, "code", 0) == 429:
                raise
            result["errors"].append(str(e))
            return {}

    s = find(
        "www.wikidata.org",
        {
            "action": "wbsearchentities",
            "language": "en",
            "search": long or name,
            "limit": 8,
        },
    )
    ids = [
        e["id"]
        for e in s.get("search", [])
        if re.search(
            "football|soccer|goalkeeper|futbol", e.get("description", ""), re.IGNORECASE
        )
    ]
    if ids:
        records = find(
            "www.wikidata.org",
            {"action": "wbgetentities", "ids": "|".join(ids), "props": "claims"},
        )
        for q, ob in records.get("entities", {}).items():

            def value(x, ob=ob):
                return [
                    str(e["mainsnak"].get("datavalue", {}).get("value", ""))
                    for e in ob.get("claims", {}).get(x, [])
                ]

            result["candidates"].append(
                {
                    "wiki": q,
                    "exact_id": uid[1:] in value("P2446"),
                    "images": value("P18"),
                }
            )
    term = '"' + (long or name) + '" ' + club
    hits = find(
        "commons.wikimedia.org",
        {
            "action": "query",
            "list": "search",
            "srnamespace": 6,
            "srlimit": 5,
            "srsearch": term,
        },
    )
    for e in hits.get("query", {}).get("search", []):
        result["candidates"].append({"commons": e["title"], "exact_id": False})
    dst.write_text(json.dumps(result, ensure_ascii=False), encoding="utf-8")


if __name__ == "__main__":
    for i, rec in enumerate(rows, 1):
        run(rec)
        if i % 20 == 0 or i == len(rows):
            print(i, len(rows))
