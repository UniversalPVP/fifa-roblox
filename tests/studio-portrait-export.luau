-- Gallery client, after studio-portrait-angles. Read QA267Dump in numeric name order.
assert(not workspace:FindFirstChild("QA267Dump"), "Read the previous export before requesting another one")
local a = workspace.Pilot265.A.PrimaryPart
local function pack(b)
	return buffer.tostring(game:GetService("EncodingService"):Base64Encode(b))
end
local function tex(c)
	if not c or not c.Object then
		return
	end
	local img = c.Object
	return { img.Size.X, img.Size.Y, pack(img:ReadPixelsBuffer(Vector2.zero, img.Size)) }
end
local arr = {}
for _, p in a:GetChildren() do
	if p:IsA("MeshPart") then
		local m = game:GetService("AssetService"):CreateEditableMeshAsync(p.MeshContent)
		local vs = m:GetVertices()
		local fs = m:GetFaces()
		local ids = {}
		local vb = buffer.create(#vs * 12)
		local fb = buffer.create(#fs * 3 * 13)
		local rel = a.CFrame:ToObjectSpace(p.CFrame)
		for i, id in vs do
			ids[id] = i - 1
			local v = rel * (m:GetPosition(id) * (p.Size / p.MeshSize))
			local k = (i - 1) * 12
			buffer.writef32(vb, k, v.X)
			buffer.writef32(vb, k + 4, v.Z)
			buffer.writef32(vb, k + 8, v.Y)
		end
		for i, f in fs do
			local verts = m:GetFaceVertices(f)
			local uvs = m:GetFaceUVs(f)
			local cs = m:GetFaceColors(f)
			for j = 1, 3 do
				local k = ((i - 1) * 3 + j - 1) * 13
				local ri = 4 - j
				local c = cs[ri] and m:GetColor(cs[ri]) or Color3.new(1, 1, 1)
				local uv = uvs[ri] and m:GetUV(uvs[ri]) or Vector2.zero
				buffer.writeu16(fb, k, ids[verts[ri]])
				buffer.writef32(fb, k + 2, uv.X)
				buffer.writef32(fb, k + 6, 1 - uv.Y)
				buffer.writeu8(fb, k + 10, math.round(c.R * 255))
				buffer.writeu8(fb, k + 11, math.round(c.G * 255))
				buffer.writeu8(fb, k + 12, math.round(c.B * 255))
			end
		end
		local s = p:FindFirstChildOfClass("SurfaceAppearance")
		table.insert(arr, {
			name = p.Name,
			v = pack(vb),
			f = pack(fb),
			tint = s and s.Color:ToHex() or p.Color:ToHex(),
			overlay = s and s.AlphaMode == Enum.AlphaMode.Overlay and s.ColorMapContent ~= Content.none,
			tex = tex(s and s.ColorMapContent or p.TextureContent),
			rough = tex(s and s.RoughnessMapContent),
			normal = tex(s and s.NormalMapContent),
		})
		m:Destroy()
	end
end
local b = pack(
	game:GetService("EncodingService")
		:CompressBuffer(buffer.fromstring(game.HttpService:JSONEncode(arr)), Enum.CompressionAlgorithm.Zstd, 7)
)
local folder = Instance.new("Folder")
folder.Name = "QA267Dump"
for i = 1, #b, 98000 do
	local v = Instance.new("StringValue")
	v.Name = tostring(i)
	v.Value = b:sub(i, i + 97999)
	v.Parent = folder
end
folder.Parent = workspace
return #b
