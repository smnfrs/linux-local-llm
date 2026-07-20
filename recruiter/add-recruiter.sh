#!/usr/bin/env bash
# Creates a new limited Open WebUI account for an external reviewer, recruiter,
# client, or demo guest. Generates a random password locally; nothing is
# hardcoded.
#
# Usage: ./add-recruiter.sh "Jane Doe" jane@example.com

set -euo pipefail

if [ $# -ne 2 ]; then
  echo "Usage: $0 \"Full Name\" email@example.com" >&2
  exit 1
fi

NAME="$1"
EMAIL="$2"
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CREDS="$DIR/credentials.local"
BASE_URL="${OPENWEBUI_BASE_URL:-http://127.0.0.1:${WEBUI_PORT:-3001}}"
PUBLIC_URL="${PUBLIC_URL:-http://localhost:${CADDY_PUBLIC_PORT:-3002}/}"
GROUP_NAME="${OPENWEBUI_GROUP_NAME:-reviewers}"

if [ ! -f "$CREDS" ]; then
  echo "Missing $CREDS" >&2
  exit 1
fi

# shellcheck disable=SC1090
source <(grep -E '^(OPENWEBUI_ADMIN_EMAIL|OPENWEBUI_ADMIN_PASSWORD|OPENWEBUI_BASE_URL|PUBLIC_URL|OPENWEBUI_GROUP_NAME|WEBUI_PORT|CADDY_PUBLIC_PORT)=' "$CREDS")

BASE_URL="${OPENWEBUI_BASE_URL:-$BASE_URL}"
PUBLIC_URL="${PUBLIC_URL:-$PUBLIC_URL}"
GROUP_NAME="${OPENWEBUI_GROUP_NAME:-$GROUP_NAME}"

NEW_PASSWORD=$(openssl rand -base64 15 | tr -d '=+/' | cut -c1-20)

TOKEN=$(curl -s -X POST "$BASE_URL/api/v1/auths/signin" \
  -H "Content-Type: application/json" \
  -d "{\"email\":\"$OPENWEBUI_ADMIN_EMAIL\",\"password\":\"$OPENWEBUI_ADMIN_PASSWORD\"}" \
  | python3 -c "import json,sys; print(json.load(sys.stdin).get('token',''))")

if [ -z "$TOKEN" ]; then
  echo "Failed to sign in as admin. Check credentials.local." >&2
  exit 1
fi

RESP=$(curl -s -X POST "$BASE_URL/api/v1/auths/add" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"name\":\"$NAME\",\"email\":\"$EMAIL\",\"password\":\"$NEW_PASSWORD\",\"role\":\"user\"}")

USER_ID=$(echo "$RESP" | python3 -c "import json,sys
try:
    print(json.load(sys.stdin).get('id',''))
except Exception:
    print('')")

if [ -z "$USER_ID" ]; then
  echo "Account creation failed:" >&2
  echo "$RESP" >&2
  exit 1
fi

GROUP_ID=$(curl -s -H "Authorization: Bearer $TOKEN" "$BASE_URL/api/v1/groups/" \
  | python3 -c "import json,sys; d=json.load(sys.stdin); name=sys.argv[1]; print(next((g['id'] for g in d if g['name']==name), ''))" "$GROUP_NAME")

if [ -n "$GROUP_ID" ]; then
  curl -s -X POST "$BASE_URL/api/v1/groups/id/$GROUP_ID/users/add" \
    -H "Authorization: Bearer $TOKEN" \
    -H "Content-Type: application/json" \
    -d "{\"user_ids\":[\"$USER_ID\"]}" > /dev/null
else
  echo "WARNING: could not find '$GROUP_NAME' group. Account created but not sandboxed. Check manually." >&2
fi

echo "Created account: $NAME <$EMAIL>"
echo ""
echo "Send them:"
echo "  URL:   $PUBLIC_URL"
echo "  Login: $EMAIL / $NEW_PASSWORD"
