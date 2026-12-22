#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
for script in "$repo_root"/scripts/*.sh; do
  bash -n "$script"
done
jq -se 'length == 1 and (.[0] | type == "object")' \
  "$repo_root/.github/model-config.json" > /dev/null || {
  printf 'FAIL: model-config.json must contain one JSON object\n' >&2
  exit 1
}
printf 'PASS: shell syntax and model JSON\n'

profile_references=$(
  yq -o=json -I=0 '
    explode(.) |
    ((select(fileIndex == 0) | .inputs.profile.default),
     (select(fileIndex > 0) | .jobs[].steps[]? |
      select(.uses == "./factory/.github/actions/ai" or .uses == "./.github/actions/ai") |
      .with | select(has("profile")) | .profile)) |
    {"file": filename, "line": line, "profile": .}
  ' "$repo_root/.github/actions/ai/action.yml" "$repo_root"/.github/workflows/*.yml
)
jq -s --slurpfile profiles "$repo_root/.github/model-config.json" '
  .[] | . as $reference |
  if (.profile | type) == "string" and ($profiles[0] | has($reference.profile))
  then empty
  else error("\(.file):\(.line): unknown model profile \(.profile | tojson)")
  end
' <<< "$profile_references"
printf 'PASS: shared AI action default and workflow model profiles\n'

temp_dir=$(mktemp -d)
trap 'rm -rf -- "$temp_dir"' EXIT
mkdir -p "$temp_dir/bin" "$temp_dir/scripts" "$temp_dir/.github"

# Exercise unchanged production code without pinning the live model choices.
cp -- "$repo_root/scripts/ai.sh" "$temp_dir/scripts/ai.sh"
cat > "$temp_dir/.github/model-config.json" <<'JSON'
{
  "default": {
    "model": "fixture-default",
    "reasoningEffort": "medium",
    "longContext": false
  },
  "extended": {
    "model": "fixture-extended",
    "reasoningEffort": "high",
    "longContext": true
  },
  "fusion-standard": {
    "model": "fusion",
    "reasoningEffort": "standard",
    "longContext": false
  },
  "fusion-high": {
    "model": "fusion",
    "reasoningEffort": "high",
    "longContext": true
  },
  "fusion-max": {
    "model": "fusion",
    "reasoningEffort": "max"
  }
}
JSON

cat > "$temp_dir/bin/copilot" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\0' "${0##*/}" "$@" >> "$AI_TEST_ARGS"
if [[ "$AI_TEST_EXIT" != 0 ]]; then
  printf 'fixture CLI failure\n' >&2
fi
exit "$AI_TEST_EXIT"
SH
chmod +x "$temp_dir/bin/copilot"

prompt=$'  "double quotes" and \'single quotes\'\n$HOME $(printf expanded) `printf expanded`; * ? [abc] | & < > \\\n--literal-option\n\n'

fail() {
  printf 'FAIL: %s: %s\n' "$case_name" "$1" >&2
  cat "$temp_dir/output" >&2
  exit 1
}

run_launcher() {
  local cli_status=$1
  shift
  : > "$temp_dir/actual"
  actual_status=0
  PATH="$temp_dir/bin:$PATH" \
    AI_TEST_ARGS="$temp_dir/actual" AI_TEST_EXIT="$cli_status" \
    bash "$temp_dir/scripts/ai.sh" --prompt "$prompt" "$@" \
      > "$temp_dir/output" 2>&1 || actual_status=$?
}

assert_status() {
  [[ "$actual_status" == "$1" ]] \
    || fail "expected exit $1, received $actual_status"
}

assert_args() {
  printf '%s\0' "$@" > "$temp_dir/expected"
  if ! cmp -s "$temp_dir/expected" "$temp_dir/actual"; then
    printf 'Expected arguments:\n' >&2
    jq -Rs 'split("\u0000")[:-1]' "$temp_dir/expected" >&2
    printf 'Received arguments:\n' >&2
    jq -Rs 'split("\u0000")[:-1]' "$temp_dir/actual" >&2
    fail 'CLI arguments differ'
  fi
}

cd -- "$temp_dir"
shared_args=(--disable-builtin-mcps --excluded-tools semantic_code_search lexical_code_search
  --enable-memory --prompt "$prompt" --yolo)
default_args=(copilot --model fixture-default --reasoning-effort medium
  --context default "${shared_args[@]}")
