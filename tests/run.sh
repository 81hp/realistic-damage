#!/usr/bin/env bash
# Runs realistic_damage.luau against tests/shim.luau (a fake game) in VISE's
# offline Luau host, once per config case. Needs a VISE build and source tree:
#   VISE_DIR       VISE source checkout (scripts/lib, profiles/natives.1.0.2.1.json)
#   VISE_MOD_TEST  vise-mod-test.exe from that build (hosts/mod-test)
#   VISE_LUAU_ASI  vise-luau.asi from that build (plugins/luau)
# Usage: bash tests/run.sh <empty work dir outside the repo>
set -e
cd "$(dirname "$0")/.."
OUT=$1
[ -n "$OUT" ] || { echo "usage: run.sh <work dir>"; exit 2; }
for v in VISE_DIR VISE_MOD_TEST VISE_LUAU_ASI; do
	[ -n "${!v}" ] || { echo "set $v (see the top of this file)"; exit 2; }
done
case_dir(){ # name, config text (empty = no config file)
	local d="$OUT/$1"; rm -rf "$d"; mkdir -p "$d/lib" "$d/tests"; cp tests/shim.luau "$d/lib/shim.luau"
	[ -n "$2" ] && printf '%s\n' "$2" > "$d/lib/realistic_damage_config.luau"
	printf 'local T = require("vise_test")\nT.test("run", function() T.wait(30000); T.logged("DRIVE DONE"); T.equal(T.log_count("CHECK FAIL"), 0) end)\n' > "$d/tests/a.test.luau"
	{ printf 'local vise = require("shim").vise '; cat mod/scripts/realistic_damage.luau
	  printf '\ndo local vise = getmetatable(vise).__index\nlocal CASE = "%s"\nlocal began = false vise.on_tick(function() if began then return end began = true \n' "$1"
	  cat tests/drive.luau; printf '\nend)\nend\n'; } > "$d/realistic_damage.luau"
}
CASES="main off bad clamp noconfig"
case_dir main "$(cat mod/scripts/lib/realistic_damage_config.luau)"
case_dir off 'return { enabled = false, multiplier = 3.0, damage_types = { 4 } }'
case_dir bad 'return { enabled = true, multiplier = "abc" }'
case_dir clamp 'return { multiplier = 50, damage_types = { 3, 4, 4, 99 } }'
case_dir noconfig ''
for t in $CASES; do
	( "$VISE_MOD_TEST" "$OUT/$t" --plugin "$VISE_LUAU_ASI" --lib "$VISE_DIR/scripts/lib" \
		--natives "$VISE_DIR/profiles/natives.1.0.2.1.json" --seconds 600 --verbose > "$OUT/$t.log" 2>&1 || true ) &
done
wait
fail=0
for t in $CASES; do
	echo "== $t"
	grep -E "CHECK|DONE|rror|FAIL|passed|log:" "$OUT/$t.log" | sed 's/.*CHECK/CHECK/; s/.*  log:/  log:/' | cut -c1-200
	grep -q "DRIVE DONE" "$OUT/$t.log" || { echo "!! $t: did not finish"; fail=1; }
	! grep -q "CHECK FAIL" "$OUT/$t.log" || fail=1
done
[ $fail = 0 ] && echo "ALL CASES OK" || { echo "SOME CASES FAILED"; exit 1; }
