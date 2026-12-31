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

excluded_tool_args=(--excluded-tools semantic_code_search lexical_code_search)
yq -o=json -I=0 'explode(.)' \
  "$repo_root/.github/workflows/owner-feedback-shadow.yml" \
  "$repo_root/.github/workflows/owner-feedback-shadow.lock.yml" |
jq -se --arg exclusions "${excluded_tool_args[*]}" '
  def job_permissions_ok($oidc_jobs):
    all(.jobs | to_entries[]; .key as $job |
      (.value.permissions // {}) |
      type == "object" and
      (.["id-token"] // "none") ==
        (if $oidc_jobs | index($job) then "write" else "none" end) and
      all(del(.["id-token"]) | to_entries[];
        .value == "read" or .value == "none" or
        (.key == "copilot-requests" and .value == "write")));

  . as [$caller, $compiled] |
  [$compiled.jobs.agent.steps[] | select(.id == "agentic_execution")] as $agent |
  ($caller.on | keys == ["workflow_dispatch"]) and
  ($compiled.on | keys == ["workflow_call"]) and
  ($caller.concurrency == {"group":"owner-feedback","cancel-in-progress":false}) and
  ($caller.jobs.profile.if ==
    "github.ref == format('\''refs/heads/{0}'\'', github.event.repository.default_branch)") and
  ($caller.jobs.shadow.uses == "./.github/workflows/owner-feedback-shadow.lock.yml") and
  ($caller.jobs.shadow.needs == "profile") and
  ($caller.jobs.shadow.with.expected_sha == "${{ inputs.expected_sha }}") and
  ($caller.jobs.shadow.with.window_end == "${{ inputs.window_end }}") and
  ($caller.jobs.profile.outputs.review == "${{ steps.profile.outputs.review }}") and
  ($caller.jobs.shadow.with.review == "${{ needs.profile.outputs.review }}") and
  ($caller | tostring | contains("secrets.") | not) and
  all(.[]; all(.jobs[]; .secrets == null and .environment == null)) and
  ($caller.permissions == {"contents":"read"}) and
  ($compiled.permissions == {}) and
  ($caller | job_permissions_ok(["shadow"])) and
  ($compiled | job_permissions_ok(["activation", "conclusion"])) and
  ($compiled.jobs.safe_outputs.env.GH_AW_SAFE_OUTPUTS_STAGED == "true") and
  ($agent | length == 1) and
  ($agent[0] |
    .env.COPILOT_MODEL == "${{ fromJSON(inputs.review).model }}" and
    .env.SHADOW_REVIEW == "${{ inputs.review }}" and
    .env.SHADOW_TARGET_SHA == "${{ inputs.expected_sha }}" and
    .env.SHADOW_WINDOW_END == "${{ inputs.window_end }}" and
    ([.env.COPILOT_PROVIDER_MAX_PROMPT_TOKENS, .env.COPILOT_PROVIDER_MAX_OUTPUT_TOKENS] |
      all(tostring | test("^[1-9][0-9]*$")) and (map(tonumber) | add <= 1000000)) and
    .env.GH_AW_ENGINE_CWD == "factory" and
    # The harness derives URL approvals from AWF. Saving pages and reading session logs need local file access.
    (.env.AWF_REFLECT_ENABLED | tostring) == "1" and
    (.run | contains("factory_shadow_harness.cjs") and contains(" --disable-builtin-mcps ") and
      contains(" --allow-tool write ") and contains(" --allow-all-paths ") and
      contains(" \($exclusions) --")))
' > /dev/null || {
  printf 'FAIL: shadow admission, secret/permission boundary, staging, comparison inputs, profile binding, token limits, or tool flags\n' >&2
  exit 1
}
printf 'PASS: shadow admission, no inherited secrets, read-only repository, scoped OIDC, comparison inputs, staging and tool flags\n'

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
if [[ ${0##*/} == timeout ]]; then
  printf '%s\n' "$AI_BUDGET_MINUTES" "$AI_DEADLINE_UTC" > "$AI_TEST_ARGS.budget"
fi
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

run_fixture() {
  local cli_status=$1
  shift
  : > "$temp_dir/actual"
  actual_status=0
  PATH="$temp_dir/bin:$PATH" \
    AI_TEST_ARGS="$temp_dir/actual" AI_TEST_EXIT="$cli_status" \
    "$@" > "$temp_dir/output" 2>&1 || actual_status=$?
}

run_launcher() {
  run_fixture "$1" bash "$temp_dir/scripts/ai.sh" --prompt "$prompt" "${@:2}"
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
shared_args=(--disable-builtin-mcps "${excluded_tool_args[@]}"
  --prompt "$prompt" --yolo)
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

cp "$repo_root/scripts/owner-feedback-shadow.cjs" "$temp_dir/scripts/factory_shadow_harness.cjs"
cp "$temp_dir/bin/copilot" "$temp_dir/bin/timeout"
shadow=(node scripts/factory_shadow_harness.cjs fixture-cli --prompt "$prompt")
for selection in 'false default' 'true long_context'; do
  read -r long_context context <<< "$selection"
  case_name="shadow $context profile, deadline and failure propagation"
  review=$(jq -c --argjson long "$long_context" '.default | .longContext = $long' .github/model-config.json)
  COPILOT_MODEL=fixture-default SHADOW_REVIEW="$review" run_fixture 37 "${shadow[@]}"
  assert_status 37
  assert_args timeout --verbose --kill-after=30s 30m "$(node -p process.execPath)" \
    "$(pwd -P)/scripts/copilot_harness.cjs" fixture-cli --reasoning-effort medium \
    --context "$context" --prompt "$prompt"
  jq -Rse 'split("\n") | .[0] == "30" and
    (.[1] | sub("\\.[0-9]+Z$"; "Z") | fromdateiso8601 - now | . > 1790 and . <= 1800)
  ' "$temp_dir/actual.budget" > /dev/null || fail 'absolute deadline or budget changed'
done

for invalid in '{"model":"other"}' '{"reasoningEffort":null}' '{"longContext":"false"}'; do
  case_name="shadow rejects $invalid before native invocation"
  review=$(jq -c --argjson invalid "$invalid" '.default + $invalid' .github/model-config.json)
  COPILOT_MODEL=fixture-default SHADOW_REVIEW="$review" run_fixture 0 "${shadow[@]}"
  (( actual_status != 0 )) || fail 'invalid profile succeeded'
  [[ ! -s "$temp_dir/actual" ]] || fail 'invalid profile invoked the native harness'
done
printf 'PASS: shadow profile arguments, absolute deadline, hard timeout and failure propagation\n'
