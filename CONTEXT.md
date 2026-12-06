# grokgod

ClawGod-style persist wrapper around official Grok Build. This glossary is the
shared language for what grokgod keeps across `grok update`, not a spec.

## Language

**Source patch**:
A `git apply` diff under `patches/` against a pinned grok-build SHA. Re-applied
on `grok update` / `grokgod update`. Current set: `0001-normalize-plugin-skill-join`,
`0002-plan-mode-extra-writable`, `0003-session-persist-single`, `0004-disable-builtin-deep-research`,
`0005-model-tools-deny-allow`, `0006-web-search-call-tolerant-parse`, `0007-hosted-web-search-splice-decouple`,
`0008-claude-permissions-import-gate`, `0009-deepseek-chat-fix`,
`0010-deepseek-chat-compact-lenient`, `0011-ask-question-timeout-action`,
`0012-protoc-dependency-output-portable`, `0013-same-session-compaction-warning`,
`0014-deepseek-tool-image-hoist`, `0015-cli-model-ephemeral`,
`0016-credit-limit-switch-model`, `0017-welcome-logo-chat-accent`,
`0018-gemini-option-enum-null-schema`, `0019-plan-mode-globset-dependency`,
`0020-switch-model-complete-test-model-choice`,
`0021-idle-resume-ignore-context-window-downgrade`,
`0022-background-task-process-group-cleanup`, `0023-usage-limit-retry-prompt-lifetime`,
`0024-content-filter-turn-recovery`, `0025-mcp-elicitation-persist`,
`0026-cua-turn-end-release`, `0027-ask-question-timeout-metadata`,
`0028-ask-question-activity-ack`, `0029-chat-finish-reason-unknown-variant`.
_Avoid_: Mach-O hex edit, plugin.json rewrite as the engine fix

**Patch registry**:
`patches/registry.tsv`, the machine-readable source-patch list: one
`id<TAB>name<TAB>file` row per patch in apply order, plus `registry-version` and
`base-sha` metadata. The `grok status` persist block is rendered from it
(installed copy at `~/.grokgod/src/patches/registry.tsv`), and
`tests/patches/test_registry.sh` fails closed on duplicate/out-of-order ids,
missing or empty files, drift from `patches/*.patch` order, or a base SHA that
disagrees with `install.sh`/`patches/README.md`. Prose stays in
`patches/README.md` and `docs/patch-inventory.md`.
_Avoid_: a second hand-maintained patch list, generating per-patch runtime toggles, treating the registry as the installer's apply source (the glob order is)

**Eval home**:
Wrapper isolation for DeepSeek Harness **Minimal** (`grokgod eval` →
`--agent minimal`). This is not a 1:1 DeepSeek Harness clone: only Standard
and Minimal exist here. Daily grok stays **Standard**. Private `GROK_HOME` seeded
from `examples/eval-home` plus `src/grokgod-eval.sh`. The daily Orca profile is a
separate file, `examples/daily-minimal/minimal.md`, copied to `~/.grok/agents/minimal.md`
(Windows `install.ps1` also copies this daily file into `%USERPROFILE%\.grok\agents\minimal.md`),
and that file may write. Not a numbered source
patch: `GROK_CONFIG` cannot disable plugins/memory, and an empty curated
toolset is rejected by grok-build. Persist stamp `eval-home: wrapper|missing`.
_Avoid_: loading daily `~/.grok` plugins into an eval session, asking the
model to `read_file` a JPEG (placeholder, not native vision), renaming the
default grok-build agent to Minimal

**Post-update convergence (Windows)**:
One-visible-command invocation of the updated `install.ps1` in a lightweight `-Finalize`
mode following binary transaction commit and lock release. Triggered only when the installed
updater script bytes change. Finalize operates under the resolved release context to converge
auxiliary release assets (such as `daily-minimal.md` and `SHA256SUMS`) without re-downloading or
re-checking binary assets, altering launchers, or acquiring transaction locks. Finalize errors
fail closed as nonzero exits with actionable diagnostics while leaving the committed binary
transaction intact. *Migration truth*: the first release containing this mechanism cannot
retroactively patch an executing v1.0.38 installer; this first-hop boundary is documented, and
all mechanism-equipped versions guarantee convergence for subsequent updater upgrades.
_Avoid_: double-downloading binaries, recursive finalize chaining, silently swallowing finalize failures