extended_args=(copilot --model fixture-extended --reasoning-effort high
  --context long_context "${shared_args[@]}")

case_name='copilot default profile and literal prompt'
run_launcher 0
assert_status 0
assert_args "${default_args[@]}"

case_name='copilot selected profile and literal prompt'
run_launcher 0 --profile extended
assert_status 0
assert_args "${extended_args[@]}"

case_name='copilot CLI failure'
run_launcher 37 --profile extended
assert_status 37
assert_args "${extended_args[@]}"

for selection in 'standard default' 'high long_context' 'max default'; do
  read -r tier context <<< "$selection"
  case_name="copilot Fusion $tier profile and literal prompt"
  run_launcher 0 --profile "fusion-$tier"
  assert_status 0
  assert_args copilot --model fusion --fusion-tier "$tier" \
    --context "$context" "${shared_args[@]}"
done

case_name='copilot Fusion CLI failure'
run_launcher 37 --profile fusion-max
assert_status 37
assert_args copilot --model fusion --fusion-tier max \
  --context default "${shared_args[@]}"
grep -qx 'fixture CLI failure' "$temp_dir/output" \
  || fail 'CLI error was not preserved'

case_name='copilot unknown profile'
run_launcher 0 --profile missing
(( actual_status != 0 )) || fail 'unknown profile succeeded'
[[ ! -s "$temp_dir/actual" ]] || fail 'unknown profile invoked a CLI'

case_name='copilot unknown argument'
run_launcher 0 --unknown
(( actual_status != 0 )) || fail 'unknown argument succeeded'
[[ ! -s "$temp_dir/actual" ]] || fail 'unknown argument invoked a CLI'

for context in '"false"' null; do
  case_name="copilot invalid context $context"
  jq --argjson context "$context" '.extended.longContext = $context' \
    "$temp_dir/.github/model-config.json" > "$temp_dir/invalid-context.json"
  mv -- "$temp_dir/invalid-context.json" "$temp_dir/.github/model-config.json"
  run_launcher 0 --profile extended
  assert_status 1
  grep -Fq "Invalid model profile 'extended'" "$temp_dir/output" \
    || fail 'invalid context did not name the profile'
  [[ ! -s "$temp_dir/actual" ]] || fail 'invalid context invoked a CLI'
done

printf 'PASS: copilot direct/Fusion profiles, literal prompt, exit status, and invalid arguments\n'

# Use a disposable Git history and only stub GitHub and polling delays.
export FACTORY_ROOT="$repo_root" TARGET_ROOT="$temp_dir" PATH="$temp_dir/bin:$PATH"
export TARGET_OWNER=owner TARGET_NAME=repo TARGET_REPOSITORY=owner/repo FACTORY_REPOSITORY=owner/repo
export GITHUB_REF=refs/heads/main FACTORY_LOGIN='worker[bot]' GH_TOKEN=app GITHUB_TOKEN=actions
export GITHUB_EVENT_PATH=event GITHUB_OUTPUT=result GITHUB_ENV=handoff GITHUB_STEP_SUMMARY=summary
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.org GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.org
git init -q
tree=$(git mktree < /dev/null)
root=$(git commit-tree "$tree" -m root)
head=$(git commit-tree "$tree" -p "$root" -m head)
FACTORY_SHA=$(git commit-tree "$tree" -p "$root" -m base)
merged=$(git commit-tree "$tree" -p "$head" -p "$FACTORY_SHA" -m update)
export FACTORY_SHA head router_sha="$FACTORY_SHA"

cat > bin/gh <<'SH'
#!/usr/bin/env bash
set -euo pipefail
if [[ $2 == repos/owner/repo/actions/runs/42 ]]; then
  [[ $GH_TOKEN == actions ]]
  jq -n --arg sha "$router_sha" '{event:"push", head_sha:$sha, head_branch:"main",
    repository:{full_name:"owner/repo"}, path:".github/workflows/factory-router.yml"}'
  exit
fi
[[ $GH_TOKEN == app ]]
case "$*" in
  'api graphql '*) cat live ;;
  *'PUT repos/owner/repo/pulls/2/update-branch'*)
    [[ $* == *"expected_head_sha=$head"* ]]
    echo put >> writes
    echo 'HTTP/2.0 202 Accepted'
    cp published live ;;
  'api repos/owner/repo/pulls/2 '*) jq -r .data.repository.pullRequest.headRef.target.oid live ;;
  *) exit 1 ;;
