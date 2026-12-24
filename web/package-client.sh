#!/bin/bash
# Joins the browser client with the packed resources. Usage: web/package-client.sh EMSDK_FOLDER
set -euo pipefail
cd "$(dirname "$0")/.."
export FO_EMSDK=$1 FO_WORKSPACE=$(dirname "$1")
hash=$(cat Build/linux/Baking/Resources.build-hash)
rm -rf Build/in Build/client Build/client-raw
mkdir -p Build/in/Binaries
cp -R Build/web/Binaries/Client-Web-wasm Build/in/Binaries/
cp -R Build/linux/Baking Build/in/
python3 Engine/BuildTools/package.py -maincfg "$PWD/FOnlineMinimalMultiplayer.fomain" -buildhash "$hash" -devname FOMM -nicename "Yard and Quarry" \
  -target Client -platform Web -arch wasm -pack Raw -config "" -input "$PWD/Build/in" -input "$PWD" -output "$PWD/Build/client-raw"
mv "$(dirname "$(find Build/client-raw -name index.html | head -1)")" Build/client
