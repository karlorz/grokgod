# grok-build Source Patches

This directory contains upstream source patches applied to `grok-build` for `grokgod`.

DeepSeek **benchmark isolation** is not a numbered patch: use wrapper
`grokgod eval` (`src/grokgod-eval.sh`, persist `eval-home`). Wire-format
DeepSeek fixes remain `0009` and `0010`.

`registry.tsv` in this directory is the machine-readable list of the patches
below (`id<TAB>name<TAB>file` plus `registry-version`/`base-sha` metadata). The
`grok status` persist block is rendered from it, and
`tests/patches/test_registry.sh` fails closed when it drifts from the patch
files, from the order below, or from `PINNED_BASE_SHA`.

## Patches

- `0001-normalize-plugin-skill-join.patch`: Normalizes manifest path joins by filtering out `Component::CurDir` (`.`) components so relative paths like `"./skills/"` resolve identically to `"skills"`.
- `0002-plan-mode-extra-writable.patch`: Plan-mode extra writable globs (`[plan_mode] extra_writable_globs`) and implement-via-subagents (default **true**): extra-glob Active writes, exit reminders, and `exit_plan_mode` PlanReady/EmptyPlan strings. Does not change the canonical session `plan.md`.
- `0003-session-persist-single.patch`: Session persistence control via `[session] persist_single` (default `false`). Headless / single-turn (`grok -p`) sessions skip disk persistence unless opted in; interactive sessions always persist. Adds `session.persist_single` to overlay allowlist.
- `0004-disable-builtin-deep-research.patch`: `[workflows.builtins] deep-research` kill-switch (compiled default **true**) plus `/plugin` → Workflows Space toggle (live slash, no `/settings` row). Explicit `false` hides the compiled-in `/deep-research` workflow so a plugin skill of the same name can own the slash command. The `/plugin` row stays listed when off. Overlay allowlist `workflows.builtins.deep-research`. grokgod install merges `false` when the key is missing.
- `0005-model-tools-deny-allow.patch`: Per-model tools gating via `[model."<id>".tools]` with `deny` and `allow` plain-name lists with removal-before-request semantics on both the client function-tool surface and the hosted splice (`x_search`, hosted `web_search`). Lets BYOK gateway model entries drop `web_search`/`web_fetch` while official `api.x.ai` models retain them.
- `0006-web-search-call-tolerant-parse.patch`: Tolerant parsing of hosted search-call stream items (`web_search_call`, `x_search_call`) missing the `action` field on in-progress frames from upstream gateways, injecting a minimal default `Search` action on deserialize error and dropping unknown output-item variants with a warning instead of aborting the turn.
- `0007-hosted-web-search-splice-decouple.patch`: Decouples the server-side hosted `web_search` tool splice from the client-side `WebSearchConfig` credential check. Preserves hosted search for BYOK models when logged out while maintaining explicit `disable_web_search` kill-switch and 0005 model deny semantics.
- `0008-claude-permissions-import-gate.patch`: `[compat.claude] permissions` gate (default true, env `GROK_CLAUDE_PERMISSIONS_ENABLED`) to skip Claude settings permissions resolution so host Claude deny rules do not block grok native tools.
- `0009-deepseek-chat-fix.patch`: Chat Completions usage `u32` fields accept JSON `null` as 0 via `deserialize_null_default`, so DeepSeek/Poe/CPA trailers with `reasoning_tokens: null` (and sibling usage ints) do not abort the turn.
- `0010-deepseek-chat-compact-lenient.patch`: Chat Completions SSE compact-JSON lenient parse (sibling of 0006 in `client.rs`). Allowlisted retry for missing/`null` `choices[].index` (and empty `delta` / usage ints) so CPA/Poe wrappers cannot force a new patch per omitted key. Does not invent `id`/`model`/`created`. Stacked after 0001–0009.
- `0011-ask-question-timeout-action.patch`: `[toolset.ask_user_question] timeout_action = "decline" | "recommended"` (default `decline`) plus env `GROK_ASK_USER_QUESTION_TIMEOUT_ACTION`. Timeout + `recommended` auto-selects `(Recommended)` labels (first match on single-select, all marked on multi-select) with honest auto-select tool text. Also includes idle-reset: `[toolset.ask_user_question] timeout_reset_on_activity = true` (default `true`, env `GROK_ASK_USER_QUESTION_TIMEOUT_IDLE_RESET`), restarting timeout on user key/click/focus-regain activity via ACP `x.ai/ask_user_question_activity`. No `/settings` row. Stacked after 0001–0010 because docs/persist/config_tests already carry earlier patches.
- `0012-protoc-dependency-output-portable.patch`: Makes `xai-proto-build` protoc dependency discovery portable by replacing Unix-only `/dev/stdout` and `/dev/null` output paths with temporary files. Parses the Make dependency target separator without breaking Windows drive letters, allowing native Windows release builds.
- `0013-same-session-compaction-warning.patch`: Counts successful same-session compactions separately from legacy attempt telemetry, persists the count, and shows an existing prompt-adjacent warning at the configurable limit (default 3; `0` disables). At the next round it recommends saving SkillWiki progress and handing off to a new session. Builtin status-line item `compacts` always paints `C0`, `C1`, … from that count (amber at the limit); grokgod install merges it into `~/.grok/config.toml`. Overlay allowlist `[session] compaction_round_warning_limit`. It does not add a default context footer or create/close sessions.
- `0014-deepseek-tool-image-hoist.patch`: Hoists tool-result images into an immediately following user message (`Attached image(s) from tool result:`) when `input_modalities` includes `"image"`, allowing DeepSeek and OpenAI Chat Completions endpoints to consume tool-returned images without protocol errors.
- `0015-cli-model-ephemeral.patch`: A startup `-m` / `--model` switch applies to that process only and does not write `[models].default`. A later `/model` still saves the preferred model.
- `0016-credit-limit-switch-model.patch`: Adds `Switch model & retry` immediately before `Try Again` in the paid weekly/credit-limit dialogs and as the final choice in the free-plan usage-limit paywall. The free-plan failure path retains the exact sent prompt through `RetryState::Retrying` and free-usage `RetryState::Exhausted`, then captures it before `PromptResponse` turn cleanup; non-free exhausted/failed paths keep their existing clear behavior. Upgrade choices retain their URLs, while only the `FreeUsageLimit` paywall (not a `RestrictedCommand` upsell) exposes the switch action. It opens the existing direct `/model` picker in the same session and, only after a successful switch from that picker, consumes the stashed failed prompt once through the existing front-queue retry path. Dismissal or switch failure keeps the prompt stashed and sends nothing on the old model; ordinary `/model` remains unchanged.
- `0017-welcome-logo-chat-accent.patch`: Welcome braille logo rests on `theme.accent_assistant` and shimmers to `theme.text_primary` with full-white peak shine (`SHINE = 1.0`).
- `0018-gemini-option-enum-null-schema.patch`: Recursively sanitizes generated advertised JSON Schema `enum` arrays to non-empty strings only. Optional enums keep their nullable `type` and optional/required semantics; an enum keyword is removed if no valid string members remain. Payload parsing is unchanged.
- `0019-plan-mode-globset-dependency.patch`: Declares the `globset` workspace dependency used by plan-mode glob matching in `xai-grok-shell`, so the stacked source patches resolve deterministically in CI.
- `0020-switch-model-complete-test-model-choice.patch`: Updates stale patch-0016 pager test constructors to the current `TaskResult::SwitchModelComplete { choice: ModelChoice, ... }` API. Tests-only follow-up; runtime behavior is unchanged.
- `0021-idle-resume-ignore-context-window-downgrade.patch`: Prevents idle-resume `/models-v2` refreshes from overwriting a larger live sampling context window with a smaller value (such as cli-chat-proxy 256k). Retains upgrades and matches response-header downgrade protection.
- `0022-background-task-process-group-cleanup.patch`: Terminates the full process group on background task kill and actor cleanup so leaked child processes spawned by background tasks do not survive actor teardown.
- `0023-usage-limit-retry-prompt-lifetime.patch`: Retains an independent exact-payload retry snapshot after assistant/tool activity and auto-compaction clear the cancellation rewind buffer. Transfers it to the usage-limit stash before terminal cleanup for paid/free failures, preserving combined text, images, and chips; completion, ordinary failure, cancellation, and session resets clear it. Explicit retry consumes the stash once without creating or replacing the session.
- `0024-content-filter-turn-recovery.patch`: Empty `StopReason::ContentFilter` recovery via `[compat.content_filter] action` (`retry_then_error` default, `error`, `retry`, `notice`), `max_retries` (default 3), and env `GROK_CONTENT_FILTER_ACTION`. Default `retry_then_error` auto-resamples empty ContentFilter up to 3 times before failing the turn, stashing the exact prompt, and offering Switch model & retry / Try Again on a dedicated pager card (not the credit-limit upsell). Overlay allowlist `compat.content_filter.action` / `max_retries`.
- `0025-mcp-elicitation-persist.patch`: Forward Computer Use MCP `_meta.persist` (`session`/`always`) onto ACP `_x.ai/mcp/elicit` as a first-class offer array, and return a selected scalar on accept as MCP `_meta.persist`. Allow once stays accept with no persist. TUI one-shot cards stay allow-once. Unknown tokens are dropped; unoffered selections cancel.
- `0026-cua-turn-end-release.patch`: Await hidden `cua_repl.turn_ended` on native turn completion, failure, cancellation, and Session close. Carry matching session/prompt MCP metadata. On macOS, wrap the configured trusted Sky service with its native `ComputerUseIPCCodexTurnEndedRequest` bridge; preserve MCP/REPL state and elicitation. Missing cleanup blocks tool admission; cleanup errors disable the connection.
- `0027-ask-question-timeout-metadata.patch`: Adds an optional `timeout` countdown to the `x.ai/ask_user_question` ACP request: `{ "deadlineUnixMs": <integer Unix ms>, "action": "recommended" | "decline" }`. The native `ask_user_question` tool resolves it from the effective params already used to arm its monotonic timer and ships it on the in-process request; the shell coordinator copies it onto the wire unchanged, so timeout config resolution stays in one place. The field is omitted when the timer is disabled, preserving the legacy payload and older clients. Stacked after `0011` (timeout source) and `0001`–`0026` (its `mod.rs`/`types.rs` context). Patch 0028 adds native acknowledgement of activity resets so clients can refresh deadlines from the authoritative timer. Overlay/`/settings` surfaces are unchanged.

