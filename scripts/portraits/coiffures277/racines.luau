local S = game.ReplicatedStorage.PleinAxe
local P = require(S.ClubPortraits)
local H = require(S.FootballerHair)
local G = require(S.FootballerFaceGeometry)
local Mesh = require(S.GarmentMesh)
local C = require(S.PilotCuts)
local T = require(S.PilotStrands)
local result = {}
local function series(uid, style, lengths, distant)
	local p = P.get(uid)
	local fixed
	for _, length in lengths do
		local t = G.clubHead(0, p.morph, p)
		t.complexion = p.skin
		local s = table.clone(C[uid])
		s.style = style
		s.length = length
		t.hairRoots = T.roots(p.cut, t, s)
		local g = Mesh.new()
		T.build(g, 0.638, distant, t, p.hair, p.cut, s)
		local points = {}
		local delta = 0
		for _, pt in g.points do
			if pt.hairWeight == 0 then
				table.insert(points, pt.p)
				if fixed then
					delta = math.max(delta, (pt.p - fixed[#points]).Magnitude)
				end
			end
		end
		fixed = fixed or points
		assert(#fixed == #points and delta == 0 and #points > 0, style)
		local free = #g.points - #points
		if length == 0 then
			assert(free == 0, "Longueur libre inattendue")
		else
			assert(free > 0, "Longueur libre absente")
		end
		table.insert(result, { style, distant, length, #points, free, delta, #g.faces })
	end
end
for _, far in { false, true } do
	series("J411975", "q", { 38, 100, 152 }, far)
	series("J411975", "d", { 38, 100, 152 }, far)
	series("J1193405", "p", { 0, 100 }, far)
end
local sentinel = {}
H.pilot(sentinel, "other", 90)
assert(not sentinel.pilotHair, "UID hors palette modifié")
local fallback = Mesh.new()
local t = G.clubHead(0, P.get("J411975").morph, P.get("J411975"))
t.complexion = P.get("J411975").skin
H.pilot(t, "J411975", 90)
t.pilotBuilder = {
	build = function(g)
		g:point(Vector3.new(12, 12, 12), 1)
		error("test/repli")
	end,
}
t.hairRoots = H.roots(90, t)
H.build(fallback, 0.638, false, t, P.get("J411975").hair, 90, 1, true)
assert(#fallback.faces > 0 and fallback.upper.X < 5, "Géométrie de secours invalide")
return game.HttpService:JSONEncode({ series = result, fallback = #fallback.faces })
