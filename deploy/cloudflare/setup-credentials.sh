#!/usr/bin/env bash
set -euo pipefail

# Store Cloudflare API credentials OUTSIDE the git repository (chmod 600).
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/erassocietypeds"
CRED_FILE="$CONFIG_DIR/cloudflare.env"
ZONE_NAME="${1:-erassocietypeds.org}"

mkdir -p "$CONFIG_DIR"
chmod 700 "$CONFIG_DIR"

echo "Setting up local Cloudflare API credentials for: $ZONE_NAME"
echo "Credentials will be written ONLY to: $CRED_FILE (outside this git repo, mode 600)."
echo
read -rsp "Paste your scoped Cloudflare API Token (input hidden): " CF_TOKEN
echo

if [[ -z "${CF_TOKEN// }" ]]; then
  echo "Error: API token cannot be empty." >&2
  exit 1
fi

echo "Verifying token with Cloudflare API..."
VERIFY_JSON="$(curl -fsS \
  -H "Authorization: Bearer $CF_TOKEN" \
  -H "Content-Type: application/json" \
  "https://api.cloudflare.com/client/v4/user/tokens/verify")"

python3 - "$VERIFY_JSON" <<'PY'
import json, sys
data = json.loads(sys.argv[1])
if not data.get("success") or data.get("result", {}).get("status") != "active":
    sys.stderr.write(f"Token verification failed: {data.get('errors')}\n")
    sys.exit(1)
print("Token verified: status=active")
PY

echo "Looking up zone ID and account ID for $ZONE_NAME..."
ZONE_JSON="$(curl -fsS \
  -H "Authorization: Bearer $CF_TOKEN" \
  -H "Content-Type: application/json" \
  "https://api.cloudflare.com/client/v4/zones?name=$ZONE_NAME")"

read -r ZONE_ID ACCOUNT_ID ZONE_STATUS <<<"$(python3 - "$ZONE_JSON" "$ZONE_NAME" <<'PY'
import json, sys
data = json.loads(sys.argv[1])
name = sys.argv[2]
results = data.get("result") or []
if not data.get("success") or not results:
    sys.stderr.write(f"Zone '{name}' not found or token lacks Zone:Read permission. Errors: {data.get('errors')}\n")
    sys.exit(1)
z = results[0]
print(z["id"], z["account"]["id"], z.get("status", "unknown"))
PY
)"

umask 077
cat > "$CRED_FILE" <<EOF
# Local Cloudflare API credentials for $ZONE_NAME (DO NOT COMMIT)
CLOUDFLARE_ZONE_NAME="$ZONE_NAME"
CLOUDFLARE_ZONE_ID="$ZONE_ID"
CLOUDFLARE_ACCOUNT_ID="$ACCOUNT_ID"
CLOUDFLARE_API_TOKEN="$CF_TOKEN"
EOF
chmod 600 "$CRED_FILE"

echo
echo "Saved credentials to: $CRED_FILE (mode 600)"
echo "  Zone:    $ZONE_NAME ($ZONE_STATUS)"
echo "  Zone ID: $ZONE_ID"
echo "  Acct ID: $ACCOUNT_ID"
echo
echo "Next: run deploy/cloudflare/check-zone.sh to inspect current DNS, TLS, Email Routing, and AI Crawl Control settings."
