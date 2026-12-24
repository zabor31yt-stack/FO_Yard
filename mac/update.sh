# Puts the version next to this file into the game installed by install.sh; the server program and its key stay as they are.
# Usage: bash yard-update-N/update.sh
home="$HOME/Library/Application Support/Yard"; job="$HOME/Library/LaunchAgents/local.yard.plist"; me="gui/$(id -u)"
from=$(cd "$(dirname "$0")" && pwd)
[ -f "$home/game/server" ] || { echo "PROBLEM: the game is not installed, use install.sh first"; exit 1; }
[ -f "$from/Baking/Resources.build-hash" ] && [ -f "$from/web/FOMM_Client.wasm" ] || { echo "PROBLEM: this folder is damaged"; exit 1; }
# the game page talks only to servers whose public key it knows
key=$(tr -d '[:space:]' < "$home/game/Workspace/TutorialChannel.pub")
[ ${#key} = 64 ] && grep -aq "$key" "$from/Baking/Metadata/(Root).fomain-client" || { echo "PROBLEM: this version was made for another server key: $key"; exit 1; }
rm -rf "$home.new"
cp -R "$home" "$home.new"
rm -rf "$home.new/game/Baking" "$home.new/game/web"
cp -R "$from/Baking" "$from/web" "$home.new/game/"
# the server knows the number of the build it came from
cp "$home/game/Baking/Resources.build-hash" "$home.new/game/Baking/"
xattr -dr com.apple.quarantine "$home.new" 2>/dev/null
start() {
  launchctl bootstrap "$me" "$job"
  for i in $(seq 40); do sleep 0.5; grep -q "Start server complete" "$home/game/server.out" && nc -z 127.0.0.1 8090 && nc -z 127.0.0.1 4011 && return 0; done 2>/dev/null
  return 1
}
launchctl bootout "$me/local.yard" 2>/dev/null; sleep 3
rm -f "$home.new/game/server.out"
rm -rf "$home.older"; [ -d "$home.old" ] && mv "$home.old" "$home.older"
mv "$home" "$home.old"; mv "$home.new" "$home"
if start; then echo "READY: http://localhost:8090"; open http://localhost:8090; exit 0; fi
tail -20 "$home/game/server.out"
launchctl bootout "$me/local.yard" 2>/dev/null; sleep 3
rm -rf "$home.broken"; mv "$home" "$home.broken"; mv "$home.old" "$home"; start
echo "PROBLEM: the new version did not start, the previous one is back"