- `0028-ask-question-activity-ack.patch`: Adds the ACP request `x.ai/ask_user_question_activity` (SDK wire method `_x.ai/ask_user_question_activity`) with `{sessionId,toolCallId}`. Returns `{timeout:{deadlineUnixMs,action,resetOnActivity:true}}` only after the native sleep resets, otherwise `{timeout:null}`. The session-scoped existing channel carries an optional oneshot acknowledgement, bounded to two seconds; unknown, closed, timer-disabled, reset-disabled and non-interactive questions return null. Initial question metadata includes optional `resetOnActivity` from the effective native settings. Legacy notifications still reset without acknowledgement. No answers/cancellation or host timer calculations are involved. Stacked after 0027; its patch bytes remain unchanged.
- `0029-chat-finish-reason-unknown-variant.patch`: Chat Completions `finish_reason` handling beside 0010 in `client.rs`. Unknown-variant `error` becomes retryable `SamplingError::StreamError`; `repeat` rewrites to `stop`; any other unknown value stays fail-closed. One combined sanitize pass covers missing/`null` compact fields plus finish_reason, including the non-stream `ChatCompletionResponse` parse. Does not change the 0010 patch file. Stacked after 0001–0028.

## Target Commit

- Base commit: `grok-build` commit `2bdd1d6a` (`2bdd1d6a6369de0e8c68132ea4539e9abd9e14a8`) — origin/main after the 1.0.45 pin; patches 0001–0029 are authored/rebased against this base. Source mode still tracks the moving `origin/main`; this is the patch-authorship/release pin.

