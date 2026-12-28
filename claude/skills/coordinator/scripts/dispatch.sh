#!/usr/bin/env bash
# File an issue and open a background Rex tab with a Claude agent working on it.
#
#   dispatch.sh --title T --slug S --body FILE --report-to NAME [--label L]
#   dispatch.sh --issue N --slug S --report-to NAME   existing issue: the footer goes in a comment
#   dispatch.sh --coordinator NAME --issue N          coordinator on a tracking issue
#
# --model overrides the default: opus for workers, fable for coordinators.
# --dry-run prints the issue body and the commands and runs nothing.
set -euo pipefail

title='' slug='' body='' report_to='' label='' issue='' coordinator='' model='' dry=''
while (($#)); do
  case $1 in
    --dry-run) dry=1; shift ;;
    --title) title=$2; shift 2 ;;
    --slug) slug=$2; shift 2 ;;
    --body) body=$2; shift 2 ;;
    --report-to) report_to=$2; shift 2 ;;
    --label) label=$2; shift 2 ;;
    --issue) issue=${2#\#}; shift 2 ;;
    --coordinator) coordinator=$2; shift 2 ;;
    --model) model=$2; shift 2 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done
need() { [[ -n $2 ]] || { echo "missing $1" >&2; exit 2; }; }
show() { printf '%q ' "$@"; echo; }

if [[ -n $coordinator ]]; then
  need --issue "$issue"
else
  need --slug "$slug"
  need --report-to "$report_to"
  footer=$(<"$(dirname "$0")/../assets/brief-footer.md")
  text=${footer//'{{REPORT_TO}}'/$report_to}
  if [[ -n $issue ]]; then
    file=(gh issue comment "$issue" --body-file -)
  else
    need --title "$title"
    need --body "$body"
    text=$(<"$body")$'\n\n'$text
    file=(gh issue create --title "$title" --body-file -)
    [[ -z $label ]] || file+=(--label "$label")
  fi
  if [[ $dry ]]; then
    printf '%s\n---\n' "$text"; show "${file[@]}"
    issue=${issue:-N}
  else
    url=$("${file[@]}" <<<"$text")
    echo "$url"
    issue=${issue:-${url##*/}}
  fi
fi

if [[ -n $coordinator ]]; then
  tab=$coordinator name=$coordinator prompt="/coordinator #$issue"
  model=${model:-fable}
else
  tab=$issue-$slug name="Issue #$issue $slug"
  prompt="Work on issue #$issue. Start with EnterWorktree."
  model=${model:-opus}
fi
open=(rex window new "$tab" -c "$PWD" --focus=false --json
  -- claude --model "$model" -n "$name" "$prompt")
if [[ $dry ]]; then show "${open[@]}"; exit; fi

block=$("${open[@]}" | jq -er '.block_ids[0]')
echo "tab $tab, $block"
for _ in {1..15}; do
  sleep 2
  state=$(rex block call -b "$block" program_status </dev/null | jq -r '.records[0].state // empty')
  case $state in
    working) echo started; exit ;;
    blocked) break ;;
  esac
done
echo "not started (state: ${state:-none}); its screen:"
rex capture -b "$block" --trim --unwrap | tail -n 25
