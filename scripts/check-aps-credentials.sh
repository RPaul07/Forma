#!/usr/bin/env bash
# Checks that the APS credentials in .env can obtain a two-legged access token
# with the code:all scope required by the Automation API.
# The secret and the token are never printed.

set -euo pipefail

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
env_file="$repo_root/.env"

if [[ ! -f "$env_file" ]]; then
  echo "No .env file found. Copy .env.example to .env and fill in your APS credentials."
  exit 1
fi

read_value() {
  grep -E "^$1=" "$env_file" | tail -n 1 | cut -d '=' -f 2- | tr -d '\r' | sed -e 's/^"//' -e 's/"$//'
}

client_id="$(read_value APS_CLIENT_ID)"
client_secret="$(read_value APS_CLIENT_SECRET)"

if [[ -z "$client_id" || -z "$client_secret" ]]; then
  echo "APS_CLIENT_ID or APS_CLIENT_SECRET is empty in .env."
  exit 1
fi

response_file="$(mktemp)"
trap 'rm -f "$response_file"' EXIT

http_status="$(
  printf 'user = "%s:%s"\n' "$client_id" "$client_secret" |
    curl --silent --show-error --config - \
      --output "$response_file" --write-out '%{http_code}' \
      --request POST 'https://developer.api.autodesk.com/authentication/v2/token' \
      --header 'Content-Type: application/x-www-form-urlencoded' \
      --header 'Accept: application/json' \
      --data 'grant_type=client_credentials' \
      --data 'scope=code:all'
)"

if [[ "$http_status" == "200" ]]; then
  expires_in="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("expires_in", "?"))' "$response_file")"
  echo "Success: APS issued an access token (valid for ${expires_in} seconds). Credentials work."
else
  echo "Failed: APS returned HTTP $http_status."
  python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); d.pop("access_token", None); print(json.dumps(d, indent=2))' "$response_file" 2>/dev/null || cat "$response_file"
  exit 1
fi
