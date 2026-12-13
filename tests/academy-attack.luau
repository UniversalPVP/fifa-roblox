local function aimAtGoal(p, z)
	local goal = Vector3.new(p.constants.Field.HalfLength, 0, z)
	return p:towards(goal, p.match.ball.pos)
end

local function aimedAction(action, power, target)
	return function(p, a, fresh)
		if fresh then
			p:act(action, power, p:towards(target(a), p.match.ball.pos))
		end
	end
end

local function zone(a)
	return a.zone
end

local function placedShot(action, power)
	return function(p, a, fresh)
		if fresh then
			p:act(action, power, aimAtGoal(p, a.goalZ))
		end
	end
end

return {
	short_pass = aimedAction("pass", 0.16, function(a)
		return a.partner.pos
	end),
	through = function(p, a)
		if p.match.selected == a.partner then
			p:move(p:towards(a.zone))
		elseif p.age >= 0.35 and p.match.ball.owner == a.lead then
			p:act("through", 0.27, p:towards(a.zone, p.match.ball.pos))
		end
	end,
	long_pass = aimedAction("cross", 0.60, zone),
	cross = aimedAction("cross", 0.50, zone),
	precision = placedShot("shoot", 0.37),
	power_shot = placedShot("shoot", 0.59),
	finesse = placedShot("finesse", 0.50),
	chip = placedShot("lob", 0.50),
	one_on_one = function(p, a)
		local selected = p.match.selected
		if p.match.ball.owner == a.lead then
			if selected.pos.X < p.constants.Field.HalfLength - 25 then
				p:move(Vector3.xAxis)
			else
				local flank = math.sign(selected.pos.Z)
				local aim = if p.keyboard then Vector3.new(1, 0, flank).Unit else aimAtGoal(p, 9.5 * flank)
				p:act("shoot", 0.52, aim)
			end
		end
	end,
}
