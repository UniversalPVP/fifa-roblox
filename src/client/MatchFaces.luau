local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Face = require(ReplicatedStorage:WaitForChild("PleinAxe"):WaitForChild("FootballerFace"))

local MatchFaces = {}
MatchFaces.__index = MatchFaces

local SAMPLE_INTERVAL = 1 / 30
local FACE_DISTANCE = 48

function MatchFaces.new()
	return setmetatable({ clock = 0, accumulated = 0 }, MatchFaces)
end

function MatchFaces:update(state, camera, dt: number)
	self.clock += dt
	self.accumulated += dt
	if self.accumulated < SAMPLE_INTERVAL then
		return
	end
	local elapsed = self.accumulated
	self.accumulated = 0
	if state.phase == "Menu" then
		return
	end
	local replay = if camera.replaying then camera.replay.scene else nil
	local footballers = replay or camera:getFootballers()
	local view = workspace.CurrentCamera
	if not (footballers and view) then
		return
	end
	local ball = if replay then replay:FindFirstChild("Ball") else camera:getBall()
	local active = replay ~= nil or state.phase == "Playing" or state.phase == "Shootout" or state.restart ~= nil
	local target = if active and ball then ball.Position else nil
	local paused = state.phase == "Paused" or GuiService.ReducedMotionEnabled
	local viewer = view.CFrame.Position
	for _, model in footballers:GetChildren() do
		local head = model:FindFirstChild("Tête")
		if head and head:IsA("BasePart") and (head.Position - viewer).Magnitude < FACE_DISTANCE then
			Face.step(head, self.clock, elapsed, target, paused)
		end
	end
end

return MatchFaces
