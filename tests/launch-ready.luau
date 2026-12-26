-- Run via launch-ready.ps1 with a simulated replicated tree and no renderer.
local function node(t)
	t.GetAttribute = function(self, key)
		return self[key]
	end
	t.FindFirstChild = t.GetAttribute
	t.GetChildren = function(self)
		return self.children
	end
	t.IsA = function(_, class)
		return class == "BasePart" or class == "MeshPart"
	end
	return t
end

local parts = { "Tête", "Maillot sculpté", "Short à empiècements", "Crampon gauche", "Crampon droit" }
local function player(index)
	local rig = node({ KitReady = true, PrimaryPart = true, MotionId = index, LaunchId = 7, children = {} })
	for _, name in parts do
		rig[name] = true
	end
	for i = 1, 15 do
		rig.children[i] = node({ PoseIndex = i })
	end
	rig.children[16] = node({ WovenDetail = true, TextureContent = true })
	return rig
end

return function(Launch, world, opening)
	local checks = 0
	local function check(value, label)
		assert(value, label)
		checks += 1
	end
	local function fixture()
		local squad = {}
		for i = 1, 22 do
			squad[i] = player(i)
		end
		local ground = node({ Id = 3 })
		world.PleinAxeArena = node({ Enceinte = ground, Footballers = node({ children = squad }) })
		node(world)
		world.CurrentCamera, opening.stage = true, "Hidden"
		local sent = {}
		local ui = {
			send = function(verb, data)
				check(verb == "LineupReady", "wrong command")
				table.insert(sent, data.id)
			end,
		}
		local launch = setmetatable({ cover = { Effectif = {} }, interface = ui }, Launch)
		local state = { phase = "Preparing", squadStaged = true, venue = 3, isHost = true, launchId = 7 }
		launch:state(state)
		local frame = 0
		local function step(n)
			for _ = 1, n do
				frame += 1
				launch:ready(state, frame / 10)
			end
		end
		return launch, state, squad, ground, sent, step
	end
	local cases = {
		generation = function(p)
			p.LaunchId = 6
		end,
		duplicate = function(p)
			p.MotionId = 1
		end,
		mesh = function(p)
			p.KitReady = nil
		end,
		root = function(p)
			p.PrimaryPart = nil
		end,
		pose = function(p)
			p.children[15].PoseIndex = 14
		end,
		texture = function(p)
			p.children[16].TextureContent = false
		end,
		venue = function(_, g)
			g.Id = 2
		end,
		removed = function(_, _, s)
			s[22] = nil
		end,
	}
	for _, name in parts do
		cases[name] = function(p)
			p[name] = nil
		end
	end
	for name, damage in cases do
		for _, delay in { 0, 1 } do
			local launch, _, squad, ground, sent, step = fixture()
			step(delay)
			damage(squad[22], ground, squad)
			step(4)
			check(#sent == 0 and launch.cover.Enabled, name .. " after " .. delay .. " frame(s)")
			squad[22], ground.Id = player(22), 3
			step(1)
			check(#sent == 0, "must cross a frame")
			step(3)
			check(#sent == 1 and sent[1] == 7 and not launch.cover.Enabled, "recover once")
		end
	end
	local launch, state, squad, _, sent, step = fixture()
	state.squadStaged = false
	step(3)
	check(#sent == 0, "server not ready")
	state.squadStaged, opening.stage = true, "Fade"
	step(3)
	check(#sent == 0, "covered")
	opening.stage, world.CurrentCamera = "Hidden", nil
	step(3)
	check(#sent == 0, "no camera")
	world.CurrentCamera = true
	state.launchId = 8
	launch:state(state)
	step(3)
	check(#sent == 0, "rematch ignores previous XI")
	for _, p in squad do
		p.LaunchId = 8
	end
	step(3)
	check(#sent == 1 and sent[1] == 8, "new generation")
	state.squadStaged = false
	for _, phase in { "Kickoff", "Paused", "Kickoff" } do
		state.phase = phase
		state.scene = if phase == "Kickoff" then { kind = "Intro" } else nil
		launch:state(state)
		check(not state.coverLate and not launch.cover.Enabled, "unnecessary cover " .. phase)
		step(2)
	end
	state.phase, state.scene = "Menu", nil
	launch:state(state)
	step(2)
	check(launch.gate == nil and not launch.cover.Enabled and #sent == 1, "leave")
	for _, late in { true, false } do
		local other, current, _, _, signals, advance = fixture()
		current.isHost = late
		if late then
			current.phase, current.scene, current.squadStaged = "Restart", { kind = "Intro" }, false
		end
		other:state(current)
		check(not not current.coverLate == late, "late arrival")
		advance(3)
		check(#signals == 0 and not other.cover.Enabled and not current.coverLate, "no stale or guest ack")
	end
	print(checks .. " local lineup readiness checks passed.")
end
