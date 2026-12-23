-- Appended after realistic_damage.luau by run.sh; CASE is set by run.sh.
local S = require("shim"); local W = S.W
local SET = "PED::_SET_DAMAGE_MODIFIER_FOR_DAMAGE_TYPE"
local function check(ok, what) vise.log((if ok then "CHECK ok   " else "CHECK FAIL ") .. CASE .. ": " .. what) end
local function m(h, t) return (W.mods[h] or {})[t] end
local function only_known()
	for _, c in W.calls do
		if c.n == "PED::_SET_TOTAL_PED_DAMAGE_MODIFIER" then return false end
		if c.n == SET and not c.player and c.args[3] ~= 1.0 then return false end -- non-1.0 only ever on the player
	end
	return true
end
local A = W.me

if CASE == "main" then
	S.run(0.05)
	check(m(A, 4) == 3.0, "first tick: 3x on BULLET")
	check(m(A, 2) == nil and m(A, 7) == nil and m(A, 3) == nil, "melee, explosive, type 3 untouched")
	local sets, logs = S.count(SET), #W.logs
	S.run(120)
	check(S.count(SET) == sets, "2 minutes steady: no extra sets")
	check(#W.logs == logs, "2 minutes steady: no log lines")
	-- death / respawn on the same handle: the game puts 1.0 back
	W.mods[A][4] = 1.0; S.run(1.1)
	check(m(A, 4) == 3.0, "reset by the game: set again within a second")
	check(#W.logs == logs + 1, "reset logged once")
	for _ = 1, 15 do W.mods[A][4] = 1.0; S.run(1.1) end
	check(#W.logs == logs + 10, "reset log capped at 10")
	check(m(A, 4) == 3.0, "still 3x after many resets")
	-- loading screen: no player ped
	W.me = S.none; S.run(3)
	check(true, "no ped: no error")
	-- Jason/Lucia switch: new player ped, the old one stays in the world
	local B = string.rep("B", 16); W.alive[B] = true; W.me = B; S.run(1.1)
	check(m(B, 4) == 3.0 and m(A, 4) == 1.0, "switch: new ped 3x, old ped back to 1.0")
	-- old ped despawned before the next switch
	local C = string.rep("C", 16); W.alive[C] = true; W.alive[B] = nil; W.me = C
	local before = #W.calls; S.run(1.1)
	local touchedB = false
	for i = before + 1, #W.calls do local c = W.calls[i]; if c.n == SET and c.args[1] == B then touchedB = true end end
	check(m(C, 4) == 3.0 and not touchedB, "old ped gone: not touched, new ped 3x")
	-- getter broken: still set, no error
	W.get_breaks = true; W.mods[C][4] = 1.0; S.run(1.1); W.get_breaks = false
	check(m(C, 4) == 3.0, "unreadable value: set anyway")
	check(only_known(), "never the incoming-damage native, never non-1.0 on another ped")
	S.unload("reload")
	check(m(C, 4) == 1.0, "unload (reload): back to 1.0")
	local n = #W.calls; S.unload("shutdown")
	check(#W.calls == n, "shutdown: no natives")
elseif CASE == "off" then
	S.run(10)
	check(S.count(SET) == 0, "disabled: never sets")
	check(S.count("PLAYER::PLAYER_PED_ID") == 0, "disabled: no native calls at all")
	S.unload("removed")
	check(S.count(SET) == 0, "disabled: unload touches nothing")
elseif CASE == "bad" then
	S.run(5)
	check(S.count(SET) == 0, "multiplier 'abc': treated as 1.0, nothing set")
	local warned = false; for _, l in W.logs do if string.find(l, "must be a number") then warned = true end end
	check(warned, "bad multiplier logged")
elseif CASE == "clamp" then
	S.run(1)
	check(m(A, 4) == 10.0 and m(A, 3) == 10.0, "50x clamped to 10x on types 3 and 4")
	check(m(A, 99) == nil, "type 99 skipped")
	local n = 0; for _, c in W.calls do if c.n == SET then n += 1 end end
	check(n == 2, "duplicate type 4 set once")
elseif CASE == "noconfig" then
	S.run(1)
	check(m(A, 4) == 3.0, "missing config: defaults 3x bullets")
end
if CASE ~= "main" then for i, l in W.logs do if i <= 8 then vise.log("  log: " .. l) end end end
vise.log("DRIVE DONE")
