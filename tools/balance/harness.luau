-- Minimal Roblox stubs to load LC MVP data modules offline
local G = setmetatable({}, { __index = getfenv(1) })
local cache = {}
local V3 = {}
V3.__index = V3
local function v3(x, y, z) return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V3) end
V3.__add = function(a, b) return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3.__sub = function(a, b) return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3.__mul = function(a, b) if type(b) == "number" then return v3(a.X * b, a.Y * b, a.Z * b) end return v3(a.X * b.X, a.Y * b.Y, a.Z * b.Z) end
V3.__index = function(t, k)
	if k == "Magnitude" then return math.sqrt(t.X * t.X + t.Y * t.Y + t.Z * t.Z) end
	if k == "Unit" then local m = math.sqrt(t.X * t.X + t.Y * t.Y + t.Z * t.Z) return v3(t.X / m, t.Y / m, t.Z / m) end
	return rawget(V3, k)
end
G.Vector3 = { new = v3, zero = v3(0, 0, 0) }
G.Vector2 = { new = function(x, y) return { X = x, Y = y } end }
G.Color3 = { fromRGB = function(r, g, b) return { r, g, b } end, new = function(r, g, b) return { r, g, b } end }
G.CFrame = { new = function() return {} end, Angles = function() return {} end, lookAt = function() return {} end }
G.UDim2 = { new = function() return {} end, fromScale = function() return {} end }
G.NumberRange = { new = function() return {} end }
G.Enum = setmetatable({}, { __index = function(_, k) return setmetatable({}, { __index = function(_, k2) return k .. "." .. k2 end }) end })
local function mkScript(name)
	local parent = {}
	function parent:WaitForChild(n) return { __mod = n } end
	parent.FindFirstChild = parent.WaitForChild
	return { Parent = parent, Name = name }
end
local function loadModule(name)
	if cache[name] then return cache[name] end
	local src = MODS[name]
	assert(src, "no module " .. name)
	local fn, err = loadstring(src, name)
	assert(fn, err)
	local env = setmetatable({ script = mkScript(name) }, { __index = G })
	setfenv(fn, env)
	local res = fn()
	cache[name] = res
	return res
end
local rs = {}
function rs:WaitForChild(n) return { __mod = n } end
rs.FindFirstChild = rs.WaitForChild
local svc = {
	ReplicatedStorage = rs,
	RunService = { IsStudio = function() return false end, IsServer = function() return true end, IsClient = function() return false end },
	Debris = { AddItem = function() end },
	TweenService = {}, Players = {}, HttpService = {},
}
G.game = { GetService = function(_, n) return svc[n] or setmetatable({}, { __index = function() return function() end end }) end }
G.workspace = {}
local realRequire = require
G.require = function(x)
	if type(x) == "table" and x.__mod then return loadModule(x.__mod) end
	return realRequire(x)
end
G.Instance = { new = function() return setmetatable({}, { __index = function() return function() end end }) end }
G.loadModule = loadModule
G.math = math
