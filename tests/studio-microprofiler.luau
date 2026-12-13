-- Studio MCP only. Read an independent buffer after sampling (not a live iterator).
local L = require("@rbx/LibMP")
local ctl = L.Control
assert(ctl:IsBackendReady() and ctl:SetFrameLimit(128), "MicroProfiler indisponible")
ctl:EnableProfiler(true)
ctl:EnableCapture(true)
task.wait(2.6)
local captured, buf = pcall(function()
	return ctl:CaptureToBufferSync()
end)
ctl:EnableProfiler(false)
assert(captured, tostring(buf))
local sess = L.Session.OpenFromBuffer(buf)
assert(sess and sess:IsValid(), "Capture illisible")
local low, high = sess:GetFrameIdMin(), sess:GetFrameIdMax()
local global = sess:FetchGlobalDesc()
local iterator = sess:CreateLogIterator()
local timers = sess:FindTimerIds("PleinAxe*|*Present*|RenderPrepare|RenderPerform|physicsStepped|*NetworkReceive*")
iterator:Configure({ SkipEvents = true, EmitThreadFrameEnd = true, TimerIds = timers })
local function iterateLogFrameLocal(session, iter, startFrame, endFrame, process_scope)
	local iterState = iter:GetState()
	iter:RewindTo(startFrame, endFrame)
	while iter:Step() do
		if iterState:IsThreadFrameEnd() then
			local exitTimestamp = iterState:Timestamp()
			local maxLocalDepth = iterState:ThreadStackDepth()
			if maxLocalDepth > 0 then
				for localDepth = maxLocalDepth - 1, 0, -1 do
					local el = iter:GetCurrentThreadStackElement(localDepth)
					if el then
						process_scope(
							iterState:FrameId(),
							iterState:ThreadId(),
							localDepth,
							el:EnterTimerId(),
							el:EnterTimestampFrameLocal(),
							exitTimestamp
						)
					end
				end
			end
		elseif iterState:IsExit() and not iterState:ThreadStackWasOverflowed() then
			local depth = iterState:ThreadStackDepth()
			local enterTimestamp
			if not iterState:ThreadStackIsUnderflowed() then
				local el = iter:GetCurrentThreadStackElement(depth)
				enterTimestamp = el:EnterTimestampFrameLocal()
			else
				local frameDesc = session:FetchFrameDesc(iterState:FrameId())
				enterTimestamp = if iterState:IsGpuThread() then frameDesc.TickStartGpu else frameDesc.TickStartCpu
			end
			process_scope(
				iterState:FrameId(),
				iterState:ThreadId(),
				depth,
				iterState:TimerId(),
				enterTimestamp,
				iterState:Timestamp()
			)
		end
	end
end
local all = {}
local n = high - low - 1
assert(n > 0, "Capture trop courte")
local gpu = sess:GetThreadIdGpu()
iterateLogFrameLocal(sess, iterator, low, high, function(frame, thread, _, timer, start, finish)
	if frame == low or frame == high then
		return
	end
	local name = sess:FetchTimerDesc(timer).TimerName
	local ms = (finish - start) * (if thread == gpu then global.TickToMsGpu else global.TickToMsCpu)
	local rec = all[name] or { calls = 0, total = 0, max = 0 }
	rec.calls += 1
	rec.total += ms
	rec.max = math.max(ms, rec.max)
	all[name] = rec
end)
for _, rec in all do
	rec.meanUs = math.round(1000 * rec.total / rec.calls)
	rec.frameUs = math.round(1000 * rec.total / n)
	rec.maxUs = math.round(1000 * rec.max)
	rec.max, rec.total = nil, nil
end
return { frames = n, scopes = all }
