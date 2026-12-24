# Installs or updates the game on this Mac: the newest yard-demo-mac in Downloads opens at http://localhost:8090
# No exclamation marks here: the whole text can be pasted into Terminal.
home="$HOME/Library/Application Support/Yard"; job="$HOME/Library/LaunchAgents/local.yard.plist"; me="gui/$(id -u)"
new=$(ls -td "$HOME"/Downloads/yard-demo-mac* 2>/dev/null | head -1)
rm -rf "$home.new"
if [ -d "$new" ]; then cp -R "$new" "$home.new"; else unzip -q "$new" -d "$home.new"; fi
[ -f "$home.new/game/server" ] || { echo "PROBLEM: no yard-demo-mac in Downloads"; exit 1; }
xattr -dr com.apple.quarantine "$home.new"
# the installed server keeps its key: every build of the game page knows it
if [ -f "$home/game/Workspace/TutorialChannel.key" ] && grep -aq "$(cat "$home/game/Workspace/TutorialChannel.pub")" "$home.new/game/Baking/Metadata/(Root).fomain-client"; then cp -p "$home"/game/Workspace/TutorialChannel.* "$home.new/game/Workspace/"; fi
chmod +x "$home.new/game/server" "$home.new/game/page-server"
cat > "$home.new/run.sh" <<'R'
cd "$(dirname "$0")/game" || exit 1
trap 'kill $(jobs -p)' EXIT
trap 'exit 0' TERM INT
./page-server web 8090 &
# a calmer clock: without it the waiting server takes a fifth of a processor core
./server -ApplyConfig FOnlineMinimalMultiplayer.fomain -Baking.PrebakeOnStartup False -Server.FrameTimePeriodNs 5000000 > server.out 2>&1 &
wait %2
R
launchctl bootout "$me/local.yard" 2>/dev/null
pkill -f yard-demo-mac/Start.command
sleep 3
rm -rf "$home"; mv "$home.new" "$home"
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$job" <<P
<plist version="1.0"><dict>
<key>Label</key><string>local.yard</string>
<key>ProgramArguments</key><array><string>/bin/bash</string><string>$home/run.sh</string></array>
<key>RunAtLoad</key><true/><key>KeepAlive</key><true/>
</dict></plist>
P
launchctl bootstrap "$me" "$job"
for i in $(seq 60); do
  nc -z 127.0.0.1 8090 && nc -z 127.0.0.1 4011 && { echo "READY: http://localhost:8090"; open http://localhost:8090; exit 0; }
  sleep 0.5
done 2>/dev/null
echo "PROBLEM: the game did not start"; tail -20 "$home/game/server.out"; exit 1
