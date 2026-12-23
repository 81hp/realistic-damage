-- Realistic Damage settings. Save this file while the game runs and VISE reloads the mod within a second or two.
return {
	-- false = mod off: your guns do the game's normal damage again (1.0x).
	enabled = true,

	-- How much harder YOUR bullets hit. 1.0 = the game's own damage, 3.0 = three times. Allowed: 0.1 to 10.
	-- 3.0 is a first guess (no ped health or weapon damage numbers are known for this build).
	-- Too spongy still: raise it. Enemies drop from one or two hits: lower it.
	multiplier = 3.0,

	-- Which damage types get the multiplier (the game's eDamageType numbers):
	--   4 = BULLET (normal guns). 3 = an unnamed type; add it if 4 alone changes nothing: { 3, 4 }.
	--   2 = MELEE, 5 = BULLET_RUBBER, 7 = EXPLOSIVE, 8 = FIRE are left out on purpose.
	damage_types = { 4 },
}
