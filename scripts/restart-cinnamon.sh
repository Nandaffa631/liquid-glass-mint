#!/bin/bash
# Restart Cinnamon once (same as Ctrl+Alt+Esc) and wait until it answers. Windows stay open.
gdbus call --session --timeout 3 --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "global.reexec_self(); 0" >/dev/null 2>&1 || true
for i in $(seq 1 40); do sleep 0.5
    if gdbus call --session --timeout 2 --dest org.Cinnamon --object-path /org/Cinnamon --method org.Cinnamon.Eval "1" >/dev/null 2>&1; then
        echo "Cinnamon back after ~$((i / 2)) s"; sleep 3; exit 0
    fi
done
echo "WARNING: Cinnamon did not answer within 20 s"; exit 1
