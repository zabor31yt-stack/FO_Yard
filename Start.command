#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
root="$PWD"
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
fail(){ echo "$*" >&2; exit 1; }
[[ "$(uname -s)" == Darwin ]] || fail 'Запустите этот файл на Mac.'
xcrun --find clang++ >/dev/null 2>&1 || fail 'Установите инструменты Apple командой xcode-select --install и повторите запуск.'
command -v python3 >/dev/null || fail 'Нужен Python 3.'
build="$root/Build/Mac-$(uname -m)"
mkdir -p "$build"
exec > >(tee "$build/launch.log") 2>&1
if ! command -v ninja >/dev/null || ! command -v cmake >/dev/null; then
  echo 'Подготовка CMake и Ninja в локальной среде проекта'
  [[ -x "$root/Build/tools/bin/python3" ]] || python3 -m venv "$root/Build/tools"
  export PATH="$root/Build/tools/bin:$PATH"
  python3 -m pip install 'cmake>=3.25,<4' 'ninja>=1.11,<2'
fi
echo 'Первая сборка может занять продолжительное время.'
cmake -S "$root" -B "$build" -G "Ninja Multi-Config" -DFO_BUILD_CLIENT=ON -DFO_BUILD_SERVER=ON -DFO_BUILD_BAKER=ON -DCMAKE_C_COMPILER="$(xcrun --find clang)" -DCMAKE_CXX_COMPILER="$(xcrun --find clang++)" -DPython3_EXECUTABLE="$(command -v python3)"
cmake --build "$build" --config Debug --parallel 3 --target FOMM_ServerHeadless FOMM_Client BakeResources
cd "$build"
server="$(cat server-Debug.path)"
client="$(cat client-Debug.path)"
args=(-ApplyConfig "$root/FOnlineMinimalMultiplayer.fomain" -Baking.PrebakeOnStartup False)
for port in 4010 4011; do
  if lsof -nP -iTCP:"$port" -sTCP:LISTEN >/dev/null; then fail "Порт $port занят. Закройте предыдущую сессию."; fi
done
if [[ -f FOMM_Client.session ]]; then mv FOMM_Client.session "FOMM_Client.session.$(date +%s)"; fi
"$server" "${args[@]}" > server.log 2>&1 &
pid=$!
cleanup(){ kill "$pid" 2>/dev/null || true; wait "$pid" 2>/dev/null || true; }
trap cleanup EXIT
trap 'exit 1' INT TERM HUP
for ((i=0;i<180;i++)); do
  kill -0 "$pid" 2>/dev/null || break
  grep -q tutorial_server_started server.log && break
  sleep .5
done
if ! grep -q tutorial_server_started server.log || ! kill -0 "$pid" 2>/dev/null; then tail -40 server.log; fail 'Сервер не запустился.'; fi
echo 'Открываю FOnline. Закрытие окна игры остановит сервер.'
"$client" "${args[@]}" -Render.FixedFPS 60
