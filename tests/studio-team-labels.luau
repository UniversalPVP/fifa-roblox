-- Studio Play client on the Mon équipe screen. Only offscreen copies are changed.
local shared = game.ReplicatedStorage.PleinAxe
local config = require(shared.Config)
local gui = game.Players.LocalPlayer.PlayerGui.PleinAxe.Menu.Ecran.Contenu
local tests = {
	{ gui.Match.AvantMatch.ClubDomicile, {} },
	{ gui.MatchSetup.Configuration.HomeClub.Nom, {} },
	{ gui.Tactics.Composition.Club, {} },
	{ gui.Tactics.Composition.Terrain.Joueur5.Nom, {} },
}
for _, club in config.Clubs do
	for _, suffix in { "", " · Légendes" } do
		table.insert(tests[1][2], club.name .. suffix)
		table.insert(tests[3][2], club.name .. suffix)
	end
	table.insert(tests[2][2], club.name)
	for _, p in club.players do
		table.insert(tests[4][2], p.name:match("^%S+%s+(.+)$") or p.name)
	end
end
local seen, failed = 0, {}
for _, entry in tests do
	local ref, names = table.unpack(entry)
	local probes = {}
	assert(ref.TextScaled == true and ref.AbsoluteSize.X > 0, ref:GetFullName())
	for i = 1, 60 do
		local probe = ref:Clone()
		probe.Name = "Contrôle"
		probe.Position = UDim2.fromOffset(-4000, -4000)
		probe.Parent = ref.Parent
		probes[i] = probe
	end
	for start = 1, #names, #probes do
		for i, probe in probes do
			probe.Text = names[start + i - 1] or ""
		end
		task.wait()
		for _, probe in probes do
			if probe.Text ~= "" then
				seen += 1
				if not probe.TextFits and #failed < 10 then
					table.insert(failed, ref.Name .. " " .. probe.Text)
				end
			end
		end
	end
	for _, probe in probes do
		probe:Destroy()
	end
end
assert(#failed == 0, table.concat(failed, ", "))
return { samples = seen }
