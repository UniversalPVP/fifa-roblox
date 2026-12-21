"""Adapts the existing private Studio contact sheet, never the game or its palette."""
from pathlib import Path

BASE = Path(__file__).resolve().parents[3]
OUT = BASE / "build" / "coiffures277"
OUT.mkdir(exist_ok=True, parents=True)
src = (BASE / "tests" / "studio-portrait-batches.luau").read_text(encoding="utf-8-sig")
picks = "J411975,J1193405,J648779,J1390649,J1004725,J315253,J127189,J182893"
for old, new in [
    ('local neutral = workspace:GetAttribute("Neutral272") == true', "local neutral = true"),
    ('local closeUp = neutral and workspace:GetAttribute("Close272") == true', "local closeUp = true"),
    ('local cols, rows = workspace:GetAttribute("Columns260") or 3, workspace:GetAttribute("Rows260") or 5', "local cols,rows=1,2"),
    ('local total = workspace:GetAttribute("To260") or math.ceil(#ids / (cols * rows))', "local total=4"),
    ('local picks = workspace:GetAttribute("Pick260")', f'local picks = "{picks}"'),
    ('local pitch = 1.04', 'local pitch = 0.966'),
]:
    assert src.count(old) == 1, old
    src = src.replace(old, new)
(OUT / "pilotes.luau").write_text(src, encoding="utf-8")
# Use only in a temporary local gallery where the OUTER recipe table
# can be edited. The original, frozen inner recipe is always cloned.
t = src.replace("local cols,rows=1,2","local cols,rows=3,1").replace("local total=4","local total=1")
t = t.replace(picks,"J411975,J411975,J411975").replace("local pitch = 0.966","local pitch = 1.174")
t = t.replace(next(s for s in src.splitlines() if s.startswith("local angles =")), "local angles = {38}")
t = t.replace("local p = P.get(id)",'''local p = P.get(id)
        local cuts = require(S.PilotCuts)
        local variant=table.clone(cuts[id])
        variant.style="q"
        variant.length=({38,100,152})[index]
        cuts[id]=variant''')
(OUT / "longueurs.luau").write_text(t,encoding="utf-8")
