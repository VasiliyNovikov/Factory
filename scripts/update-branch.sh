#!/usr/bin/env bash
set -euo pipefail

# Only an assessed, base-only push can finish without the implementation AI.
if ! read -r issue pr router head push_sha digest < <(jq -r --arg ref "$GITHUB_REF" '
  .inputs as $i | ($i.source | fromjson) as $s | select(
  $s.event == "push" and $s.ref == $ref and
  (($s | keys) - ["event", "ref", "after", "issue_number", "pr_number", "base_context"] == []) and
  (($s.issue_number // $i.issue_number | tostring) == $i.issue_number) and
  (($s.pr_number // $i.source_pr | tostring) == $i.source_pr) and
  all($i.issue_number, $i.source_pr, $i.router_run_id; test("^[1-9][0-9]*\\z")) and
  all($i.head_sha, $s.after; type == "string" and test("^[0-9a-f]{40}\\z")) and
  ($s.base_context // "" | test("^[0-9a-f]{64}\\z"))) |
  [$i.issue_number, $i.source_pr, $i.router_run_id, $i.head_sha, $s.after, $s.base_context] | @tsv
' "$GITHUB_EVENT_PATH"); then
  echo 'No assessed push-only assignment; continuing with Copilot.'
  exit 0
fi

report() {
  local link="https://github.com/$TARGET_REPOSITORY/pull/$pr"
  local source="https://github.com/$FACTORY_REPOSITORY/actions/runs/$router"
  printf '\n**[%s#%s](%s)** (issue #%s, [router](%s) push %s), head %s, base %s: %s\n' \
    "$TARGET_REPOSITORY" "$pr" "$link" "$issue" "$source" "$push_sha" \
    "$head" "${base:-unverified}" "$1" | tee -a "$GITHUB_STEP_SUMMARY"
}

on_exit() {
  if (( $? != 0 )); then
    report "Native update failed: $operation. Copilot must reconcile before any further action."
    printf 'NATIVE_UPDATE_FAILURE=%s\n' "$operation" >> "$GITHUB_ENV"
  fi
}
trap on_exit EXIT

operation="built-in Actions read of router run $router"
: "${GH_TOKEN:?Factory App token is required}"
run=$(GH_TOKEN="${GITHUB_TOKEN:?}" gh api "repos/$FACTORY_REPOSITORY/actions/runs/$router")
if ! jq -e --arg repo "$FACTORY_REPOSITORY" --arg sha "$push_sha" --arg ref "$GITHUB_REF" '
  .repository.full_name == $repo and .path == ".github/workflows/factory-router.yml" and
  .event == "push" and .head_sha == $sha and "refs/heads/" + .head_branch == $ref
' <<< "$run" > /dev/null; then
  report "Not a matching push router run; handing off to Copilot."
  exit 0
fi

context() {
  bash "$FACTORY_ROOT/scripts/base-context.sh" "$issue" "$pr"
}

operation="Factory App issue and PR context read"
before=$(context)
if [[ $(jq -r .base_context <<< "$before") != "$digest" ]]; then
  report "Router and App context digests differ or evidence is incomplete; handing off to Copilot."
  exit 0
fi
base=$(jq -r .defaultBranchRef.target.oid <<< "$before")
if ! jq -e --arg repo "$TARGET_REPOSITORY" --arg bot "$FACTORY_LOGIN" --arg issue "$issue" \
  --arg pr "$pr" --arg ref "$GITHUB_REF" --arg head "$head" '
  def eligible:
    .state == "OPEN" and ([.labels.nodes[].name] |
      index("triaged") != null and map(select(startswith("factory-issue-"))) == ["factory-issue-" + $issue]);
  .nameWithOwner == $repo and "refs/heads/" + .defaultBranchRef.name == $ref and
  (.issue.number | tostring) == $issue and (.pullRequest.number | tostring) == $pr and
  .defaultBranchRef.name == .pullRequest.baseRefName and
  (.issue | eligible) and (.pullRequest | eligible and
    .author.__typename == "Bot" and (.author.login + "[bot]" == $bot or .author.login == $bot) and
    .headRepository.nameWithOwner == $repo and .headRefName == "factory/issue-" + $issue and
    .headRefName != .baseRefName and .headRef.target.oid == $head)
' <<< "$before" > /dev/null; then
  report "Eligibility or refs changed; handing off to Copilot."
  exit 0
fi

operation="Factory App fetch of live base"
git -C "$TARGET_ROOT" cat-file -e "$base" || git -C "$TARGET_ROOT" fetch --quiet --no-tags origin "$base"
operation="local merge check"
if git -C "$TARGET_ROOT" merge-base --is-ancestor "$base" "$head"; then
  report "Already current; verified with router $router (built-in Actions), App context and local ancestry."
else
  [[ $? == 1 ]] || exit 1
  tree=$(git -C "$TARGET_ROOT" merge-tree --write-tree "$head" "$base") || {
    [[ $? == 1 ]] || exit 1
    report "Merge conflict; handing off to Copilot."
    exit 0
  }

  endpoint="repos/$TARGET_REPOSITORY/pulls/$pr"
  operation="Factory App PUT $endpoint/update-branch"
  status=$(gh api --include --silent --method PUT "$endpoint/update-branch" -f expected_head_sha="$head" |
    awk 'NR == 1 && $2 ~ /^[0-9]{3}$/ {print $2}') && [[ $status == 202 ]] || {
    operation+=" (HTTP ${status:-unknown})"
    exit 1
  }
  operation="Factory App read of the accepted update"
  for delay in 1 2 4 8 16; do
    sleep "$delay"
    published=$(gh api "$endpoint" --jq .head.sha)
    [[ $published == "$head" ]] || break
  done

  operation="Factory App post-update context read"
  after=$(context)
  operation="unverified published head, parents, merge tree or approval context"
  jq -e --arg head "$head" --arg base "$base" --arg tree "$tree" \
    --arg published "$published" --arg digest "$digest" '
    .base_context == $digest and (.pullRequest.headRef.target |
      .oid == $published and .oid != $head and [.parents.nodes[].oid] == [$head, $base] and .tree.oid == $tree)
  ' <<< "$after" > /dev/null
  report "Verified native update to \`$published\` (ordered parents above, clean tree \`$tree\`).
Built-in Actions verified the router; Factory App PUT and fresh PR/context reads passed.
Offline CI and independent review follow."
fi
printf 'verified=true\n' >> "$GITHUB_OUTPUT"
