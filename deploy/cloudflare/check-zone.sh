#!/usr/bin/env bash
set -euo pipefail

CRED_FILE="${CLOUDFLARE_CRED_FILE:-${XDG_CONFIG_HOME:-$HOME/.config}/erassocietypeds/cloudflare.env}"
if [[ ! -f "$CRED_FILE" ]]; then
  echo "Missing credentials file: $CRED_FILE" >&2
  echo "Run: deploy/cloudflare/setup-credentials.sh" >&2
  exit 1
fi

# shellcheck disable=SC1090
source "$CRED_FILE"

cf_get() {
  curl -sS -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
    -H "Content-Type: application/json" \
    "https://api.cloudflare.com/client/v4$1"
}

export CF_DNS="$(cf_get "/zones/$CLOUDFLARE_ZONE_ID/dns_records?per_page=100")"
export CF_SSL="$(cf_get "/zones/$CLOUDFLARE_ZONE_ID/settings/ssl")"
export CF_HTTPS="$(cf_get "/zones/$CLOUDFLARE_ZONE_ID/settings/always_use_https")"
export CF_TLS="$(cf_get "/zones/$CLOUDFLARE_ZONE_ID/settings/min_tls_version")"
export CF_TLS13="$(cf_get "/zones/$CLOUDFLARE_ZONE_ID/settings/tls_1_3")"
export CF_HSTS="$(cf_get "/zones/$CLOUDFLARE_ZONE_ID/settings/security_header")"
export CF_EMAIL="$(cf_get "/zones/$CLOUDFLARE_ZONE_ID/email/routing")"
export CF_EMAIL_RULES="$(cf_get "/zones/$CLOUDFLARE_ZONE_ID/email/routing/rules")"
export CF_BOT="$(cf_get "/zones/$CLOUDFLARE_ZONE_ID/bot_management")"

python3 - "$CLOUDFLARE_ZONE_NAME" "$CLOUDFLARE_ZONE_ID" <<'PY'
import json, os, sys

def load(var):
    try:
        return json.loads(os.environ.get(var, "{}"))
    except Exception:
        return {}

def val(var):
    d = load(var)
    if not d.get("success"):
        errs = ", ".join(e.get("message", str(e)) for e in d.get("errors", []))
        return f"<unavailable: {errs}>"
    r = d.get("result")
    return r.get("value") if isinstance(r, dict) and "value" in r else r

print(f"=== Cloudflare Zone Audit: {sys.argv[1]} ({sys.argv[2]}) ===")
print("\n[TLS & Security]")
print("  ssl:             ", val("CF_SSL"))
print("  always_use_https:", val("CF_HTTPS"))
print("  min_tls_version: ", val("CF_TLS"))
print("  tls_1_3:         ", val("CF_TLS13"))
print("  security_header: ", val("CF_HSTS"))

print("\n[DNS Records]")
dns = load("CF_DNS")
if dns.get("success"):
    for r in dns.get("result", []):
        print(f"  {r['type']:5s} {r['name']} -> {r['content']} (proxied={r.get('proxied')}, ttl={r.get('ttl')})")
    if not dns.get("result"):
        print("  (none)")
else:
    print("  <unavailable>", dns.get("errors"))

print("\n[Email Routing]")
em = load("CF_EMAIL")
if em.get("success"):
    r = em.get("result", {})
    print(f"  enabled={r.get('enabled')} status={r.get('status')}")
else:
    print("  <unavailable>", em.get("errors"))

rules = load("CF_EMAIL_RULES")
if rules.get("success"):
    for rule in rules.get("result", []):
        print(f"  rule: enabled={rule.get('enabled')} matchers={rule.get('matchers')} actions={rule.get('actions')}")
else:
    print("  rules: <unavailable>", rules.get("errors"))

print("\n[Bot Management & AI Crawl Control]")
bot = load("CF_BOT")
if bot.get("success"):
    r = bot.get("result", {})
    for k in ("fight_mode", "ai_bots_protection", "is_robots_txt_managed", "bot_preference_sync_enabled", "cf_robots_variant", "crawler_protection"):
        if k in r:
            print(f"  {k}: {r[k]}")
else:
    print("  <unavailable>", bot.get("errors"))
PY
