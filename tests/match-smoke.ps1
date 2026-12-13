<#
.SYNOPSIS
  Runs three deterministic quick matches against the production Luau server modules.
.EXAMPLE
  powershell -NoProfile -File tests/match-smoke.ps1
.EXAMPLE
  pwsh -File tests/match-smoke.ps1 -Luau C:/tools/luau.exe
.EXAMPLE
  pwsh -NoProfile -File tests/match-smoke.ps1 -AttackBenchmark
.EXAMPLE
  pwsh -NoProfile -File tests/match-smoke.ps1 -AttackBenchmark -Reference v0.3.0
.EXAMPLE
  pwsh -NoProfile -File tests/match-smoke.ps1 -AttackBenchmark -SeedOffset 10000
.EXAMPLE
  pwsh -NoProfile -File tests/match-smoke.ps1 -AISituations
.EXAMPLE
  pwsh -NoProfile -File tests/match-smoke.ps1 -KeeperSituations
.EXAMPLE
  pwsh -NoProfile -File tests/match-smoke.ps1 -Academy
.EXAMPLE
  pwsh -NoProfile -File tests/match-smoke.ps1 -Academy -Keyboard -AcademyClub 3
.EXAMPLE
  pwsh -NoProfile -File tests/match-smoke.ps1 -Academy -Drill through -AcademySeed 4317
.NOTES
  Uses the repo's .tools/luau/luau.exe or a luau executable on PATH. The test
  supplies small stand-ins for Roblox values and visuals. Run Studio separately
  to verify real input, replication, models, camera and user interface.