esac
SH
printf '#!/bin/sh\nexit 0\n' > bin/sleep
chmod +x bin/gh bin/sleep

jq -n --arg base "$FACTORY_SHA" --arg head "$head" '
  {state:"OPEN", labels:{nodes:[{name:"triaged"},{name:"factory-issue-1"}]}} as $eligible |
  {data:{repository:{nameWithOwner:"owner/repo",defaultBranchRef:{name:"main",target:{oid:$base}},
    pullRequests:{nodes:[{number:2}]},
    issue:($eligible + {number:1,subIssues:{totalCount:0},comments:{nodes:[{body:"Approved"}]}}),
    pullRequest:($eligible + {number:2,author:{__typename:"Bot",login:"worker"},
      headRepository:{nameWithOwner:"owner/repo"},headRefName:"factory/issue-1",headRef:{target:{oid:$head}},
      baseRefName:"main",baseRef:{target:{oid:$base}}})}}}
' > original
cp original live
"$repo_root/scripts/base-context.sh" 1 2 | jq -e --arg push "$router_sha" --arg head "$head" '
  {inputs:{issue_number:"1",source_pr:"2",router_run_id:"42",head_sha:$head,
    source:({event:"push",ref:"refs/heads/main",after:$push,base_context:.base_context}|tojson)}}
' > event

with_base() {
  jq --arg base "$1" '.data.repository |= ((.defaultBranchRef, .pullRequest.baseRef).target.oid = $base)'
}

updated_context() {
  jq --arg sha "$merged" --arg tree "$tree" '
    .data.repository.pullRequest |= (.headRef.target = {oid:$sha,tree:{oid:$tree},
      parents:{nodes:[.headRef.target,.baseRef.target]}})
  ' live
}
updated_context > clean

case_name='incomplete evidence must not qualify for a native update'
jq '.data.repository.issue.comments.pageInfo.hasNextPage=true' original > live
"$repo_root/scripts/base-context.sh" 1 2 | jq -e '.base_context == null' > output || fail 'issued a digest'

case_name='unrelated push router must not update'
cp original live
router_sha="$root" "$repo_root/scripts/update-branch.sh" > output
[[ ! -s writes && ! -s result ]] || fail 'unexpected update or verification'

case_name='changed approval, moved head or inconsistent base must not update'
for change in '.issue.comments.nodes[0].body="Revoked"' '.pullRequest.headRef.target.oid="moved"' \
  '.pullRequest.baseRef.target = .pullRequest.headRef.target'; do
  jq ".data.repository |= ($change)" original > live
  "$repo_root/scripts/update-branch.sh" > output
  [[ ! -s writes && ! -s result ]] || fail 'unexpected update or verification'
done

case_name='accepted update without a verified merge'
for change in '.oid=.parents.nodes[0].oid' '.parents.nodes |= reverse' '.tree.oid="different"'; do
  cp original live
  jq ".data.repository.pullRequest.headRef.target |= ($change)" clean > published
  : > handoff
  if "$repo_root/scripts/update-branch.sh" > output; then fail 'unverified update succeeded'; fi
  [[ -s handoff && ! -s result ]] || fail 'missing failure handoff'
done

assert_update() {
  : > writes
  : > result
  "$repo_root/scripts/update-branch.sh" > output || fail 'native update failed'
  [[ $(cat writes) == put && $(cat result) == verified=true ]] || fail 'expected one verified update'
}

case_name='verified native update'
cp original live
cp clean published
assert_update

case_name='pushes before dispatch, after checkout and before verification'
FACTORY_SHA=$(git commit-tree "$tree" -p "$router_sha" -m worker)
git update-ref refs/heads/main "$FACTORY_SHA"
git update-ref refs/heads/factory/issue-1 "$head"
git clone -q --no-checkout . checkout
echo change > file
git add file
tree=$(git write-tree)
base=$(git commit-tree "$tree" -p "$FACTORY_SHA" -m live)
merged=$(git commit-tree "$tree" -p "$head" -p "$base" -m update)
later=$(git commit-tree "$tree" -p "$base" -m later)
git update-ref refs/heads/main "$later"
with_base "$base" < original > live
updated_context | with_base "$later" > published
TARGET_ROOT="$temp_dir/checkout" assert_update
printf 'PASS: native base-update guards, publication and failure handoff\n'
