-- Realistic Damage 1.0.0 by 81hp_ (MIT license), a VISE Luau script for GTA VI.
-- The player's own bullets hit harder, so an unarmoured enemy drops after a few pistol hits instead of a whole
-- magazine. Settings: lib/realistic_damage_config.luau.
--
-- It sets the game's OUTGOING damage multiplier on the player's ped only, per damage type
-- (PED::_SET_DAMAGE_MODIFIER_FOR_DAMAGE_TYPE, CPedDamageModifier+0xE0; VISE docs/re-deep/inventory-weapons-combat-1.0.2.1.md
-- section 4.4). Never PED::_SET_TOTAL_PED_DAMAGE_MODIFIER: that one scales damage the ped TAKES, so on the player it
-- would make enemies kill you faster. Nothing is changed on other peds, so damage you take stays the same.
--
-- The multiplier lives on the ped in memory. A new ped (death and respawn, a save load, a Jason/Lucia switch) starts
-- back at 1.0, so every second we read it back and set it again where it differs. Turned off or unloaded, the ped we
-- touched gets 1.0 again.

local VERSION = "1.0.0"
local SET = "PED::_SET_DAMAGE_MODIFIER_FOR_DAMAGE_TYPE"
local GET = "PED::_GET_DAMAGE_MODIFIER_FOR_DAMAGE_TYPE"
local CHECK_S = 1.0
local MIN_MULT, MAX_MULT = 0.1, 10.0
local MAX_RESET_LOGS = 10 -- the game putting it back to 1.0 is logged this often, then quietly handled

local function log(s: string) vise.log("[realistic-damage] " .. s) end

-- Settings, checked: a typo in the config must not give a wild multiplier or stop the mod with an error.
local function read_config(raw: any): (boolean, number, { number })
	local cfg = if type(raw) == "table" then raw else {}
	if type(raw) ~= "table" then log("config isn't a table; using enabled, 3.0x, bullets") end
	local enabled = cfg.enabled ~= false
	local mult = cfg.multiplier
	if mult == nil then
		mult = 3.0
	elseif type(mult) ~= "number" or mult ~= mult or mult == math.huge or mult == -math.huge then
		log("multiplier must be a number; using 1.0 (game damage) until it's fixed")
		mult = 1.0
	elseif mult < MIN_MULT or mult > MAX_MULT then
		local c = math.clamp(mult, MIN_MULT, MAX_MULT)
		log(string.format("multiplier %.2f is outside %.1f..%.1f; using %.2f", mult, MIN_MULT, MAX_MULT, c))
		mult = c
	end
	local types, seen = {}, {}
	if type(cfg.damage_types) == "table" then
		for _, t in cfg.damage_types do
			if type(t) == "number" and t == math.floor(t) and t >= 0 and t <= 18 and not seen[t] then
				seen[t] = true
				table.insert(types, t)
			elseif seen[t] then
				log("damage type " .. tostring(t) .. " is listed twice; used once")
			else
				log("damage type " .. tostring(t) .. " skipped (must be a whole number 0..18)")
			end
		end
	end
	if #types == 0 then
		if cfg.damage_types ~= nil then log("no usable damage_types; using 4 (BULLET)") end
		types = { 4 }
	end
	return enabled, mult, types
end

local ok_cfg, raw_cfg = pcall(require, "realistic_damage_config")
if not ok_cfg then log("config didn't load (" .. tostring(raw_cfg) .. "); using enabled, 3.0x, bullets") end
local ENABLED, MULT, TYPES = read_config(if ok_cfg then raw_cfg else {})
local WANT = if ENABLED then MULT else 1.0

local function N(name: string, sig: string, ...: any): (boolean, ...any)
	return pcall(vise.native.call, name, sig, ...)
end

local function exists(h: any): boolean
	if not vise.native.handle_valid(h) then return false end
	local ok, e = N("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
	return ok and e == true
end

local applied_to: string? = nil -- the ped whose multiplier we changed
local reset_logs, ped_logs = 0, 0
local MAX_PED_LOGS = 20
local calls_failed = false

-- Puts `value` on each type of `ped` where the game reports something else. Returns how many were set.
local function apply(ped: string, value: number, force: boolean): number
	local n = 0
	for _, t in TYPES do
		local need = force
		if not need then
			local ok, cur = N(GET, "h,i32->f32", ped, t)
			-- An unreadable value counts as wrong: setting it again is harmless.
			need = not ok or type(cur) ~= "number" or math.abs(cur - value) > 0.001
		end
		if need then
			local ok, err = N(SET, "h,i32,f32->", ped, t, value)
			if ok then
				n += 1
			elseif not calls_failed then
				calls_failed = true
				log("setting the multiplier failed: " .. tostring(err))
			end
		end
	end
	return n
end

-- Only runs while the mod is on with a multiplier other than 1.0. Off, it touches nothing, so a mission that sets its
-- own multiplier on the player is left alone (the old version already put 1.0 back when it unloaded).
local function check()
	local ok, me = N("PLAYER::PLAYER_PED_ID", "->h")
	if not ok or not exists(me) then return end -- loading screen, cutscene swap: try again next second
	if me ~= applied_to then
		if applied_to and exists(applied_to) then apply(applied_to :: string, 1.0, true) end
		local first = applied_to == nil
		applied_to = me
		apply(me, WANT, true)
		-- Capped like the reset line: should the handle of one ped ever change between calls, this must not log every second.
		ped_logs += 1
		if ped_logs <= MAX_PED_LOGS then
			log(string.format("%s: %.2fx on damage types %s%s", if first then "on" else "new player ped", WANT,
				table.concat(TYPES, ","), if ped_logs == MAX_PED_LOGS then " (not logged any more)" else ""))
		end
		return
	end
	local n = apply(me, WANT, false)
	if n > 0 and reset_logs < MAX_RESET_LOGS then
		reset_logs += 1
		log(string.format("the game had reset %d type(s); %.2fx set again%s", n, WANT,
			if reset_logs == MAX_RESET_LOGS then " (not logged any more)" else ""))
	end
end

local since = CHECK_S -- check on the first tick
vise.on_tick(function(dt: number)
	if WANT == 1.0 then return end
	since += dt
	if since < CHECK_S then return end
	since = 0
	check()
end)

vise.on_unload(function(reason)
	-- Natives can't run at "shutdown"; the game is closing then and the ped goes with it.
	if reason ~= "shutdown" and applied_to and exists(applied_to) then
		apply(applied_to :: string, 1.0, true)
	end
	applied_to = nil
end)

log(string.format("v%s loaded: %s, %.2fx, damage types %s", VERSION, if ENABLED then "on" else "OFF (1.0x)", MULT,
	table.concat(TYPES, ",")))
