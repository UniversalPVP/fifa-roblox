local function tackle(p, academy, slide)
	local player, carrier = p.match.selected, academy.rival
	local offset = carrier.pos - player.pos
	local ballGap = (p.match.ball.pos - player.pos).Magnitude
	local reach = if slide then p.constants.Player.SlidingBallReach else p.constants.Player.StandingBallReach
	local aim = p:towards(carrier.pos)
	if offset.Magnitude <= p.constants.Player.StandingReach and ballGap <= reach then
		p:act(if slide then "slide" else "tackle", 0, aim)
	else
		p:move(p:towards(p.match.ball.pos))
	end
end

local function restart(p, name, power, zone)
	if p.ready and p.match.restart then
		p:act(name, power, p:towards(zone, p.match.ball.pos), 3)
	end
end

return {
	standing = function(p, academy)
		tackle(p, academy, false)
	end,
	sliding = function(p, academy)
		tackle(p, academy, true)
	end,
	jockey = function(p, academy)
		local player, rival = p.match.selected, academy.rival
		local guardLine = p:towards(player.pos, rival.pos) * 4.65
		local offset = rival.pos + guardLine - player.pos
		p:move(offset * 0.32 + rival.vel * 0.05, false, true)
	end,
	intercept = function(p, academy)
		local player = p.match.selected
		local direction = academy.zone - player.pos
		p:move(direction * 0.33, direction.Magnitude > 5)
	end,
	switch = function(p, academy)
		p:act("switch", 0, p:towards(academy.zone))
	end,
	free_kick = function(p)
		local ball = p.match.ball.pos
		-- The shot assist steers this wide aim back inside the near post, around the wall.
		local goal = Vector3.new(p.constants.Field.HalfLength, 0, math.sign(ball.Z) * 14)
		restart(p, "finesse", 0.78, goal)
	end,
	corner = function(p, academy)
		restart(p, "cross", 0.62, academy.zone)
	end,
	penalty = function(p)
		local goal = if p.keyboard
			then p.match.ball.pos + Vector3.new(1, 0, 1)
			else Vector3.new(p.constants.Field.HalfLength, 0, 8)
		restart(p, "shoot", 0.82, goal)
	end,
	throw_in = function(p, academy)
		-- A short desktop tap. At 18% a powerful throw rebounds off the
		-- receiver's torso before it reaches the thigh-control window.
		restart(p, "pass", 0.14, academy.zone)
	end,
	goal_kick = function(p, academy)
		restart(p, "pass", 0.33, academy.zone)
	end,
}
