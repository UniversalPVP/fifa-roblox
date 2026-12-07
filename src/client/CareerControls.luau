local CareerControls = {}

CareerControls.actions = table.freeze({
	{ binding = "pass", kind = "pass", action = "call", label = "Passe courte", touch = "Dem. passe" },
	{
		binding = "through",
		kind = "through",
		action = "askThrough",
		label = "Dans la course",
		touch = "Dem. prof.",
	},
	{ binding = "cross", kind = "cross", action = "askCross", label = "Centre", touch = "Dem. centre" },
	{ binding = "shoot", kind = "shoot", action = "askShot", label = "Tir", touch = "Dem. tir" },
})

local byBinding = {}
for _, action in CareerControls.actions do
	byBinding[action.binding] = action
end
CareerControls.byBinding = table.freeze(byBinding)

function CareerControls.available(state): boolean
	if not state or not state.isPlayerCareer or state.isHost == false or state.phase ~= "Playing" then
		return false
	end
	if state.playerCareerRequestCanAsk ~= nil then
		return state.playerCareerRequestCanAsk
	end
	return state.possession == "H" and state.ownerId ~= nil and state.ownerId ~= state.selected
end

return table.freeze(CareerControls)
