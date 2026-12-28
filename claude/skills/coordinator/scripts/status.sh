#!/usr/bin/env bash
# What the agents in this Rex session's other tabs are doing, as they report it.
#
#   status.sh [TAB...]           one row per report: state, tab, window ID, detail
#   status.sh --watch [TAB...]   keep running; print a row when a tab becomes
#                                blocked, done or error
#   status.sh --units ISSUE...   one row per unit, from GitHub and Rex: issue, its
#                                state, PR, checks, tab state, title
#
# TAB is a tab's label. Without any, every tab but your own is shown.
# --units runs in the project's checkout, and finds only PRs linked to the issue
# ("Closes #N") and tabs named "N-...".
set -euo pipefail

mode=''
case ${1:-} in --watch | --units) mode=$1; shift ;; esac

rows() {
  local window label block
  rex window ls --json |
    jq -r --arg me "${REX_BLOCK:-}" '
      .windows[] | . as $w | .layers[].blocks[]
      | select(.block_id != $me and ($ARGS.positional | length == 0 or index($w.label) != null))
      | [$w.window_id, $w.label, .block_id] | @tsv' --args -- "$@" |
    while IFS=$'\t' read -r window label block; do
      { rex block call -b "$block" program_status </dev/null 2>/dev/null || echo '{"records":[]}'; } |
        jq -r --arg w "$window" --arg l "$label" '
          (.records | if length == 0 then [{state: "none"}] else . end)[]
          | [.state + (if .kind then ":" + .kind else "" end), $l, $w,
             ([.title, .msg] | map(select(.)) | join(" - "))] | @tsv'
    done
}

units() {
  local tabs n issue pr prs tab
  tabs=$(rows)
  for n in "$@"; do
    issue=$(gh issue view "$n" --json state,title,closedByPullRequestsReferences)
    prs=''
    for pr in $(jq -r '.closedByPullRequestsReferences[].url' <<<"$issue"); do
      prs+=$(gh pr view "$pr" --json number,state,isDraft,mergeStateStatus,statusCheckRollup --jq '
        [.statusCheckRollup[] | .conclusion // .state // "" | if . == "" then "PENDING" else . end] as $c
        | "#\(.number) \(if .isDraft then "DRAFT" else .state end)"
          + (if .state == "OPEN" then " " + .mergeStateStatus else "" end) + ", checks "
          + (if $c == [] then "none"
             elif any($c[]; IN("SUCCESS", "SKIPPED", "NEUTRAL", "PENDING", "EXPECTED") | not) then "failing"
             elif any($c[]; IN("PENDING", "EXPECTED")) then "pending"
             else "green" end) + "; "')
    done
    tab=$(awk -F'\t' -v n="$n-" 'index($2, n) == 1 { printf "%s%s", s, $1; s = "," }' <<<"$tabs")
    jq -r --arg n "#$n" --arg pr "${prs%; }" --arg tab "$tab" '
      [$n, .state, (if $pr == "" then "no linked PR" else $pr end),
       (if $tab == "" then "no tab" else "tab " + $tab end), .title] | @tsv' <<<"$issue"
  done
}

case $mode in
  '') rows "$@"; exit ;;
  --units) units "$@"; exit ;;
esac

seen=''
while :; do
  now=$(rows "$@" | grep -E '^(blocked|done|error)' || true)
  while IFS= read -r row; do
    [[ -z $row || $'\n'$seen$'\n' == *$'\n'"$row"$'\n'* ]] || echo "$row"
  done <<<"$now"
  seen=$now
  sleep 10
done