**Auth-decoupled hosted splice**:
Decoupling of the server-side `HostedTool::WebSearch` splice from the client-side `WebSearchConfig`
credential gate in grokgod `0007`. Prevents logout state from stripping server-side hosted web search
from BYOK Responses API backends (which execute search server-side without xAI OAuth credentials).
Preserves the explicit `disable_web_search` kill-switch and 0005 per-model `deny = ["web_search"]`.
_Avoid_: fabricating fake credentials for the client tool, routing search through unrelated model configs, dropping global kill-switch

**Tolerant search-call parse**:
Tolerant SSE stream deserialization in grokgod `0006` for Responses API backends.
Catches deserialize errors from upstream gateways that omit the `action` field on
in-progress `web_search_call` / `x_search_call` items, injects a minimal default `Search`
action, and drops unparseable unknown item variants with a warning instead of killing
the turn. Enables `supports_backend_search = true` on hosted GPT codex entries.
_Avoid_: gateway-side hard-dependencies, dropping all unknown SSE events silently, forking async-openai

**DeepSeek chat usage null**:
Chat Completions usage integers in grokgod `0009`. Owned serde types
(`Usage`, `PromptTokensDetails`, `CompletionTokensDetails`) treat JSON `null`
as 0 via existing `deserialize_null_default`, so DeepSeek/Poe/CPA trailers
with `reasoning_tokens: null` (and sibling usage ints) do not abort the turn
with `invalid type: null, expected u32`.
_Avoid_: folding into 0006 (Responses search-call), treating CPA stream
intercept as the only fix, per-field `ChatChunkChoice.index` serde attrs
(that class of compact omit/null is 0010)

**Ask-Question timeout action and idle-reset**:
`[toolset.ask_user_question] timeout_action` in grokgod `0011`. `"decline"`
(default, official: timeout = Shift+X no-select) or `"recommended"` (single-select:
first option whose label contains `(Recommended)`, else the first option;
multi-select: every `(Recommended)` label joined with `, `; if none marked,
first option only). Env `GROK_ASK_USER_QUESTION_TIMEOUT_ACTION`. Honest tool
result prefix `Ask-Question timed out; auto-selected recommended`.
Idle-reset via `timeout_reset_on_activity` (default `true`, env `GROK_ASK_USER_QUESTION_TIMEOUT_IDLE_RESET`):
any click, key, or focus-regain restarts timeout_secs; timer only expires after
last activity + timeout_secs. Pager emits `x.ai/ask_user_question_activity` ExtNotification
to coordinator. No `/settings` row. Waiting-card empty `[ ]` boxes are not the tool result.
_Avoid_: disable-once, faking `User has answered`, overlay allowlist, settings UI this round

**Compact chat lenient parse**:
Chat Completions SSE deserialize in grokgod `0010`, sibling of 0006 in
`xai-grok-sampler` `client.rs`. Strict `ChatCompletionChunk` parse first;
on missing-field or JSON-null errors, apply an allowlisted compact-JSON
policy (choice/tool-call `index` → 0, missing/`null` `delta` → `{}`,
usage ints → 0) and retry once. Stops wrapper-shaped DeepSeek/CPA/Poe
chunks from forcing a new persist patch per omitted key. Identity
fields (`id`, `object`, `created`, `model`) and tool-call `id` stay
fail-closed. Stacks after 0001–0009; does not rewrite 0006 or 0009.
_Avoid_: folding into `deserialize_response_event`, `DefaultOnError`,
inventing identity fields, generating this patch against clean-pin
`client.rs` (hunks fight 0006)

**Chat finish_reason unknown variant**:
Chat Completions `finish_reason` handling in grokgod `0029`, sibling of
0010 in the same `deserialize_chat_completion_chunk` helper (and the
non-stream `ChatCompletionResponse` parse). `error` is an upstream
mid-generation failure and becomes retryable `SamplingError::StreamError`;
`repeat` rewrites to `stop`; any other unknown value stays
`Serialization` (fail-closed). Either 0010 or 0029 class runs one combined
sanitize pass so a missing `index` plus `error` cannot slip past serde's
first error. The 0010 patch file stays byte-identical.
_Avoid_: `#[serde(other)]` on `FinishReason`, remapping `error` to `stop`,
retrying arbitrary unknown values, inventing identity fields

