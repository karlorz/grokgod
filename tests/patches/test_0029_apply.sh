#!/bin/sh
set -eu

# test_0029_apply.sh: Verify 0029-chat-finish-reason-unknown-variant.patch
# exists, carries the finish_reason contract, and applies cleanly against
# PINNED_BASE_SHA after 0001-0028. No cargo build is performed.

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
PATCH_0029="$REPO_ROOT/patches/0029-chat-finish-reason-unknown-variant.patch"
PIN_SHA="$(awk -F '\t' '$1 == "base-sha" { print $2 }' "$REPO_ROOT/patches/registry.tsv")"
[ -n "$PIN_SHA" ] || { echo "FAIL: patch registry base-sha missing" >&2; exit 1; }
REAL_GROK_BUILD="${REAL_GROK_BUILD:-/Users/karlchow/Desktop/code/grok-build}"
[ "${CI:-0}" = "1" ] && REAL_GROK_BUILD="/nonexistent"

echo "=== Running 0029 chat finish_reason unknown-variant patch tests ==="
[ -s "$PATCH_0029" ] || { echo "FAIL: 0029 patch missing or empty" >&2; exit 1; }

python3 - "$PATCH_0029" <<'PYTEST'
import re, sys
from pathlib import Path
patch = Path(sys.argv[1]).read_text()
files = re.findall(r"^diff --git a/(.*?) b/", patch, re.MULTILINE)
assert files == ["crates/codegen/xai-grok-sampler/src/client.rs"], files
added = "\n".join(line[1:] for line in patch.splitlines() if line.startswith("+") and not line.startswith("+++"))
for needle in (
    "is_unknown_finish_reason_error",
    "apply_finish_reason_policy",
    "deserialize_chat_completion_response",
    'error_type: "upstream_finish_reason"',
    'SamplingError::StreamError',
    "finish_reason error must be StreamError",
    "repeat should rewrite to stop",
    "unknown finish_reason must fail closed",
    "combined missing index and error must be StreamError",
):
    assert needle in added, needle
assert "0010-deepseek-chat-compact-lenient" not in patch
print("PASS: 0029 finish_reason contract and focused tests")
PYTEST

if ! git -C "$REAL_GROK_BUILD" rev-parse --git-dir >/dev/null 2>&1; then
  echo "SKIP: real grok-build checkout unavailable"
  echo "=== Patch 0029 tests passed ==="
  exit 0
fi

TMP_WT="$(mktemp -d -t grokgod-test-0029-wt-XXXXXX)"
cleanup() {
  git -C "$REAL_GROK_BUILD" worktree remove --force "$TMP_WT" >/dev/null 2>&1 || true
}
trap cleanup EXIT INT TERM
git -C "$REAL_GROK_BUILD" worktree add --detach "$TMP_WT" "$PIN_SHA" >/dev/null 2>&1 || {
  echo "FAIL: could not create detached worktree at $PIN_SHA" >&2
  exit 1
}
for predecessor in "$REPO_ROOT"/patches/*.patch; do
  [ -f "$predecessor" ] || continue
  [ "$predecessor" = "$PATCH_0029" ] && break
  git -C "$TMP_WT" apply --check "$predecessor"
  git -C "$TMP_WT" apply "$predecessor"
done
git -C "$TMP_WT" apply --check "$PATCH_0029"
git -C "$TMP_WT" apply "$PATCH_0029"
git -C "$TMP_WT" diff --check
echo "PASS: 0029 applies after full predecessor stack at $PIN_SHA"

echo "=== Patch 0029 tests passed ==="
