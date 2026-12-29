#!/usr/bin/env bash
set -euo pipefail
mkdir -p out
exec > >(tee out/build.log) 2>&1
bt="${ANDROID_HOME:?}/build-tools/36.1.0"
godot --headless --editor --quit
godot --headless -s tests/bake107.gd
godot --headless --editor --import
for file in *.gd tests/*.gd; do godot --headless --check-only -s "$file"; done
godot --headless --fixed-fps 60 -s tests/check.gd | tee out/tests.log
grep -q '^FAILURES 0' out/tests.log
godot --headless -s tests/world.gd | tee out/world.log
grep -q "^WORLD FAILURES 0" out/world.log
godot --headless --fixed-fps 60 -s tests/square.gd | tee out/square.log
grep -q "^SQUARE FAILURES 0" out/square.log
godot --headless --fixed-fps 60 -s tests/budget.gd | tee out/budget.log
grep -q "^BUDGET FAILURES 0" out/budget.log
godot --headless --fixed-fps 60 -s tests/character.gd | tee out/character.log
grep -q "^CHARACTER FAILURES 0" out/character.log
godot --headless --fixed-fps 60 -s tests/gait.gd | tee out/gait.log
godot --headless --fixed-fps 60 -s tests/controller_cost.gd | tee -a out/gait.log
test "$(grep -c '^GAIT ' out/gait.log)" -eq 3
godot --headless --fixed-fps 60 -s tests/living.gd | tee out/living.log
grep -q "^CITY FAILURES 0" out/living.log
godot --headless --fixed-fps 60 -s tests/driving.gd | tee out/driving.log
grep -q "^DRIVING FAILURES 0" out/driving.log
for suite in traffic people models weather; do
  godot --headless --fixed-fps 60 -s "tests/${suite}7.gd" 2>&1 | tee "out/${suite}7.log"
  grep -q "^${suite^^} FAILURES 0" "out/${suite}7.log"
  if grep -E "SCRIPT ERROR|^ERROR:" "out/${suite}7.log"; then exit 1; fi
done
godot --headless --fixed-fps 60 -s tests/life8.gd 2>&1 | tee out/life8.log
grep -q "^LIFE FAILURES 0" out/life8.log
if grep -E "SCRIPT ERROR|^ERROR:" out/life8.log; then exit 1; fi
godot --headless -s tests/light81.gd 2>&1 | tee out/light81.log
grep -q "^LIGHT FAILURES 0" out/light81.log
if grep -E "SCRIPT ERROR|^ERROR:" out/light81.log; then exit 1; fi
godot --headless --fixed-fps 60 -s tests/combat9.gd 2>&1 | tee out/combat9.log
grep -q "^COMBAT FAILURES 0" out/combat9.log
if grep -E "SCRIPT ERROR|^ERROR:" out/combat9.log; then exit 1; fi
for suite in vehicles92 turn92 interaction93 district94 streets95 interactive96 blocks97 take97 sandbox98 city99 world010; do
  godot --headless --fixed-fps 60 -s "tests/${suite}.gd" 2>&1 | tee "out/${suite}.log"
  if grep -E "SCRIPT ERROR|^ERROR:" "out/${suite}.log"; then exit 1; fi
done
grep -q "^DISTRICT FAILURES 0" out/district94.log
grep -q "^INTERACTION FAILURES 0" out/interaction93.log
grep -q "^VEHICLES FAILURES 0" out/vehicles92.log
grep -q "^BLOCKS FAILURES 0" out/blocks97.log
grep -q "^TAKE FAILURES 0" out/take97.log
grep -q "^SANDBOX FAILURES 0" out/sandbox98.log
grep -q "^CITY99 FAILURES 0" out/city99.log
grep -q "^WORLD010 FAILURES 0" out/world010.log
test "$(grep -c '^TURN ' out/turn92.log)" -eq 2
for suite in optics123 blend107 stride advanced bench101 immersive cost102 interiors walk103 power105 fleet105 show106 show107; do
  godot --headless --fixed-fps 60 -s "tests/${suite}.gd" 2>&1 | tee "out/${suite}.log"
  if grep -E "SCRIPT ERROR|^ERROR:" "out/${suite}.log"; then exit 1; fi
done
grep -q "^OPTICS FAILURES 0" out/optics123.log
grep -q "^IMMERSIVE FAILURES 0" out/immersive.log
grep -q "^INTERIORS FAILURES 0" out/interiors.log
grep -q "^WALK FAILURES 0" out/walk103.log
grep -q "^POWER FAILURES 0" out/power105.log
grep -q "^FLEET FAILURES 0" out/fleet105.log
grep -q "^ADVANCED FAILURES 0" out/advanced.log
grep -q "^BLEND matched 4590" out/blend107.log
grep -q "^STRIDE FAILURES 0" out/stride.log
godot --headless --fixed-fps 60 -s tests/performance124.gd 2>&1 | tee out/performance124.log
grep -q "^PERFORMANCE124 FAILURES 0" out/performance124.log
if grep -E "SCRIPT ERROR|^ERROR:" out/performance124.log; then exit 1; fi
godot --headless -s tests/profile_world.gd | tee out/profile.log
godot --headless --export-release Android out/raw.apk
apk=out/December51-012.4.apk
if [[ -z "${KEYSTORE:-}" ]]; then
  KEYSTORE=$(mktemp -d)/test.jks
  keytool -genkeypair -keystore "$KEYSTORE" -alias test -storepass android -keypass android -dname CN=December51 -keyalg RSA -validity 10000
fi
"$bt/zipalign" -f -P 16 4 out/raw.apk out/aligned.apk
"$bt/apksigner" sign --ks "$KEYSTORE" --ks-pass pass:android --out "$apk" out/aligned.apk
"$bt/apksigner" verify --verbose "$apk"
"$bt/zipalign" -c -P 16 4 "$apk"
"$bt/aapt2" dump badging "$apk" >out/badging.log
grep -Fx "native-code: 'arm64-v8a'" out/badging.log
if grep -q android.permission.INTERNET out/badging.log; then exit 1; fi
(cd out && sha256sum December51-012.4.apk > December51-012.4.apk.sha256)
