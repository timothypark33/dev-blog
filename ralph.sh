#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PRD_FILE="$ROOT_DIR/ralph/prd.json"
PROGRESS_FILE="$ROOT_DIR/progress.txt"
ARCHIVE_DIR="$ROOT_DIR/archive"
STATE_FILE="$ROOT_DIR/ralph/.last_branch"

timestamp() {
  date +"%Y-%m-%d %H:%M:%S"
}

fail() {
  echo "[$(timestamp)] ❌ $1" | tee -a "$PROGRESS_FILE"
  exit 1
}

mkdir -p "$ROOT_DIR/ralph" "$ARCHIVE_DIR"

if ! command -v jq >/dev/null 2>&1; then
  echo "jq is required. Please install jq first."
  exit 1
fi

if [[ ! -f "$PROGRESS_FILE" ]]; then
  {
    echo "# Ralph Progress Log"
    echo ""
    echo "Created: $(timestamp)"
    echo ""
  } > "$PROGRESS_FILE"
fi

if [[ ! -f "$PRD_FILE" ]]; then
  fail "Missing $PRD_FILE"
fi

branch="$(jq -r '.branchName // empty' "$PRD_FILE")"
[[ -n "$branch" ]] || fail "Missing branchName field"

# Archive previous run when branch changes and progress has content beyond header.
if [[ -f "$STATE_FILE" ]]; then
  previous_branch="$(<"$STATE_FILE")"
  if [[ -n "$previous_branch" && "$previous_branch" != "$branch" ]]; then
    line_count="$(wc -l < "$PROGRESS_FILE" | tr -d ' ')"
    if [[ "$line_count" -gt 4 ]]; then
      feature_name="${previous_branch#ralph/}"
      safe_feature_name="$(echo "$feature_name" | tr '/' '-')"
      archive_path="$ARCHIVE_DIR/$(date +%F)-$safe_feature_name"
      mkdir -p "$archive_path"
      cp "$PRD_FILE" "$archive_path/prd.json"
      cp "$PROGRESS_FILE" "$archive_path/progress.txt"

      {
        echo "# Ralph Progress Log"
        echo ""
        echo "Created: $(timestamp)"
        echo ""
      } > "$PROGRESS_FILE"
      echo "[$(timestamp)] ℹ️ Archived previous branch run to $archive_path" | tee -a "$PROGRESS_FILE"
    fi
  fi
fi

echo "[$(timestamp)] ===== Ralph Spec Validation Start =====" | tee -a "$PROGRESS_FILE"

jq empty "$PRD_FILE" || fail "Invalid JSON syntax in ralph/prd.json"
echo "[$(timestamp)] ✅ JSON syntax valid" | tee -a "$PROGRESS_FILE"

project="$(jq -r '.project // empty' "$PRD_FILE")"
description="$(jq -r '.description // empty' "$PRD_FILE")"
story_count="$(jq '.userStories | length' "$PRD_FILE")"

[[ -n "$project" ]] || fail "Missing project field"
[[ -n "$branch" ]] || fail "Missing branchName field"
[[ "$branch" =~ ^ralph/ ]] || fail "branchName must start with ralph/"
[[ -n "$description" ]] || fail "Missing description field"
[[ "$story_count" -gt 0 ]] || fail "userStories must not be empty"

echo "[$(timestamp)] ✅ Required top-level fields present" | tee -a "$PROGRESS_FILE"
echo "[$(timestamp)] ✅ Story count: $story_count" | tee -a "$PROGRESS_FILE"

# Validate story IDs, priorities, and required flags
jq -e '
  .userStories
  | all(
      .id and .title and .description and
      (.passes == false) and
      (.notes == "") and
      (.priority | type == "number") and
      (.acceptanceCriteria | type == "array" and length > 0)
    )
' "$PRD_FILE" >/dev/null || fail "One or more user stories missing required fields"
echo "[$(timestamp)] ✅ Story required fields valid" | tee -a "$PROGRESS_FILE"

# Sequential ID check (US-001, US-002...)
ids_ok="$(jq -r '
  .userStories
  | to_entries
  | all(
      (.value.id) ==
      (
        "US-" +
        (
          if (.key + 1) < 10 then "00"
          elif (.key + 1) < 100 then "0"
          else ""
          end
        ) +
        ((.key + 1) | tostring)
      )
    )
' "$PRD_FILE")"
[[ "$ids_ok" == "true" ]] || fail "Story IDs must be sequential (US-001, US-002, ...)"
echo "[$(timestamp)] ✅ Story IDs are sequential" | tee -a "$PROGRESS_FILE"

# Priority order check (strictly ascending 1..N)
prio_ok="$(jq -r '
  .userStories
  | to_entries
  | all((.value.priority) == (.key + 1))
' "$PRD_FILE")"
[[ "$prio_ok" == "true" ]] || fail "Story priorities must be ordered 1..N"
echo "[$(timestamp)] ✅ Story priorities are ordered" | tee -a "$PROGRESS_FILE"

# Acceptance criteria checks: includes Typecheck passes and final criterion is Typecheck passes
typecheck_in_all="$(jq -r '
  .userStories
  | all(.acceptanceCriteria | index("Typecheck passes") != null)
' "$PRD_FILE")"
[[ "$typecheck_in_all" == "true" ]] || fail 'Every story must include "Typecheck passes"'

typecheck_last_all="$(jq -r '
  .userStories
  | all((.acceptanceCriteria[-1]) == "Typecheck passes")
' "$PRD_FILE")"
[[ "$typecheck_last_all" == "true" ]] || fail '"Typecheck passes" must be the final acceptance criterion in every story'

echo "[$(timestamp)] ✅ Typecheck criterion rules pass" | tee -a "$PROGRESS_FILE"

# UI/browser check (heuristic): all stories must include browser verification for this frontend project
browser_check_all="$(jq -r '
  .userStories
  | all(.acceptanceCriteria | index("Verify in browser using dev-browser skill") != null)
' "$PRD_FILE")"
[[ "$browser_check_all" == "true" ]] || fail 'Every UI story should include "Verify in browser using dev-browser skill"'
echo "[$(timestamp)] ✅ Browser verification criteria present" | tee -a "$PROGRESS_FILE"

echo "[$(timestamp)] 🎉 Ralph spec validation PASSED for $branch" | tee -a "$PROGRESS_FILE"
echo "[$(timestamp)] ===== Ralph Spec Validation End =====" | tee -a "$PROGRESS_FILE"
echo "$branch" > "$STATE_FILE"