**Same-session compaction warning**:
`0013-same-session-compaction-warning` keeps a separate persisted count of successful compactions in the current session. It warns at the configured limit (default 3; `0` disables) using existing prompt-adjacent notice chrome, then recommends saving SkillWiki progress and handing off to a new session at the next round. An always-on builtin status-line item `compacts` paints `C0`, `C1`, … from the persisted count (resume-safe, not only after the next `/compact`); amber at the same limit. grokgod install merges `compacts` into `~/.grok/config.toml` `[ui.status_line]` when that section is missing or already `type = "builtin"` with an `items` list that lacks it. `/context` Turn is a chat/request prompt index, not this counter; the existing header remains the single default context indicator. This is separate from `0010`, which only handles compact Chat Completions JSON parsing.
_Avoid_: reusing legacy attempt/double-count telemetry, duplicating the header with a default context footer, or auto-closing/creating sessions

**Welcome logo chat accent**:
`0017-welcome-logo-chat-accent` rests the welcome braille logo on `theme.accent_assistant` (GrokNight MAGENTA `#bb9af7`) and raises the official diagonal shimmer peak to full `theme.text_primary` white (`SHINE = 1.0`). Art files and shimmer timing stay stock.
_Avoid_: rewriting `logo05.txt`/`logo07.txt`, GBOOM red, or a gray rest with a dim 0.33 sheen (unreadable on magenta)

**Generated enum schema sanitization**:
`0018-gemini-option-enum-null-schema` recursively cleans generated tool-input
JSON Schema `enum` arrays before they are advertised. It preserves every
non-empty string member, removes `null`, empty strings, and non-string members,
and removes the `enum` keyword when nothing valid remains. Optional enum fields
keep their nullable `type` and stay optional. This is a schema compatibility fix
for Gemini-style validators, not a tool-call payload rewrite.
_Avoid_: removing `"null"` from a field's type, making optional fields required,
changing deserialization, or special-casing only `todo_write`

**Plan-mode globset dependency**:
`0019-plan-mode-globset-dependency` declares the workspace `globset` dependency
for `xai-grok-shell`, matching the `globset` usage added by plan-mode patch
`0002`. It is manifest-only and changes no runtime behavior; the declaration
keeps the complete 0001–0019 stack resolvable in deterministic CI builds.
_Avoid_: changing the workspace dependency version, adding unrelated crates, or
editing plan-mode source in this dependency-only patch

**Switch-model test ModelChoice migration**:
`0020-switch-model-complete-test-model-choice` updates stale patch-0016 pager
tests to construct `TaskResult::SwitchModelComplete` with the current
`choice: ModelChoice` field. It is tests-only compatibility maintenance; runtime
behavior and production sources are unchanged.
_Avoid_: changing `SwitchModelComplete` runtime handling, retaining removed
`model_id`/`effort` fields, or widening this patch beyond pager tests

**Idle-resume context-window downgrade ignore**:
`0021-idle-resume-ignore-context-window-downgrade` prevents idle-resume
`/models-v2` refreshes from overwriting a larger active sampling context
window (such as 500k) with a smaller value (such as cli-chat-proxy 256k).
It mirrors the response-header downgrade protection in `session_setup.rs`,
keeping upward upgrades intact while logging a warning and ignoring downgrades.
_Avoid_: blocking context_window upgrades, modifying default context window constants,
or changing response-header metadata handling

**Per-model tool gating**:
`[model."<id>".tools]` with `deny` and `allow` lists in grokgod `0005`. Strips
named tools before requests reach endpoints on both client function tools and
the hosted splice (`x_search`, hosted `web_search`). Deny wins over allow.
Lets BYOK gateways drop `web_search`/`web_fetch` per model entry without global
off-switches or `web_search = "no-such-model"` fake catalogs.
_Avoid_: global fake-catalog-miss trick, per-agent disallowedTools for gateway gating

**Built-in deep-research workflow**:
Compiled-in grok-build workflow and `/deep-research` slash command. grokgod
`0004` adds `[workflows.builtins] deep-research` (default on). `false` hides
the builtin so plugin skill `deep-research:deep-research` can own the bare
slash name. `/plugin` → Workflows Space persists the key and live-updates
slash. Not a `/settings` row. Not `[workflows] enabled = false`.
_Avoid_: renaming the plugin; disabling all workflows to unstick the name

**Session plan file**:
Grok plan-mode exclusive live file at `~/.grok/sessions/<cwd>/<id>/plan.md`.
The TUI preview and `exit_plan_mode` read this path.
_Avoid_: vault plan, work-item plan.md, grok plan (bare)

