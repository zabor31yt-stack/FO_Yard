#!/bin/bash
# Starts the game on this computer and opens it in the browser. Close this window to stop the game.
cd "$(dirname "$0")/game" || exit 1
command -v xattr >/dev/null && xattr -dr com.apple.quarantine .. 2>/dev/null
chmod +x server page-server
fail() { echo; echo "$*"; [ -n "$DEMO_TEST" ] || read -r -p "Press Enter to close. "; exit 1; }
busy() { (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null; }
for port in 4010 4011 8090; do busy $port && fail "Port $port is busy. Close the other game window and start again."; done
./server -ApplyConfig FOnlineMinimalMultiplayer.fomain -Baking.PrebakeOnStartup False > server.out 2>&1 &
game=$!
./page-server web 8090 &
page=$!
trap 'kill $game $page 2>/dev/null; wait 2>/dev/null' EXIT
trap 'exit 0' INT TERM HUP
echo "Starting..."
for _ in $(seq 120); do
  kill -0 $game 2>/dev/null || break
  busy 4011 && ready=1 && break
  sleep 0.5
done
[ -n "$ready" ] || { tail -20 server.out; fail "The game server did not start. The reason is above."; }
echo "The game is at http://localhost:8090"
echo "Open it in a second tab to get a second player. Close this window to stop the game."
[ -n "$DEMO_TEST" ] || open "http://localhost:8090" 2>/dev/null || true
wait $game
fail "The game server stopped. Details: game/server.out"
