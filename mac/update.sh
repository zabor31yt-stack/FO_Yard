# Puts a new version of the maps, rules and pictures into the game installed by install.sh; the programs stay as they are.
# Takes the newest yard-update from Downloads. No exclamation marks here: the whole text can be pasted into Terminal.
bash <<'END'
home="$HOME/Library/Application Support/Yard"; job="$HOME/Library/LaunchAgents/local.yard.plist"; me="gui/$(id -u)"
new=$(ls -td "$HOME"/Downloads/yard-update* 2>/dev/null | head -1)
[ -f "$home/game/server" ] || { echo "PROBLEM: the game is not installed, use install.sh first"; exit 1; }
[ -e "$new" ] || { echo "PROBLEM: no yard-update in Downloads"; exit 1; }
rm -rf "$home.new" "$home.part"
if [ -d "$new" ]; then cp -R "$new" "$home.part"; else unzip -q "$new" -d "$home.part"; fi
from=$(dirname "$(find "$home.part" -type d -name Baking | head -1)")
[ -f "$from/web/Resources-0.data" ] || { echo "PROBLEM: yard-update is damaged"; exit 1; }
cp -R "$home" "$home.new"
rm -rf "$home.new/game/Baking"
cp -R "$from/Baking" "$from/web" "$home.new/game/"
# the programs know the number of the build they came from
cp "$home/game/Baking/Resources.build-hash" "$home.new/game/Baking/"
rm -rf "$home.part"
xattr -dr com.apple.quarantine "$home.new" 2>/dev/null
start() {
  launchctl bootstrap "$me" "$job"
  for i in $(seq 60); do nc -z 127.0.0.1 8090 && nc -z 127.0.0.1 4011 && return 0; sleep 0.5; done 2>/dev/null
  return 1
}
launchctl bootout "$me/local.yard" 2>/dev/null; sleep 3
rm -rf "$home.old"; mv "$home" "$home.old"; mv "$home.new" "$home"
if start; then echo "READY: http://localhost:8090"; open http://localhost:8090; exit 0; fi
tail -20 "$home/game/server.out"
launchctl bootout "$me/local.yard" 2>/dev/null; sleep 3
rm -rf "$home.new"; mv "$home" "$home.new"; mv "$home.old" "$home"; start
echo "PROBLEM: the new version did not start, the previous one is back"
END
