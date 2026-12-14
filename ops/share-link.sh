#!/usr/bin/env bash
# Run on app-lab as orca: prints the group link (trip code) and the owner link (admin key)
. "$HOME/.config/niseko-map/env"
echo "GROUP:  https://app-lab.tailb14db0.ts.net/niseko/?code=$TRIP_CODE"
echo "OWNER:  https://app-lab.tailb14db0.ts.net/niseko/?admin=$ADMIN_KEY"
