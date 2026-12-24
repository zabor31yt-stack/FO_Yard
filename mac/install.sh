# Installs or updates the game on this Mac: the newest yard-demo-mac in Downloads becomes http://localhost:8090.
# The game waits in the background and starts together with the computer.
set -e
home="$HOME/Library/Application Support/Yard" job="$HOME/Library/LaunchAgents/local.yard.plist" me="gui/$(id -u)"
new=$(ls -td "$HOME"/Downloads/yard-demo-mac* 2>/dev/null | head -1)
[ -n "$new" ] || { echo "Download yard-demo-mac first."; exit 1; }
rm -rf "$home.new"
if [ -d "$new" ]; then cp -R "$new" "$home.new"; else unzip -q "$new" -d "$home.new"; fi
[ -f "$home.new/game/server" ] || { echo "This is not the game: $new"; exit 1; }
xattr -dr com.apple.quarantine "$home.new" 2>/dev/null || true
chmod +x "$home.new/game/server" "$home.new/game/page-server"
cat > "$home.new/run.sh" <<'R'
cd "$(dirname "$0")/game" || exit 1
trap 'kill $(jobs -p) 2>/dev/null' EXIT
trap 'exit 0' TERM INT
# a calmer clock: without it the waiting server takes a fifth of a processor core
./server -ApplyConfig FOnlineMinimalMultiplayer.fomain -Baking.PrebakeOnStartup False -Server.FrameTimePeriodNs 5000000 > server.out 2>&1 & game=$!
./page-server web 8090 & page=$!
while kill -0 $game && kill -0 $page; do sleep 5 & wait $!; done 2>/dev/null
R
launchctl bootout "$me/local.yard" 2>/dev/null || true
pkill -f "yard-demo-mac/Start.command" || true
for i in $(seq 40); do nc -z 127.0.0.1 8090 || nc -z 127.0.0.1 4011 || break; sleep 0.5; done 2>/dev/null
rm -rf "$home"; mv "$home.new" "$home"
mkdir -p "$(dirname "$job")"
cat > "$job" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>local.yard</string>
<key>ProgramArguments</key><array><string>/bin/bash</string><string>$home/run.sh</string></array>
<key>RunAtLoad</key><true/><key>KeepAlive</key><true/>
</dict></plist>
P
launchctl bootstrap "$me" "$job"
for i in $(seq 60); do
  if nc -z 127.0.0.1 8090 && nc -z 127.0.0.1 4011; then echo "READY: http://localhost:8090"; open http://localhost:8090; exit 0; fi
  sleep 0.5
done 2>/dev/null
echo "The game did not start:"; tail -20 "$home/game/server.out"; exit 1
