-- Executed by trace272.py with the project's actual Luau modules.
-- No instrumentation or per-player trace buffers ship with the game.
return function(s, trace, colour, emit)
	local portraits, geometry, roster = s.ClubPortraits, s.FootballerFaceGeometry, s.PortraitRoster
	local all, assignments = portraits.catalogue()
	local channels = string.split(
		"stretch eye span ala mouth noseY mouthY cheek jaw chin tip upperLip lowerLip aperture tilt lipTilt",
		" "
	)
	local ids, slots, seen = {}, {}, {}
	for uid in all do
		table.insert(ids, uid)
	end
	table.sort(ids)
	for slot, uid in assignments do
		assert(all[uid] and portraits.key(slot) == uid, tostring(slot))
		slots[uid] = slots[uid] or {}
		table.insert(slots[uid], slot)
	end
	for _, uid in ids do
		trace.reset()
		local look = portraits.get(uid)
		assert(look.uid == uid and table.isfrozen(look) and table.isfrozen(look.morph), uid)
		assert(portraits.get(uid) == look, "cache " .. uid)
		for _, key in slots[uid] or {} do
			assert(portraits.get(key) == look, "alias " .. uid)
		end
		local t = geometry.clubHead(0, look.morph, look)
		assert(t.contour and t.nasolabial, uid)
		for _, key in { "hairKey", "key", "lineKey", "surfaceKey", "lidKey" } do
			local label = key .. t[key]
			assert(not seen[label], "duplicate " .. label .. " / " .. tostring(seen[label]) .. " / " .. uid)
			seen[label] = uid
		end
		local skull = {}
		for _, y in { -0.36, -0.30, -0.24, -0.14, -0.04, 0.025, 0.185, 0.25, 0.34 } do
			local point = geometry.skull(t, y, 0.75)
			assert(point.X > 0 and point.Z < 0 and point.Y == point.Y, uid)
			table.insert(skull, point)
		end
		local study, shape = roster.study(uid), roster.shape(uid)
		if shape then
			assert(#shape == 16, uid)
		end
		local review = s.PortraitReview and s.PortraitReview[uid]
		if review then
			assert(uid ~= "J1004725", "pilot")
			if review.skin then
				assert(look.skin:ToHex() == review.skin:upper(), "skin " .. uid)
			end
			if review.hair then
				assert(look.hair:ToHex() == review.hair:upper(), "tint " .. uid)
			end
			if review.cut then
				assert(look.cut == review.cut, "cut " .. uid)
			end
			if review.category then
				assert(t.fitHair and t.fitHair.category == review.category, "groom " .. uid)
			end
			if review.grade ~= nil then
				assert(t.fitHair and t.fitHair.grade == (review.grade or nil), "grade " .. uid)
			end
			for field, value in review.groom or {} do
				assert(t.fitHair and t.fitHair[field] == value, uid .. " hair " .. field)
			end
			for field, value in review.form or {} do
				assert(look.morph[field] == value, uid .. " morph " .. field)
			end
			if review.form and review.form.beard then
				assert(t.fuzz == review.form.beard, "beard " .. uid)
			end
			if review.form and review.form.stache then
				assert(t.stache == review.form.stache, "stache " .. uid)
			end
			for field, value in review.study or {} do
				assert(t.study and t.study[field] == value, uid .. " study " .. field)
			end
			for field, value in review.shape or {} do
				local index = if type(field) == "number" then field else table.find(channels, field)
				assert(index and shape and shape[index] == value and t.studied, uid .. " shape " .. field)
			end
		end
		if uid == "J1004725" then
			assert(t.pilot267 and t.fitHair.pilot, uid)
		end
		local fitHair = t.fitHair or {}
		local final = {
			skin = look.skin,
			skinKit = colour(look),
			hair = look.hair,
			cut = look.cut,
			category = fitHair.category,
			grade = fitHair.grade,
			beard = t.fuzz,
			stache = t.stache,
			whisker = t.whisker,
			ink = t.browColor,
			iris = t.iris,
			morph = look.morph,
			fitHair = t.fitHair,
			contour = t.contour,
			skull = skull,
			nasolabial = t.nasolabial,
			eye = t.eye,
			open = t.open,
			mouth = t.mouth,
			ala = t.ala,
			lowerFace = t.lowerFace,
			study = t.study,
			shape = shape,
			shapeApplied = t.studied,
		}
		emit({
			uid = uid,
			slots = slots[uid],
			stages = trace.steps,
			hairMeasures = s.HairMeasures[uid],
			hairAuthored = trace.custom[uid],
			hairTailoring = trace.tailoring[uid],
			hairClubs = s.HairClubs[uid],
			fit = s.PortraitFit[uid],
			edits = s.PortraitEdits[uid],
			studyHero = s.PortraitStudy[uid],
			studyClubs = s.PortraitStudyClubs[uid],
			original = s.PortraitOriginals[uid],
			finish = s.PortraitFinish[uid],
			finishClubs = s.PortraitFinishClubs[uid],
			study = study,
			review = review,
			final = final,
		})
	end
end
