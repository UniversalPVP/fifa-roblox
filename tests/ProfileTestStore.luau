-- Included only in the disposable local place made by build-profile-studio.ps1.
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

assert(RunService:IsStudio() and game.PlaceId == 0, "ProfileTestStore requires an unpublished Studio place")

local Store = {}
local base = "http://127.0.0.1:34879/qa/profile/"

local function request(key: string, method: string, update)
	local response = HttpService:RequestAsync({
		Url = base .. HttpService:UrlEncode(key),
		Method = method,
		Headers = { ["X-Plein-Axe-QA"] = "profile-store", ["Content-Type"] = "application/json" },
		Body = if update then HttpService:JSONEncode(update) else nil,
	})
	if response.StatusCode == 409 then
		return nil, false
	end
	assert(response.Success, string.format("ProfileTestStore HTTP %d: %s", response.StatusCode, response.Body))
	return HttpService:JSONDecode(response.Body), true
end

function Store:GetAsync(key: string)
	local snapshot = request(key, "GET")
	return snapshot.value
end

function Store:UpdateAsync(key: string, transform)
	for _ = 1, 4 do
		local current = request(key, "GET")
		local value = transform(current.value)
		if value == nil then
			return nil
		end
		local updated, written = request(key, "PUT", { version = current.version, value = value })
		if written then
			return updated.value
		end
	end
	error("ProfileTestStore update lost too many concurrent races")
end

return Store
