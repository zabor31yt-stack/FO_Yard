# Copies the downloaded demo out of Downloads and puts an icon on the desktop. The icon starts the game, quitting it stops the game.
set -e
from="$HOME/Downloads/yard-demo-mac" home="$HOME/Library/Application Support/Yard" app="$HOME/Desktop/Yard.app"
[ -d "$from" ] || unzip -q "$from.zip" -d "$from"
pkill -f "Yard/Start.command" || true
rm -rf "$home" "$app"
cp -R "$from" "$home"
osacompile -s -o "$app" <<'A'
on play()
  do shell script "cd \"$HOME/Library/Application Support/Yard\"; nc -z 127.0.0.1 8090 || { DEMO_TEST=1 nohup bash \"$PWD/Start.command\" >start.log 2>&1 </dev/null & }; for i in $(seq 60); do nc -z 127.0.0.1 4011 && exec open http://localhost:8090; sleep 0.5; done; tail -5 start.log >&2; exit 1"
end play
on run
  play()
end run
on reopen
  play()
end reopen
on quit
  do shell script "pkill -f Yard/Start.command || true"
  continue quit
end quit
A
osascript -l JavaScript - "$app" >/dev/null <<'J'
ObjC.import('AppKit')
function run([app]) {
  const icon = $.NSImage.alloc.initWithSize($.NSMakeSize(512, 512))
  icon.lockFocus
  $.NSColor.colorWithSRGBRedGreenBlueAlpha(0.19, 0.2, 0.14, 1).setFill
  $.NSBezierPath.bezierPathWithRoundedRectXRadiusYRadius($.NSMakeRect(40, 40, 432, 432), 96, 96).fill
  const font = $.NSDictionary.dictionaryWithObjectForKey($.NSFont.systemFontOfSize(300), $.NSFontAttributeName)
  const text = $.NSAttributedString.alloc.initWithStringAttributes('🦂', font), size = text.size
  text.drawAtPoint($.NSMakePoint(256 - size.width / 2, 256 - size.height / 2))
  icon.unlockFocus
  return $.NSWorkspace.sharedWorkspace.setIconForFileOptions(icon, app, 0)
}
J
open "$app"
