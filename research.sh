#!/usr/bin/env bash
set -euo pipefail

# ── Config ───────────────────────────────────────────────
COMPANY="${1:?Usage: $0 \"Company Name\" [website]}"
WEBSITE="${2:-}"
RECIPIENT="someone@example.com"
MAX_TURNS=25

SLUG=$(echo "$COMPANY" | tr '[:upper:]' '[:lower:]' | tr -cs 'a-z0-9' '-' | sed 's/-*$//')
TIMESTAMP=$(date +%Y%m%d-%H%M%S)
LOG="research-${SLUG}-${TIMESTAMP}.log"
BRIEF_FILE="brief-${SLUG}-${TIMESTAMP}.md"

# ── Research brief ───────────────────────────────────────
read -r -d '' PROMPT <<EOF || true
Research the company "$COMPANY"${WEBSITE:+ (website: $WEBSITE)} as a potential
B2B customer. Use web search to gather current information. Produce a concise
sales-qualification brief covering:

1. Company overview — industry, size, HQ, key locations
2. What they do — products/services, target market
3. Recent signals — news, funding, expansion, leadership changes (last 12 months)
4. Likely needs/pain points relevant to industrial automation & fastening solutions
5. Decision-makers — relevant roles (procurement, ops, engineering) if findable
6. Fit assessment — why they may/may not be a good prospect, with a 1-5 score
7. Suggested outreach angle — one concrete opening hook

Keep it factual. Flag anything uncertain. Cite sources inline.

After completing the brief, write the full text to a file named "$BRIEF_FILE"
using the Write tool. Use proper Markdown formatting with headers.
EOF

# ── Run Claude Code headlessly with web search ───────────
if claude -p "$PROMPT" \
      --output-format json \
      --allowedTools "WebSearch,WebFetch,Read,Write" \
      --max-turns "$MAX_TURNS" \
      > result.json 2> "$LOG"; then
  STATUS="✅ SUCCESS"
else
  STATUS="❌ FAILED (exit $?)"
fi

# ── Parse output ─────────────────────────────────────────
RESULT=$(jq -r '.result // "no result"' result.json)
COST=$(jq -r '.total_cost_usd // .cost_usd // "n/a"' result.json)
DURATION=$(jq -r '.duration_ms // "n/a"' result.json)
TURNS=$(jq -r '.num_turns // "n/a"' result.json)

# ── Build email body ──────────────────────────────────────
EMAIL_BODY=$(cat <<EOF
Company:  $COMPANY
Status:   $STATUS
Cost:     \$$COST
Duration: ${DURATION}ms
Turns:    $TURNS

── Research Brief ──────────────────────
$RESULT
EOF
)

# ── Send email (with Markdown attachment if file was written) ─
SUBJECT="Customer research: $COMPANY — $STATUS"

if [[ -f "$BRIEF_FILE" ]]; then
  if command -v mutt &>/dev/null; then
    echo "$EMAIL_BODY" | mutt -s "$SUBJECT" -a "$BRIEF_FILE" -- "$RECIPIENT"
  elif command -v mailx &>/dev/null && mailx -v 2>&1 | grep -qi 'heirloom\|nail\|bsd'; then
    # heirloom-mailx / s-nail support -a for attachments
    echo "$EMAIL_BODY" | mailx -s "$SUBJECT" -a "$BRIEF_FILE" "$RECIPIENT"
  else
    # Fallback: inline only — attach manually from $BRIEF_FILE
    echo "$EMAIL_BODY" | mail -s "$SUBJECT" "$RECIPIENT"
    echo "Note: attachment not sent — install mutt for Markdown attachment support." >&2
  fi
else
  # Brief file missing; send inline only and warn
  echo "$EMAIL_BODY" | mail -s "$SUBJECT" "$RECIPIENT"
  echo "Warning: $BRIEF_FILE was not created by Claude; sent inline only." >&2
fi

echo "Done. Researched $COMPANY, notified $RECIPIENT."
echo "  Cost: \$$COST | Turns: $TURNS | Brief: ${BRIEF_FILE:-not saved}"
