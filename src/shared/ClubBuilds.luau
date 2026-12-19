-- Appearance only. Measurements and sources in ASSET_LICENSES.md.
-- The four tailoring factors are art direction relative to a neutral rig,
-- not estimates of the player's anatomical dimensions or playing stats.
local profiles = {
	J1390649 = { cm = 178, kg = 68, trunk = 0.958, upper = 0.874, thigh = 0.961, calf = 0.943 },
	J342229 = { cm = 178, kg = 75, trunk = 0.969, upper = 0.885, thigh = 1.003, calf = 0.974 },
	["S137-07"] = { cm = 185, kg = 80, trunk = 0.975, upper = 0.875, thigh = 0.971, calf = 0.949 },
	J418560 = { cm = 195, kg = 94, trunk = 0.946, upper = 0.87, thigh = 0.976, calf = 0.949 },
}
local Builds = {}
function Builds.fit(portrait, body)
	local p = profiles[portrait.uid]
	local key = portrait.section
	if not p and key then
		local shoulder, arm, thigh, calf = key:byte(8, 11)
		p = {
			cm = tonumber(key:sub(3, 5)),
			kg = tonumber(key:sub(6, 7)),
			trunk = 0.966 + (shoulder - 65) * 0.00165,
			upper = 0.891 + (arm - 65) * 0.00172,
			thigh = 0.982 + (thigh - 65) * 0.00235,
			calf = 0.963 + (calf - 65) * 0.0021,
			estimatedHeight = key:sub(2, 2) == "P",
			estimatedMass = true,
		}
	end
	if not p then
		return nil
	end
	-- Model:ScaleTo already scales every distance. Apply only a small
	-- residual for mass relative to stature; do not scale shoulders twice.
	local density = math.clamp((p.kg / (p.cm * 0.01) ^ 2 - 23.5) * 0.015, -0.05, 0.05)
	local trunk, upper = p.trunk + density, p.upper + density
	local scale = p.cm / 182
	local waist = 0.954 + density
	local base = portrait.baseMorph
	if base then
		-- The local inspection gallery can still preview relative edits.
		local d = portrait.morph
		local delta = (d.mass - base.mass) * 0.0041 + (d.girth - base.girth) * 0.0057
		waist += delta
		trunk += delta + (d.shoulder - base.shoulder) * 0.009
		upper += delta + (d.muscle - base.muscle) * 0.0076
		scale += (d.height - base.height) * 2 / 182
	end
	body.scale = math.clamp(scale, 160 / 182, 205 / 182)
	body.breadth = math.clamp(waist, 0.89, 1.12)
	body.width = math.clamp(upper, 0.84, 1.12)
	body.chest = math.clamp(trunk, 0.87, 1.14)
	body.shoulder = (body.chest - 1) * 0.411
	body.physique = {
		neck = 1,
		trunk = body.chest,
		upper = body.width,
		thigh = p.thigh + density,
		calf = p.calf + density,
		foot = 1 + density * 0.4,
	}
	return p
end
return table.freeze(Builds)
