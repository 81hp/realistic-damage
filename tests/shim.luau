-- Fake game for realistic_damage.luau: peds, their per-type outgoing multipliers, and a record of every native call.
local real = vise
local none = string.rep("\0", 16)
local W = { me = string.rep("A", 16), alive = {}, mods = {}, calls = {}, logs = {} }
W.alive[W.me] = true
local S = { W = W }
local function mods(h) W.mods[h] = W.mods[h] or {}; return W.mods[h] end
local F = {
	["PLAYER::PLAYER_PED_ID"] = function() return W.me end,
	["ENTITY::DOES_ENTITY_EXIST"] = function(h) return W.alive[h] == true end,
	["PED::_GET_DAMAGE_MODIFIER_FOR_DAMAGE_TYPE"] = function(h, t)
		if W.get_breaks then error("get broke") end
		return mods(h)[t] or 1.0
	end,
	["PED::_SET_DAMAGE_MODIFIER_FOR_DAMAGE_TYPE"] = function(h, t, v) mods(h)[t] = v end,
}
S.vise = setmetatable({
	log = function(s) table.insert(W.logs, s) end,
	native = {
		call = function(n, sig, ...)
			table.insert(W.calls, { n = n, sig = sig, args = { ... }, player = (select(1, ...) == W.me) })
			local f = F[n]; if not f then error("unexpected native " .. n) end
			return f(...)
		end,
		handle_valid = function(h) return type(h) == "string" and #h == 16 and h ~= none end,
	},
	on_tick = function(f) S.tick = f end, on_unload = function(f) S.unload = f end,
}, { __index = real })
function S.run(sec) for _ = 1, math.floor(sec * 20 + 0.5) do S.tick(0.05) end end
function S.count(name) local n = 0; for _, c in W.calls do if c.n == name then n += 1 end end return n end
S.none = none
return S