## Verification

To verify that a patch applies cleanly against the base commit:

```bash
git -C <grok-build-checkout> apply --check patches/0001-normalize-plugin-skill-join.patch
```

## Regeneration

To regenerate or update a patch:

1. Create a worktree of `grok-build` at base commit `2bdd1d6a`:
   ```bash
   git -C /path/to/grok-build worktree add /tmp/grokbuild-patch-wt 2bdd1d6a
   ```
2. Apply changes and create the patch:
   ```bash
   git -C /tmp/grokbuild-patch-wt diff > patches/0001-normalize-plugin-skill-join.patch
   ```
3. Test applying in a clean verification worktree:
   ```bash
   git -C /tmp/grokbuild-verify-wt apply --check patches/0001-normalize-plugin-skill-join.patch
   ```

## Fail-Closed Policy

All patch applications must fail closed: if `git apply --check` or `git apply` exits with a non-zero status, build pipelines must halt immediately without building or distributing modified binaries.

## Computer Use verification limits

Patches 0025 and 0026 have focused native tests, full-stack application checks,
and a verified Mac source build. Direct native probes verified ended-turn input
rejection while REPL bindings survive. Full Clock-through-ACP completion,
cancellation, next-turn reuse, and visible overlay disappearance remain pending.
The macOS release bridge depends on the installed private Sky IPC contract;
Windows and Linux use the hidden notification without live acceptance evidence.
Cleanup is bounded to three seconds; there is no active-turn idle timer or
SIGKILL cleanup guarantee.
