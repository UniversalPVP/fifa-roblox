local function course(p, lesson)
	local player = p.match.selected
	local distance = (lesson.zone - player.pos).Magnitude
	local sprint = lesson.id == "sprint"
	local direction = p:towards(lesson.zone)
	local keepingBall = lesson.id == "carry" or lesson.id == "slalom"
	if keepingBall then
		local ball = p.match.ball
		if ball.owner ~= player then
			direction = p:towards(ball.pos)
		elseif distance < 3.3 then
			-- Give a trailing ball time to reach the gate with the player.
			direction *= 0.30
		end
	end
	p:move(direction, sprint)
end

return {
	movement = course,
	sprint = course,
	carry = course,
	slalom = course,
	shield = function(p, lesson)
		local player = p.match.selected
		local ball = p.match.ball
		local offset = lesson.zone - player.pos
		if ball.owner ~= player then
			p:move(p:towards(ball.pos))
		elseif offset.Magnitude > lesson.zoneRadius - 0.6 then
			p:move(p:towards(lesson.zone) * 0.5, false, true)
		else
			p:move(Vector3.zero, false, true)
		end
	end,
}
