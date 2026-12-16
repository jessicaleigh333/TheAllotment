#!/usr/bin/env bash
# Trusted main only. Keeps screenshot history and opens a review PR; no auto merge.
set -euo pipefail
: "${GITHUB_REPOSITORY:?}"
: "${GITHUB_SHA:?}"
: "${GH_TOKEN:?}"
if [[ "${GITHUB_REF:-}" != refs/heads/main ]]; then
  echo 'Automatic publication is restricted to accepted main revisions.' >&2
  exit 1
fi
capture_run=${1:?Capture artifact directory required}
capture_sha=$(python -c 'import json,sys;print(json.load(open(sys.argv[1]))["game"]["commit"])' "$capture_run/manifest.json")
[[ "$capture_sha" == "$GITHUB_SHA" ]] || { echo 'Capture does not match the trusted source commit.' >&2; exit 1; }
snapshot_branch=docs/visual-playtest-latest
if git ls-remote --exit-code origin "refs/heads/$snapshot_branch" > /dev/null; then
  git fetch origin "$snapshot_branch"
  git checkout -B "$snapshot_branch" FETCH_HEAD
  git merge --no-edit "$GITHUB_SHA"
else
  git checkout -b "$snapshot_branch" "$GITHUB_SHA"
fi
# The publishing branch must contain no private code changes beyond screenshot files.
git diff --exit-code "$GITHUB_SHA" -- . ':!docs/screenshots/**'
python -m tools.visual_playtest.inventory publish "$capture_run" --merge
python -m tools.visual_playtest check docs/screenshots/latest
git add docs/screenshots
if git diff --cached --quiet; then exit 0; fi
git commit -m "Refresh actual game screenshots for ${capture_sha:0:12}"
git push origin "HEAD:refs/heads/$snapshot_branch"
existing_pr=$(gh pr list --repo "$GITHUB_REPOSITORY" --head "$snapshot_branch" --base main --state open --json number --jq '.[0].number // empty')
if [[ -z "$existing_pr" ]]; then
  body_file=$(mktemp)
  cat > "$body_file" <<EOF
Actual isolated Godot screenshots for accepted game commit $capture_sha.

See docs/screenshots/latest/README.md for access, provenance and renderer diagnostics. Earlier snapshots remain in dated archives. Automated captures await visual review; this PR does not approve art, change gameplay or merge itself.
EOF
  if ! gh pr create --repo "$GITHUB_REPOSITORY" --base main --head "$snapshot_branch" --title 'Refresh actual game screenshots' --body-file "$body_file"; then
    echo "Screenshots are saved on $snapshot_branch. Automatic PR creation was unavailable; the branch remains directly reviewable on GitHub."
    if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
      echo "Actual screenshots published: https://github.com/$GITHUB_REPOSITORY/tree/$snapshot_branch/docs/screenshots/latest . Automatic PR creation was unavailable." >> "$GITHUB_STEP_SUMMARY"
    fi
  fi
  rm "$body_file"
fi
