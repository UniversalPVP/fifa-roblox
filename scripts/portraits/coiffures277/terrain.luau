-- Client Studio only. Restore with UnbindFromRenderStep('FullPitch') and FovTest.
local cam = workspace.CurrentCamera
workspace:SetAttribute("FovTest", cam.FieldOfView)
game.RunService:BindToRenderStep("FullPitch", Enum.RenderPriority.Last.Value + 13, function()
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 126, 76), Vector3.new(0, 0, 9))
	cam.FieldOfView = 53
end)
return true
