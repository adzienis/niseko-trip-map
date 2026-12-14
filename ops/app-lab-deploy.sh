#!/usr/bin/env bash
# Run on app-lab as orca: builds the Rust backend and serves https://app-lab.tailb14db0.ts.net/niseko/ (public via Funnel)
set -euo pipefail
DIR="$HOME/apps/niseko-trip-map"; PORT=8482
CONF="$HOME/.config/niseko-map"; STATE="$HOME/.local/state/niseko-map"; TARGET="$HOME/.cache/niseko-map-target"
if [ -d "$DIR/.git" ]; then git -C "$DIR" pull -q --ff-only; else git clone -q https://github.com/adzienis/niseko-trip-map "$DIR"; fi
mkdir -p "$CONF" "$STATE" "$HOME/.config/systemd/user"; chmod 700 "$CONF"
[ -f "$HOME/.config/openbao/niseko-map.approle" ] || { echo "missing OpenBao role file"; exit 1; }
( cd "$DIR/backend" && CARGO_TARGET_DIR="$TARGET" nice -n 10 "$HOME/.cargo/bin/cargo" build --release -j 2 -q )
install -m 755 "$TARGET/release/niseko-map" "$STATE/niseko-map.new" && mv "$STATE/niseko-map.new" "$STATE/niseko-map"
cat > "$HOME/.config/systemd/user/niseko-map.service" <<UNIT
[Unit]
Description=Niseko trip map (Rust backend)
[Service]
# Settings/keys from OpenBao secret/app-lab/niseko-map (AppRole app-lab-niseko-map); bao-env-sync restarts on change.
ExecStartPre=/usr/bin/python3 /usr/local/lib/bao-env/bao-env %h/.config/openbao/niseko-map.approle app-lab/niseko-map $CONF/env
EnvironmentFile=-$CONF/env
Environment=SITE_DIR=$DIR STATE_DIR=$STATE BIND=127.0.0.1:$PORT
ExecStart=$STATE/niseko-map
Restart=on-failure
MemoryMax=128M
NoNewPrivileges=yes
[Install]
WantedBy=default.target
UNIT
systemctl --user daemon-reload
systemctl --user enable --now niseko-map.service
systemctl --user restart niseko-map.service
sleep 1
curl -fsS -o /dev/null -w 'local %{http_code}\n' "http://127.0.0.1:$PORT/"
curl -fsS "http://127.0.0.1:$PORT/api/places" | head -c 200; echo
tailscale funnel --bg --https=443 --set-path=/niseko "http://127.0.0.1:$PORT" >/dev/null
echo DEPLOY_DONE
