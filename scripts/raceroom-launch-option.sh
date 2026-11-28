#!/bin/bash
# Give RaceRoom (211500) the launch option "gamemoderun %command%" (GameMode + glass-profile gaming).
# Steam rewrites localconfig.vdf while running, so: shut Steam down, edit (backup first), start it again minimized.
# Proton: none forced; Steam already uses its default (Proton Experimental is downloaded) for Windows-only games.
set -euo pipefail
P="$HOME/liquid-glass-project"
F="$HOME/.steam/debian-installation/userdata/1506386069/config/localconfig.vdf"
BK="$P/backup/steam-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$BK"; cp -a "$F" "$BK/"
was_running=false
if pgrep -x steam >/dev/null; then
  was_running=true
  echo "shutting Steam down..."; steam -shutdown >/dev/null 2>&1 || true
  for i in $(seq 1 60); do pgrep -x steam >/dev/null || break; sleep 1; done
  pgrep -x steam >/dev/null && { echo "ABORT: Steam did not exit"; exit 1; }
  sleep 2
fi
cp -a "$F" "$BK/localconfig.vdf.at-shutdown"
python3 -I - "$F" <<'EOF'
import sys
p = sys.argv[1]; t = open(p, encoding="utf-8").read()
anchor = '\t\t\t\t"apps"\n\t\t\t\t{\n'
i = t.find(anchor)
assert i >= 0, "apps block not found"
start = i + len(anchor)
# end of the apps block = the matching "\t\t\t\t}\n" at the same depth
end = t.find('\n\t\t\t\t}\n', start)
block = t[start:end]
if '\t\t\t\t\t"211500"\n' in block:
    j = t.find('\t\t\t\t\t"211500"\n', start)
    k = t.find('\t\t\t\t\t{\n', j) + len('\t\t\t\t\t{\n')
    seg_end = t.find('\n\t\t\t\t\t}\n', k)
    seg = t[k:seg_end]
    if '"LaunchOptions"' in seg:
        print("LaunchOptions already present:", [l for l in seg.splitlines() if "LaunchOptions" in l]); sys.exit(0)
    t = t[:k] + '\t\t\t\t\t\t"LaunchOptions"\t\t"gamemoderun %command%"\n' + t[k:]
else:
    entry = '\t\t\t\t\t"211500"\n\t\t\t\t\t{\n\t\t\t\t\t\t"LaunchOptions"\t\t"gamemoderun %command%"\n\t\t\t\t\t}\n'
    t = t[:start] + entry + t[start:]
open(p, "w", encoding="utf-8").write(t)
print("LaunchOptions set for 211500")
EOF
diff "$BK/localconfig.vdf.at-shutdown" "$F" || true
if $was_running; then
  nohup steam -silent >/dev/null 2>&1 &
  echo "Steam restarted (minimized to tray)"
fi
echo "Backup: $BK"
echo "RACEROOM DONE"