#>
param(
    [string] $Luau,
    [switch] $AttackBenchmark,
    [switch] $AISituations,
    [switch] $KeeperSituations,
    [switch] $Academy,
    [string] $Reference,
    [int] $SeedOffset = 0,
    [ValidatePattern('^[a-z_]+$')][string] $Drill,
    [int] $AcademySeed = 2026,
    [ValidateRange(1, 48)][int] $AcademyClub = 1,
    [switch] $Keyboard
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
if (@($AttackBenchmark, $AISituations, $KeeperSituations, $Academy).Where({ $_ }).Count -gt 1 -or
    ($Reference -and -not ($AttackBenchmark -or $AISituations -or $Academy))) {
    throw 'Select only one test mode. -Reference requires a selected test mode.'
}
if (($PSBoundParameters.ContainsKey('SeedOffset') -and -not $AttackBenchmark) -or
    (($Drill -or $Keyboard -or $PSBoundParameters.ContainsKey('AcademySeed') -or $PSBoundParameters.ContainsKey('AcademyClub')) -and -not $Academy)) {
    throw 'Use -SeedOffset with -AttackBenchmark and -Drill, -AcademySeed, -AcademyClub or -Keyboard with -Academy.'
}
if (-not $Luau) {
    $bundledLuau = Join-Path $repoRoot '.tools/luau/luau.exe'
    if (Test-Path -LiteralPath $bundledLuau -PathType Leaf) {
        $Luau = $bundledLuau
    } else {
        $Luau = (Get-Command luau -ErrorAction Stop).Source
    }
}

$standIns = @'
local Vector = {}
local function vec(x, y, z)
	return setmetatable({ X = x, Y = y, Z = z }, Vector)
end
Vector.__index = function(self, key)
	if key == "Magnitude" then
		return math.sqrt(self.X ^ 2 + self.Y ^ 2 + self.Z ^ 2)
	elseif key == "Unit" then
		return self / self.Magnitude
	end
	return Vector[key]
end
function Vector.__add(a, b)
	return vec(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end
function Vector.__sub(a, b)
	return vec(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end
function Vector.__mul(a, b)
	if type(a) == "number" then
		a, b = b, a
	end
	return vec(a.X * b, a.Y * b, a.Z * b)
end
function Vector.__div(a, b)
	return vec(a.X / b, a.Y / b, a.Z / b)
end
function Vector.__unm(a)
	return vec(-a.X, -a.Y, -a.Z)
end
function Vector:Dot(b)
	return self.X * b.X + self.Y * b.Y + self.Z * b.Z
end
function Vector:Cross(b)
	return vec(self.Y * b.Z - self.Z * b.Y, self.Z * b.X - self.X * b.Z, self.X * b.Y - self.Y * b.X)
end
function Vector:Lerp(b, alpha)
	return self + (b - self) * alpha
end
local Vector3 = {
	new = vec, zero = vec(0, 0, 0), xAxis = vec(1, 0, 0), yAxis = vec(0, 1, 0), zAxis = vec(0, 0, 1),
}
local Color3 = { fromRGB = function(r, g, b)
	return table.freeze({ r, g, b, R=r/255,G=g/255,B=b/255 })
end }
function Color3.fromHex(s)
return Color3.fromRGB(tonumber(s:sub(1,2),16),tonumber(s:sub(3,4),16),tonumber(s:sub(5,6),16))
end
local Random = {}
function Random.new(seed)
	seed = seed or 7123
	local function nextNumber(_, low, high)
		low, high = low or 0, high or 1
		seed = seed * 16807 % 2147483647
		return low + (high - low) * seed / 2147483647
	end
	return { NextNumber = nextNumber, NextInteger = function(self, low, high)
		return math.floor(nextNumber(self, low, high + 1))
	end }
end
local transform = {}
setmetatable(transform, { __mul = function() return transform end })
local function fakeTransform()
	return transform
end
local CFrame = { identity = transform, new = fakeTransform, fromAxisAngle = fakeTransform }
local orientation = {}
orientation.__index = function(f,key)
 if key=="Position" then return vec(f.X,f.Y,f.Z) end
 if key=="LookVector" then return vec(-math.sin(f.ry)*math.cos(f.rx),math.sin(f.rx),-math.cos(f.ry)*math.cos(f.rx)) end
 return orientation[key]
end
orientation.__eq = function(a,b)
 return a.X==b.X and a.Y==b.Y and a.Z==b.Z and a.rx==b.rx and a.ry==b.ry and a.rz==b.rz
end
orientation.__add = function(frame, point)
	return setmetatable({ X = frame.X + point.X, Y = frame.Y + point.Y, Z = frame.Z + point.Z,
		rx = frame.rx, ry = frame.ry, rz = frame.rz }, orientation)
end
function orientation:ToOrientation()
	return self.rx, self.ry, self.rz
end
function CFrame.fromOrientation(rx, ry, rz)
	return setmetatable({ X = 0, Y = 0, Z = 0, rx = rx, ry = ry, rz = rz }, orientation)
end
CFrame.identity=CFrame.fromOrientation(0,0,0)
local Instance = {}
function Instance.new()
	local object = { children = {}, attributes = {} }
	function object:SetAttribute(name, value)
		self.attributes[name] = value
	end
	function object:GetAttribute(name)
		return self.attributes[name]
	end
	function object:GetChildren()
		return table.clone(self.children)
	end
	function object:FindFirstChild(name)
		for _, child in self.children do
			if child.Name == name then return child end
		end
		return nil
	end
	function object:ClearAllChildren()
		table.clear(self.children)
	end
	function object:Destroy()
		if self.Parent then
			local index = table.find(self.Parent.children, self)
			if index then table.remove(self.Parent.children, index) end
			self.Parent = nil
		end
		self:ClearAllChildren()
	end
	return object
end
local Arena = {}
function Arena.spawnFootballer(arena, actor)
	local model = Instance.new()
	model.Name, model.Parent = actor.id, arena.footballers
	table.insert(arena.footballers.children, model)
	return { model = model }
end
function Arena.pose() end
local stadium = { ball = Instance.new(), footballers = Instance.new() }
'@

$matches = @'
local total = { goals = 0, passes = 0, saves = 0, restarts = 0 }
for difficulty = 1, 3 do
	local options = {
		home = 1, away = difficulty + 1, homeKit = 1, awayKit = 2,
		difficulty = difficulty, duration = 2, formation = "4-3-3",
		tactic = "Balanced", width = 2, depth = 2, press = 2, mode = "Match",
	}
	local match = Match.new(stadium)
	match:start(options)
	assert(#match.home == 11 and #match.away == 11 and match.home[1].keeper and match.away[1].keeper)
	local phases = { Kickoff = 1 }
	local lastPhase = match.phase
	local nextAction = 0
	local pauseChecked = false
	for _ = 1, 12000 do
		local restart = match.restart
		if restart and restart.side == "H" and match.time >= restart.readyAt then
			local action, power = Restarts.defaultKick(restart)
			if action == "throw" then action = "pass" end
			match:action(action, power, restart.taker.face, 2)
		elseif match.phase == "Playing" then
			if not pauseChecked then
				match:pause()
				local time = match.time
				match:step(1 / 60)
				assert(match.phase == "Paused" and match.time == time)
				match:resume()
				assert(match.phase == "Playing")
				pauseChecked = true
			end
			local player = match.selected
			local attack = match.attackDir("H")
			local carrying = match.ball.owner == player
			local target = if carrying then vec(attack * 105, 0, 0) else match.ball.pos
			local aim = Math.unit(Math.planar(target - player.pos))
			match.input, match.inputAt, match.sprint = aim, match.time, true
			if match.time >= nextAction then
				nextAction = match.time + 0.12
				if carrying and player.pos.X * attack > 56 then
					match:action("shoot", 0.79, aim, 2)
				elseif match.ball.owner and match.ball.owner.side == "A"
					and (match.ball.owner.pos - player.pos).Magnitude < 4.7
				then
					match:action("tackle", 0, aim, 2)
				end
			end
		end
		match:step(1 / 60)
		if lastPhase ~= match.phase then
			phases[match.phase] = (phases[match.phase] or 0) + 1
			lastPhase = match.phase
		end
		if match.phase == "Fulltime" then
			break
		end
	end
	local snap = match:snapshot()
	assert(snap.phase == "Fulltime" and snap.clock == 5400 + snap.addedTime and snap.half == 2, "Match did not finish")
	assert(phases.Halftime == 1 and phases.Kickoff >= 2, "Halftime must lead to a second kickoff")
	local shots, passes, saves = snap.stats.shots, snap.stats.passes, snap.stats.saves
	total.goals += snap.score[1] + snap.score[2]
	total.passes += passes[1] + passes[2]
	total.saves += saves[1] + saves[2]
	local restarts = 0
	for _, phase in { "GoalKick", "ThrowIn", "Corner", "FreeKick", "Penalty" } do
		restarts += phases[phase] or 0
	end
	total.restarts += restarts
	print(string.format(
		"Difficulty %d | %d-%d | %d-%d shots | %d-%d completed passes | %d-%d saves | %d restarts",
		difficulty, snap.score[1], snap.score[2], shots[1], shots[2],
		passes[1], passes[2], saves[1], saves[2], restarts
	))
	match:menu()
	match:start(options)
	local replay = match:snapshot()
	assert(replay.phase == "Kickoff" and replay.clock == 0 and replay.half == 1)
	assert(replay.score[1] == 0 and replay.score[2] == 0 and replay.stats.shots[1] == 0)
end
assert(total.goals > 0 and total.passes > 0 and total.saves > 0 and total.restarts > 0, "Incomplete match event coverage")
print("Three complete matches verified, with halftime, saves, goals, restarts, pause and replay.")
'@

$modules = [ordered]@{
    Constants = 'src/shared/Constants.luau'
    Net = 'src/shared/GoalNet.luau'
    Math = 'src/shared/FieldMath.luau'
    RefereeReactions = 'src/server/RefereeReactions.luau'
    Design = 'src/shared/PlayerDesign.luau'
    data = 'src/shared/WorldCatalog.luau'
    World = 'src/shared/FootballWorld.luau'
    Config = 'src/shared/Config.luau'
    Catalog = 'src/shared/AcademyCatalog.luau'
    Ball = 'src/server/Ball.luau'
    Footballers = 'src/server/Footballers.luau'
    Goalkeeper = 'src/server/Goalkeeper.luau'
    Penalty = 'src/server/Penalty.luau'
    Rules = 'src/server/Rules.luau'
    KeeperReading = 'src/server/KeeperReading.luau'
    FootballAI = 'src/server/FootballAI.luau'
    Passing = 'src/server/Passing.luau'
    RestartLayout = 'src/server/RestartLayout.luau'
    Restarts = 'src/server/Restarts.luau'
    Lineup = 'src/server/Lineup.luau'
    Academy = 'src/server/Academy.luau'
    Substitutions = 'src/server/Substitutions.luau'
    Shootout = 'src/server/Shootout.luau'
    MatchScenes = 'src/server/MatchScenes.luau'
    Match = 'src/server/Match.luau'
}

$program = [System.Text.StringBuilder]::new()
[void] $program.AppendLine($standIns)
foreach ($module in $modules.GetEnumerator()) {
    if ($Reference) {
        if ($module.Key -in @('Passing','KeeperReading','RestartLayout','World','data','Design') -and !(git -C $repoRoot ls-tree --name-only $Reference -- $module.Value)) {
            continue
        }
        if ($module.Key -eq 'Net' -and !(git -C $repoRoot ls-tree --name-only $Reference -- $module.Value)) {
            # Old versions of Ball had no shared net surface.
            continue
        }
        if ($module.Key -eq 'RefereeReactions') {
            # Older comparison trees may predate match presentation entirely.
            git -C $repoRoot cat-file -e "${Reference}:$($module.Value)" 2>$null
            if ($LASTEXITCODE -ne 0) {
                [void] $program.AppendLine('local RefereeReactions = { sample = function() end }')
                continue
            }
        }
        $source = git -C $repoRoot show "${Reference}:$($module.Value)"
        if ($LASTEXITCODE -ne 0) {
            throw "Could not read $Reference version of $($module.Value)."
        }
        $source = $source -join "`n"
    } else {
        $source = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $repoRoot $module.Value)
    }
    # Bind the same modules above as locals in CLI Luau, where Studio's game and script objects are absent.
    $source = $source -replace '(?m)^local (Shared.*game:GetService|\w+ = require\().*\r?\n', ''
    [void] $program.AppendLine("local " + $module.Key + " = (function()")
    if ($module.Key -eq 'Match') {
        # The standalone Luau VM has no Studio MicroProfiler.
        [void] $program.AppendLine('local debug = { profilebegin = function() end, profileend = function() end }')
    }
    if ($module.Key -eq 'Net') {
        [void] $program.AppendLine('local constants = Constants')
    }
    [void] $program.AppendLine($source)
    [void] $program.AppendLine("end)()")
}
if ($Academy) {
    [void] $program.AppendLine('local pilots = {}')
    foreach ($name in @('fundamentals', 'attack', 'defense')) {
        $source = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot "academy-$name.luau")
        [void] $program.AppendLine('for id, pilot in (function()')
        [void] $program.AppendLine($source)
        [void] $program.AppendLine('end)() do assert(not pilots[id], id) pilots[id] = pilot end')
    }
    $runner = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot 'academy-playthrough.luau')
    [void] $program.AppendLine('local playthrough = (function()')
    [void] $program.AppendLine($runner)
    [void] $program.AppendLine('end)()')
    $filterValue = if ($Drill) { '"' + $Drill + '"' } else { 'nil' }
    $keyboardValue = if ($Keyboard) { 'true' } else { 'false' }
    $rival = $AcademyClub % 4 + 1
    [void] $program.AppendLine("local suite = playthrough({ Match = Match, Catalog = Catalog, Constants = Constants, arena = stadium, pilots = pilots, drill = $filterValue, seed = $AcademySeed, home = $AcademyClub, away = $rival, keyboard = $keyboardValue })")
    [void] $program.AppendLine('assert(suite.passed == #suite.results, "Exercises did not reach a successful result")')
} elseif ($AttackBenchmark) {
    $benchmark = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot 'attack-benchmark.luau')
    [void] $program.AppendLine('local benchmark = (function()')
    [void] $program.AppendLine($benchmark)
    [void] $program.AppendLine('end)()')
    [void] $program.AppendLine("benchmark({ Match = Match, FootballAI = FootballAI, Constants = Constants, arena = stadium, seedOffset = $SeedOffset })")
} elseif ($AISituations) {
    $situations = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot 'ai-situations.luau')
    [void] $program.AppendLine('local situations = (function()')
    [void] $program.AppendLine($situations)
    [void] $program.AppendLine('end)()')
    [void] $program.AppendLine('local results = situations({ Match = Match, FootballAI = FootballAI, Constants = Constants, arena = stadium })')
    [void] $program.AppendLine('print(string.format("%d focused AI scenarios passed.", #results))')
} elseif ($KeeperSituations) {
    $keeperCases = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot 'keeper-situations.luau')
    [void] $program.AppendLine('local keeperCases = (function()')
    [void] $program.AppendLine($keeperCases)
    [void] $program.AppendLine('end)()')
    [void] $program.AppendLine(@'
local results = keeperCases.run({ Match = Match, Constants = Constants, Shootout = Shootout, arena = stadium })
for _, result in results do
	print(result.situation, result.expected, result.pose, result.touches, result.owner, result.phase, result.starts)
end
print(string.format("%d goalkeeper scenarios passed.", #results))
'@)
} else {
    [void] $program.AppendLine($matches)
    $scenarios = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot 'studio-smoke.luau')
    $scenarios = $scenarios -replace '(?m)^local (Server|Shared|\w+(?= = require\()) = .*\r?\n', ''
    [void] $program.AppendLine('local checks = (function()')
    [void] $program.AppendLine($scenarios)
    [void] $program.AppendLine('end)()')
    [void] $program.AppendLine('print(string.format("%d targeted gameplay scenarios passed.", #checks))')
    $contacts = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot 'studio-net-physics.luau')
    $contacts = $contacts -replace '(?m)^local (shared = game:GetService|\w+ = require\().*\r?\n', ''
    [void] $program.AppendLine('local contacts = (function(constants, net)')
    [void] $program.AppendLine($contacts)
    [void] $program.AppendLine('end)(Constants, Net)')
    [void] $program.AppendLine('assert(contacts, "Net contact tests failed")')
    $bufferSource = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $repoRoot 'src/client/ReplayBuffer.luau')
    [void] $program.AppendLine('local ReplayBuffer = (function()')
    [void] $program.AppendLine($bufferSource)
    [void] $program.AppendLine('end)()')
    $bufferCases = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot 'replay-buffer.luau')
    [void] $program.AppendLine('local replayCases = (function()')
    [void] $program.AppendLine($bufferCases)
    [void] $program.AppendLine('end)()')
    [void] $program.AppendLine('local passed, frames, bytes = replayCases(ReplayBuffer, Constants.Replay)')
    [void] $program.AppendLine('print(string.format("%d replay buffer checks passed (%d frames, %d bytes).", passed, frames, bytes))')
    foreach ($name in @('MatchAudio', 'CrowdMotion')) {
        $source = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $repoRoot "src/client/$name.luau")
        $source = $source -replace '(?m)^local \w+ = game:GetService\(.*\r?\n', ''
        [void] $program.AppendLine("local $name = (function()")
        [void] $program.AppendLine($source)
        [void] $program.AppendLine('end)()')
    }
    $presentationCases = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot 'shootout-presentation.luau')
    [void] $program.AppendLine('local shootoutPresentation = (function()')
    [void] $program.AppendLine($presentationCases)
    [void] $program.AppendLine('end)()')
    [void] $program.AppendLine('print(string.format("%d shootout presentation checks passed.", shootoutPresentation(MatchAudio, CrowdMotion)))')
}

$temporaryScript = Join-Path ([System.IO.Path]::GetTempPath()) ([System.IO.Path]::GetRandomFileName() + '.luau')
try {
    [System.IO.File]::WriteAllText($temporaryScript, $program.ToString(), [System.Text.UTF8Encoding]::new($false))
    & $Luau $temporaryScript
    if ($LASTEXITCODE -ne 0) {
        throw "Match smoke tests exited with code $LASTEXITCODE."
    }
} finally {
    Remove-Item -LiteralPath $temporaryScript -ErrorAction SilentlyContinue
}
