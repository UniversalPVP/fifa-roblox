-- Each datagram is self-contained, including the joints. Never require the
-- previous pose to decode the next. Five players and the ball fit in 947 bytes.
local Codec = { Header = 37, Stride = 182, Group = 5, World = 128, Joint = 4096 }
local angle = 32767 / math.pi
local function quantized(n)
	return math.clamp(math.round(n), -32767, 32767)
end

function Codec.write(data, i, cf, scale)
	local x, y, z = cf:ToOrientation()
	buffer.writei16(data, i, quantized(cf.X * scale))
	buffer.writei16(data, i + 2, quantized(cf.Y * scale))
	buffer.writei16(data, i + 4, quantized(cf.Z * scale))
	buffer.writei16(data, i + 6, math.round(x * angle))
	buffer.writei16(data, i + 8, math.round(y * angle))
	buffer.writei16(data, i + 10, math.round(z * angle))
end

function Codec.read(data, i, scale)
	local position = Vector3.new(buffer.readi16(data, i), buffer.readi16(data, i + 2), buffer.readi16(data, i + 4))
		/ scale
	return CFrame.fromOrientation(
		buffer.readi16(data, i + 6) / angle,
		buffer.readi16(data, i + 8) / angle,
		buffer.readi16(data, i + 10) / angle
	) + position
end

function Codec.packRig(data, i, visual)
	local frames = visual.frames
	buffer.writeu16(data, i, visual.motionId)
	Codec.write(data, i + 2, frames[1], Codec.World)
	Codec.write(data, i + 62, frames[6], Codec.World)
	-- Encode joint space, never interpolate the hands and feet independently.
	for _, link in visual.motors do
		local joint = frames[link[1]]:ToObjectSpace(frames[link[2]] * link[4])
		Codec.write(data, i + 2 + (link[2] - 1) * 12, joint, Codec.Joint)
	end
end

function Codec.unpackRig(data, i, frames)
	for j = 1, 15 do
		frames[j] = Codec.read(data, i + 2 + (j - 1) * 12, if j == 1 or j == 6 then Codec.World else Codec.Joint)
	end
end

return table.freeze(Codec)