**Extra writable glob**:
`[plan_mode] extra_writable_globs` matched against an absolute edit path while
plan mode is Active. Default catalog is generic PRD markdown locations, not a
SkillWiki API. `[]` restores stock Grok. Skills choose the path; the gate only
stops rejecting matches.
_Avoid_: hardcoded /using-skillwiki, vault path in grok-build

**Implement-phase subagents**:
`[plan_mode] implement_via_subagents`. Default **true** in 0002: after `a`,
`exit_plan_mode` PlanReady/EmptyPlan and the toggle-exit reminder prefer
second-tier implementer subagents and parent verification. Set `false` to
restore stock “start coding” / “you can proceed”.
_Avoid_: runtime ban on parent writes, same-tier spawn as parent

**Overlay pin**:
`grokgod run` exporting `GROK_CONFIG_PATH` to an automation-root overlay TOML
so a headless `grok -p` uses a different `[models]` default than interactive grok.
Never `-m` on that overlay path.
_Avoid_: global Orca agentDefaultEnv, overlays.toml as production

**Local real-session test**:
Headed Orca grok TUI / interactive grok against the live patched binary.
Always `grok -m flash-max` (or `/model flash-max`). Not grok-4.6.
_Avoid_: mixing this with overlay pin; Saturday automation `-m`

**Resume tag**:
The grokgod `--orca-resume-tag` workaround (create-first waiter + `grok --resume`).
Hit the request on DEV-TEST run 2. Operator 2026-08-19: **remove now**, not a
persist feature. Durable conversation resume is an Orca product gap.
_Avoid_: calling this a source patch

**View run**:
Orca automations button that focuses a still-live run PTY. Stored IDs with a
dead PTY toast "Run terminal is unavailable." Does not spawn any CLI resume.
_Avoid_: resume session, reopen grok

**Resume workspace**:
Orca automations button when terminal IDs are null. Focuses the workspace card
only ("Workspace is available.").
_Avoid_: resume session

**Persist inventory**:
The keep-list in `docs/patch-inventory.md` plus `grok status` lines. Not a
ClawGod `patch.mjs` regex engine. Source patches still apply via `git apply
--check` in `install.sh`.
_Avoid_: patcher, universal patcher, regex catalog

**Stamp-only status**:
`grok status` treats source patch 0001 as applied when `.source-version`
carries PATCHSET and the target binary exists. It does not disassemble the
Mach-O or run `git apply --check` against a grok-build checkout; drift is
git-ref compare only.
_Avoid_: binary prove, strings scan, apply --check in status

**Artifact manifest (POSIX)**:
`~/.grokgod/manifest.json`, written by `install.sh` at the release and source
stamp commit points. Records what was installed: `platform: "posix"`,
`mode`, `version`, `patchset`, `sourceSha`, `assetSha256` (download digest),
`artifactSha256` (digest of the installed file **after** ad-hoc codesign),
`signature`, `targetExe`, `grokgodHome`. Supplementary and best-effort;
`install.sh` never reads it back, so `.source-version` stays authoritative for
install/update decisions. It carries no owned-file or backup list — POSIX
uninstall is `rm -rf ~/.grokgod`, and the Windows `install.ps1 -Uninstall`
acts on `manifest.files`/`manifest.backups`.
_Avoid_: treating it as the install decision source, adding `files`/`backups`,
reading a non-`platform: posix` manifest

**Structured status**:
`grokgod status --json` emits one JSON document derived from the stamp, the
artifact manifest, the installed binary, and the launcher; exit code encodes
health (`0` healthy, `1` degraded, `2` corrupt). The human-readable `status`
report is unchanged and always exits `0`. A release stamp's SHA is the
pre-codesign download digest and a source stamp's SHA is a git commit, so the
expected artifact digest comes from the manifest only.
_Avoid_: comparing the stamp SHA to the installed file, changing human output,
running the target binary from status

**Overlay-pin status**:
`grok status` reports overlay-pin=wrapper when the installed `grokgod-run.sh`
exists. It does not look at any host automation-root overlay file.
_Avoid_: requiring Weekly grok-overlay.toml for status to pass

**Pin file**:
`~/.grokgod/pin/grok-overlay.toml` — optional host overlay template. Bare `grok` does not auto-read it.
_Avoid_: shipping Weekly config.toml, always-on ClawGod-style inject.
