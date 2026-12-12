-- The small replay window uses a WorldModel. A single static shell replaces
-- thousands of live spectators. The full-screen replay uses the real ground.
local Shared = game:GetService("ReplicatedStorage").PleinAxe
local Plan = require(Shared.StadiumPlan)
local Mesh = require(script.Parent.VenueMesh)
local C, R = CFrame.new, Color3.fromRGB
local Inset = {}
local shells = {}
function Inset.prepare(id)
	shells[id] = Mesh:bake("Fond du ralenti " .. id, function(g)
		local stone, iron = R(144, 144, 133), R(54, 63, 69)
		local tone = ({ R(28, 114, 208), R(163, 64, 40), R(176, 45, 38), R(44, 59, 94), R(32, 77, 83) })[id]
		g:box(C(0, -1.2, 0), 980, 1, 980, R(61, 99, 53))
		g:box(C(0, -0.52, 0), 254, 0.5, 174, R(76, 88, 79))
		for i, st in Plan.stands do
			g:box(st.frame * C(0, 1, -7), st.length, 2, 0.52, tone)
			for j = 1, st.count do
				local tile = Plan.place(st, j)
				local rows = Plan.rows(id, i, j)
				if rows == 0 then
					g:box(tile * C(0, 7, 37), st.width, 16, 10, R(61, 91, 66))
				else
					local y, z = Plan.row(rows)
					g:box(tile * C(0, y * 0.5, z * 0.5) * CFrame.Angles(-0.51, 0, 0), st.width, 2, z * 1.16, iron)
					for row = 1, rows, 2 do
						local height, depth = Plan.row(row)
						g:box(
							tile * C(0, height + 1, depth),
							st.width - 2.8,
							2.7,
							4.7,
							if (j + row) % 3 == 0 then tone else R(61, 85, 100)
						)
					end
					g:box(tile * C(0, y + 3, z + 2), st.width, 1.3, 5, stone)
				end
			end
		end
		if id >= 2 and id <= 4 then
			for k, frame in Plan.corners do
				local y, z = Plan.row(Plan.cornerRows(id, k))
				for j = 1, 6 do
					local a, b = (j - 1) / 6, j / 6
					g:face(
						frame * Plan.arc(a, 0, 0),
						frame * Plan.arc(a, y + 3, z),
						frame * Plan.arc(b, y + 3, z),
						frame * Plan.arc(b, 0, 0),
						tone
					)
					g:bar(frame * Plan.arc(a, y + 3, z), frame * Plan.arc(b, y + 3, z), 1.2, stone)
				end
			end
		end
	end)
end
function Inset.attach(field, arena)
	local root = arena:FindFirstChild("Enceinte")
	local template = root and shells[root:GetAttribute("Id")]
	if template then
		Mesh.put(template, field, CFrame.identity)
	end
end
return Inset
