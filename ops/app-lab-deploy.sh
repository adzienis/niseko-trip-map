#!/usr/bin/env bash
# Run on app-lab as orca: serves this repo at https://app-lab.tailb14db0.ts.net/niseko/ (public via Funnel)
set -euo pipefail
DIR="$HOME/apps/niseko-trip-map"; PORT=8482
if [ -d "$DIR/.git" ]; then git -C "$DIR" pull -q --ff-only; else git clone -q https://github.com/adzienis/niseko-trip-map "$DIR"; fi
mkdir -p "$HOME/.config/systemd/user"
cat > "$HOME/.config/systemd/user/niseko-map.service" <<UNIT
[Unit]
Description=Niseko trip map (static)
[Service]
WorkingDirectory=$DIR
ExecStart=/usr/bin/python3 -m http.server $PORT --bind 127.0.0.1 --directory $DIR
Restart=on-failure
MemoryMax=64M
[Install]
WantedBy=default.target
UNIT
systemctl --user daemon-reload
systemctl --user enable --now niseko-map.service
systemctl --user restart niseko-map.service
sleep 1
curl -fsS -o /dev/null -w 'local %{http_code}\n' "http://127.0.0.1:$PORT/index.html"
tailscale funnel --bg --https=443 --set-path=/niseko "http://127.0.0.1:$PORT"
tailscale serve status | grep -A2 -i 'niseko\|Funnel on' | head -20
echo DEPLOY_DONE
