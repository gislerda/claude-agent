# claude-agent

Headless Claude Code script that researches a company as a B2B prospect and emails a structured sales-qualification brief.

## How it works

1. You pass a company name (and optional website) as arguments
2. Claude Code runs headlessly with web search tools to research the company
3. A structured brief is saved as a Markdown file and emailed to you as an attachment

## Prerequisites

- [Claude Code CLI](https://docs.anthropic.com/en/docs/claude-code) — installed and authenticated
- `jq` — for parsing Claude's JSON output
- `mutt` — for email with Markdown attachment (falls back to plain `mail` if unavailable)

```bash
# Debian/Ubuntu
sudo apt install jq mutt

# macOS
brew install jq mutt
```

## Setup

1. Open `research.sh` and set your recipient email:
   ```bash
   RECIPIENT="you@example.com"
   ```

2. Edit section 4 of the brief prompt to describe your actual offering (currently set to *industrial automation & fastening solutions*).

## Usage

**Single company:**
```bash
./research.sh "Acme Manufacturing" "acme.com"
```

The website argument is optional:
```bash
./research.sh "Acme Manufacturing"
```

**Batch from a CSV (`name,website` per line):**
```bash
while IFS=, read -r name site; do
  ./research.sh "$name" "$site"
  sleep 5
done < prospects.csv
```

## Outputs

Each run produces:

| File | Contents |
|------|----------|
| `brief-<company>-<timestamp>.md` | Formatted research brief (also emailed as attachment) |
| `result.json` | Raw Claude JSON output |
| `research-<company>-<timestamp>.log` | stderr / debug log |

## Brief structure

1. Company overview — industry, size, HQ, key locations
2. What they do — products/services, target market
3. Recent signals — news, funding, expansion, leadership changes (last 12 months)
4. Likely needs/pain points relevant to your offering
5. Decision-makers — relevant roles if findable
6. Fit assessment — 1–5 score with reasoning
7. Suggested outreach angle — one concrete opening hook
