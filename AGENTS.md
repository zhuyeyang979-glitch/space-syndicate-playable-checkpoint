# AGENTS.md

## Current checkout and authority clarification — 2026-09-05

This paragraph corrects stale operational scope; it does not rewrite frozen constitutions or historical evidence. For this V0.7.6 candidate, scenes/main.tscn composes V075RuntimeComposition and V075SampleGameScreen; the runtime ruleset identifies v0.7.5. The older V0.6-current/V0.7.2-or-V0.7.3-highest statements below describe their historical scopes, not permission to switch this candidate backwards. The latest explicit V076 user amendments remain highest authority.

All future code, tests, tooling, CI and behavioral configuration changes require actual MCP writes and complete byte-matched MCP readback. The older tooling-without-MCP exception below no longer applies to these writes. Keep raw successful/failed operations; a read alone is not historical write provenance.

The user explicitly approved non-release layered development on 2026-09-05. The original full-code provenance, asset, Batch013 and Required acceptance chain remains pending; historical missing proof must not become inherited PASS. Only the existing Deck lifecycle slice may be selected through the authorized development lane after its current affected baseline. No release, Ready, merge, tag, cutover, Human Green or production-green authority is granted by that lane.

Resolve current work from tools/product_continuity/version_continuity_gate.py --resume, the existing Registry and current worktree hashes. The July coordination file and C:/Users/zhuye worktree/port examples below are historical, not live connection targets. For this task use D:/ss-v076-generation9-platform-qualification-7a2e10c7-001 and verify the real MCP project identity before writes. Preserve all task-owned uncommitted changes and frozen Gen9/10 records; no reset/stash/clean or formal reruns.



## Persistent local storage policy — 2026-09-08

The user requires new Space Syndicate development outputs on E:, not C:. Use `pwsh -File tools/invoke_local_development.ps1` for current-machine Check/Test/Python/Editor actions. Its storage guard must pass before launch; E:/SpaceSyndicateData contains evidence/<project-key>, temp/<project-key> and profiles/<project-key>. Missing/unwritable E:, less than 2 GiB free on E:, less than 512 MiB on C:, non-absolute/outside paths or reparse points fail closed; never silently fall back to C:. TEMP/TMP and Godot APPDATA/LOCALAPPDATA overrides are per process only, not global Windows or active Codex database relocation.

The role editor launcher consumes the same guard automatically. Historical low-level test runner commands and frozen evidence retain their existing identities, but new local runs must use the guarded entry (including explicit E: log destinations). This is a development storage guard, not a claim that every external application or arbitrary direct command is controlled. CI and other hosts require separately configured appropriate storage and must not silently adopt a Windows E: assumption.

Do not move the current D: dirty worktree or rewrite absolute frozen evidence references merely to reorganize disks. Prefer E: for new large artifacts. A Git remote containing HEAD is not proof of uncommitted/untracked files, raw evidence, saves, attachments or sessions. Delete local redundant/expired data only after exact target, no-active-use, recoverability and cloud-content verification (or proven disposable synthetic test data). Preserve unique evidence, the only recovery backup, dirty work and historical UID files. Keep an append-only inventory and actual cleanup result; do not bypass tool-policy refusals.

## Project Identity

This repository is the Godot 4 prototype for **太空辛迪加 / Space Syndicate**.

The project is a real-time, PVE roguelike, hidden-information digital board game about alien syndicates, anonymous card play, monster pressure, city GDP, commodity routes, contracts, wagers, and inference.

The current product goal is not a generic TCG engine. The goal is to make this prototype **human-playable against AI**, with UI and flow moving toward a polished commercial board-game adaptation. Terraforming Mars, Gaia Project, Through the Ages-style card rails, modern deckbuilders, and gambling-table presentation are the main UX references.

When continuing work, optimize for:

1. A human tester can start and finish a run against 2-7 AI opponents.
2. The main game screen is readable at a glance.
3. UI feels like a board-game table, not a debug panel.
4. Rules, economy, cards, monsters, and AI behavior remain data-driven and testable.
5. AI gets smarter without exposing hidden reasoning to the player.

Default development habit:

- Before or while implementing a feature, define the player-facing hard standard that proves the feature is good enough.
- Build a reusable skeleton or data contract when the feature is likely to recur; avoid one-off UI or rule patches that cannot scale.
- Add an acceptance gate, smoke test, visual contract, or documented manual check so the standard does not depend on memory.
- If a feature is still temporary, say exactly which hard standard it does not meet yet and what the next gate should protect.
- A change without a hard standard, reusable skeleton, and acceptance gate is not considered finished, even if the visible feature appears to work.

## Rule Authority And Version Precedence

Rule authority is versioned. When target rules conflict, use this order:

1. The user's latest explicit rule decision.
2. `docs/rules/v073_game_constitution.json`.
3. `docs/rules/v073_game_constitution.md`.
4. `docs/rules/v072_game_constitution.json`.
5. `docs/rules/v072_game_constitution.md`.
6. `docs/rules/v071_game_constitution.json`.
7. `docs/rules/v071_game_constitution.md`.
8. `docs/rules/v07_game_constitution.json`.
9. `docs/rules/v07_game_constitution.md`.
10. `docs/tabletop_rulebook_v06.md`, for current-production V0.6 only.
11. Older rule and design documents.
12. Older test oracles.
13. Older code behavior.

```text
HIGHEST_TARGET_RULE_AUTHORITY=V0.7.3_COMPLETE_CONSTITUTION
CURRENT_PLAYER_RUNTIME_RULE_AUTHORITY=V0.6_RULEBOOK
TARGET_RULES_DO_NOT_PRETEND_TO_BE_RUNTIME=true
CURRENT_RUNTIME_DOES_NOT_OVERRIDE_TARGET_CONSTITUTION=true
HISTORICAL_V072_FREEZE_RECORD=HIGHEST_TARGET_RULE_AUTHORITY=V0.7.2_COMPLETE_CONSTITUTION
HISTORICAL_V071_FREEZE_RECORD=HIGHEST_TARGET_RULE_AUTHORITY=V0.7.1_COMPLETE_CONSTITUTION
```

V0.7.3 guides all new rule, architecture, AI, player UI, privacy, Save/replay,
and RNG design. V0.6 still describes what the current player runtime actually
does. An old test cannot veto the V0.7.3 target, and this target cannot change
production without an explicit atomic cutover task. Full details are in
`docs/rules/v073_rule_precedence.md`.

## Highest Development Constitution - V0.7.3

The complete highest target authority is:

- `docs/rules/v073_game_constitution.json` - closed machine-readable authority.
- `docs/rules/v073_game_constitution.md` - human-readable companion.
- `docs/rules/v073_balance_defaults.json` - approved first-human-sample defaults.
- `docs/rules/v073_amendment_from_v072.json` - approved V0.7.2 to V0.7.3 amendment.

V0.7.3 inherits the complete, hash-locked V0.7.2 constitution and freezes one
resolution-order authority: the hidden lead order captured at batch lock. The
global anonymous queue interleaves one card per player by local action layer;
cash cannot purchase or change order. Facility cards prebind BUILD, UPGRADE, or
REPAIR against a unique region/type/industry slot. A later BUILD that loses the
slot-contention race fully refunds assets, discards the card, and does not
refund the action slot or change mode. `V073_STARTER_FREE_FIXED_ORDER_CONTENTION`
is the approved first-sample profile; human fun remains unproven.

This is a frozen target, not a runtime claim:

```text
CURRENT_PRODUCTION_RUNTIME_RULESET=V0.6
TARGET_DEVELOPMENT_CONSTITUTION=V0.7.3
FULL_V0_7_3_RUNTIME_CUTOVER=false
HUMAN_FUN_PROVEN=false
HUMAN_TEST_REQUIRED=true
```

The byte-identical V0.7, V0.7.1, and V0.7.2 constitutions and balance defaults
remain immutable historical baseline files. V0.7.3 supersedes only the five
rules named in its amendment; all other V0.7.2 rules remain inherited authority.

<!-- CURRENT_PRODUCTION_V06_ONLY_BEGIN -->
## Current Production Runtime - V0.6

### Current High-Level Game Loop

The following loop describes the currently executing V0.6 prototype. Preserve
it while working on V0.6 production unless an explicit cutover task changes it;
do not promote it over the V0.7.2 target constitution.

1. Start a 3-8 seat PVE run.
2. Players publicly choose non-duplicate alien role cards.
3. Starter monster choice is independent from role identity.
4. Players select and hold a starter monster card; summoning is voluntary and may happen at any later point.
5. Players urbanize land districts into anonymous cities without a summon prerequisite.
6. Players browse region-specific ordinary-card racks. Every ordinary slot is dealt from one deterministic legal supply bag with no guaranteed factory, market, city-development, monster, or category order. A listing remains viewable even when it is not currently purchasable; purchase eligibility still comes from its authoritative source-region conditions, and live monsters in or adjacent to that source raise its price for every buyer.
7. Cards enter an anonymous public reveal/auction/track system.
8. Cities produce realtime GDP from production, demand, transport, routes, damage, contracts, and market pressure.
9. Monsters and military units create visible map pressure and economic consequences.
10. Players infer hidden owners and anonymous card sources.
11. A player who controls the dynamic Top-K share of surviving regions and reaches the required Top-K commodity GDP for 10 seconds enters a 120-second final audit. At audit end, qualifying players compare Top-K commodity GDP, then controlled-region count, then exact cash.

### Current Runtime Rules

- All seats share the same base starting cash as the general rule, but public alien role cards may explicitly modify their own starting cash through visible role passives. Do not erase role identity by forcing final starting cash to be identical.
- Monsters are not continuously player-controlled. They auto-act from probability tables.
- Monster cards can summon/upgrade/refresh monsters and grant reusable bound skills.
- Starter-monster possession does not force an opening summon. Delaying or skipping summon must not block facilities, economy, or card-market access.
- Every region's current ordinary-card rack is public and may be inspected without refreshing it. Opening, closing, hovering, scrolling, camera movement, and zoom never redraw the rack. Purchasing fills only the vacated slot from the authoritative deterministic supply bag.
- Regional supply has no factory-first, market-after-factory, city-development guarantee, monster guarantee, or hidden category phase. AI may read the current public rack but never future bag order.
- Purchase eligibility is derived from the listing's authoritative source region and the shared 120-second `world_effective` solar rotation; camera position and zoom never affect it.
- Market quotes lock eligibility and price for exactly 5 `world_effective` seconds. Live monster ownership is irrelevant: same-region monsters add `1.0x` each, directly adjacent monsters add `0.5x` each, the total multiplier is capped at `5.0x`, and the final cash price rounds up.
- Military units are weaker controlled forces that use reusable command cards.
- Card play is anonymous unless later inference reveals ownership.
- Player cash, hand size, discard choices, AI pressure buckets, and AI route plans are private during ordinary play. A player who enters the authoritative final-audit roster explicitly reveals the economic facts required by the current audit rule; seats outside that roster remain private. UI must consume the owner's visibility-tagged public projection and may never infer visibility from `game_over`, winner status, or the mere presence of a cash field.
- Public UI may show clues, aftermath, costs, bids, revealed owners, city damage, GDP trends, and product pressure.
- The economy is realtime/seconds-based; do not reintroduce turn-cycle language for GDP or temporary financial windows.

## Player-Facing UI Principles

The user strongly prefers humanized, elegant UI. Treat this as a product requirement, not cosmetic polish.

### Main Table

The main game screen should prioritize:

1. Central planet/map.
2. Current player's resource/goal/cashflow chips.
3. Current player's hand.
4. Anonymous card track.
5. One stable current-action area.
6. Short prompts for what to do next.

Avoid putting long rules, debug explanations, AI internals, or development history on the main screen.

### Menus and Codex Pages

- Each page should only show controls relevant to that page.
- Subpages should have local back/previous/next controls, not irrelevant global buttons.
- Codex pages should use thumbnail grids with hover previews and double-click detail.
- Detail pages may show richer information, but still in TCG/card-board sections.
- Rules pages should describe the current rules only. Do not mention obsolete rules or development history.
- Player-facing text should be short, concrete, and decision-oriented.

### Card UI

Card faces should emphasize:

- Name/family.
- Roman rank I-IV.
- Price / cost / requirement chips.
- Target type.
- One-line effect.
- Route/category icon.
- Hover/detail for full rules.

Do not put developer fields, generic design principles, or internal AI scoring text on card faces.

### Map UI

- The planet should feel central and alive.
- Zooming should be smooth, not an abrupt projection switch.
- Local view may be a flat XY projection of the spherical world.
- Zoomed-out view should read as a planet in space.
- The runtime `MapView` is a core table asset. Do not replace it with placeholders, static screenshots, `ColorRect` boards, fake flat maps, or non-zoomable panels. The real `main.tscn` table must default to a scalable globe planet, with local flat projection available through zoom.
- Map layers should become icon/chip toggles: products, routes, intel, weather, monsters, cities.
- Movement, knockback, attacks, city damage, route damage, weather, and card effects should have visible map feedback.

## Design and Balance Principles

### Cards

Cards should be field-driven where possible. New cards should expose AI-readable effect fields rather than relying only on card names.

Useful field categories include:

- `cash`, `revenue_amount`
- `production_delta`, `transport_delta`, `consumption_delta`
- `route_damage`, `repair_routes`, `route_flow_multiplier`, `route_flow_turns`
- `price_delta`, `market_demand_pressure`, `market_supply_pressure`, `growth_multiplier`
- `gdp_bet_direction`, `gdp_bet_multiplier`, `gdp_bet_turns`, `gdp_bet_destroy_bonus`
- `damage`, `route_damage`, `region_damage`, `knockback`
- `intel_city_reveal`, `card_history_public_review`, `card_history_subscription`
- `weather_control`
- `military_force`, `military_command`
- `generic_effect_bonus`

Rank gradient guideline:

- I: base effect / route entry.
- II: efficiency or longer duration.
- III: route core.
- IV: strong terminal pressure that remains readable and counterable.

Ranks I-IV normally keep the rank-I purchase price.

### Economy

- GDP, cashflow, commodity price movement, futures, contracts, and temporary effects should be based on realtime seconds.
- Global public refreshes, such as broad supply/demand refresh, may happen every 30-60 seconds.
- Market prices should move from supply/demand/pressure, not direct arbitrary player price-setting.
- Monster damage and route damage should ultimately be visible through GDP, income, or city/route status changes.
- Every surviving non-ruin region has low, non-accumulating ambient consumption for every active commodity. Only same-region fresh production or a directly adjacent producer feeding a land consumer may satisfy it.
- Installed market demand accumulates unmet demand by market facility and commodity. Current steady demand is served before capped backlog recovery.
- Fresh output is allocated in the authoritative order: explicit market demand, ambient consumption, compatible warehouse storage, then irreversible waste. Ambient consumption never drains strategic warehouse inventory.
- Commodity routes run automatically in the economy but are hidden on the map by default. The player may opt into one commodity's actual or recently committed flows; candidate routes must not be presented as real traffic.

### AI

AI should behave like a planned test opponent:

- Establish an economic route without requiring an opening summon; deploy the held starter monster later when useful.
- Inspect public regional racks, buy useful ordinary cards when their authoritative source-region conditions and locked quote are legal, and never inspect future supply-bag order.
- Build around a product/economy route.
- Use cards anonymously.
- Defend owned income.
- Pressure competitors and leaders.
- Participate in auctions, contracts, wagers, and inference.

Do not expose AI development routes, pressure buckets, hidden scores, exact cash, hands, discard choices, or private route plans in player-facing UI.

### Hidden Information

When implementing UI or reports, always distinguish:

- Public facts.
- Current player's private facts.
- Rival private facts.
- Developer/test-only facts.

If unsure, hide the information from players and expose it only in tests/logs/docs.

<!-- CURRENT_PRODUCTION_V06_ONLY_END -->

## Reference Material

Root reference index:

- `REFERENCE_LINKS.md`

Local reference clones may exist under:

- `C:/Users/Administrator/Documents/New project/reference/terraforming-mars`
- `C:/Users/Administrator/Documents/New project/reference/gaia-project`
- `C:/Users/Administrator/Documents/New project/reference/UiCard`
- `C:/Users/Administrator/Documents/New project/reference/Night-Patrol`
- `C:/Users/Administrator/Documents/New project/reference/hypnagonia`

Use them as references for interaction patterns and information hierarchy. Do not copy licensed code or assets unless compatibility is confirmed.

Highest-priority references:

1. Terraforming Mars — central board, resource/player panels, card organization, menus.
2. Gaia Project — map/action/resource iconography and board-game information hierarchy.
3. UiCard — card hover, drag, hand layout, card-object feel.
4. Night Patrol — temporary UI/art/audio atmosphere.
5. Godot performance references — async loading, shader warmup, object pooling, profiler workflow.

## Repository Orientation

Key files and folders:

- `project.godot` — Godot project.
- `scenes/main.tscn` — main scene.
- `scripts/main.gd` — transitional legacy facade scheduled for complete deletion. Do not add new ownership, formulas, UI construction, compatibility fallbacks, or durable feature logic here.
- `tests/smoke_test.gd` — full behavioral smoke test.
- `tests/ui_text_smoke_test.gd` — source-level UI text/contract guard.
- `tests/visual_snapshot.gd` — source-level visual/layout contract guard.
- `tests/ui_snapshot_capture.gd` — headed screenshot capture for visual QA.
- `docs/tabletop_rulebook_v06.md` — authoritative current-production V0.6 player rules; `docs/rules_summary.md` is its current quick-reference companion.
- `docs/rules/v072_game_constitution.json` — highest machine-readable target development authority.
- `docs/rules/v072_game_constitution.md` — highest V0.7.2 target development constitution for human readers.
- `docs/rules/v071_game_constitution.json` and `docs/rules/v07_game_constitution.json` — immutable historical target constitutions inherited below V0.7.2.
- `docs/development_log.md` — running development log.
- `docs/reference_ui_notes.md` — deeper reference notes.
- `REFERENCE_LINKS.md` — root list of reference URLs.

The codebase is still prototype-heavy. The active architecture program is to migrate every remaining `main.gd` responsibility into an editable Godot scene plus a narrow Controller/WorldBridge or presentation service, prove the production cutover, remove conflicting legacy behavior, and finally delete `scripts/main.gd`. Do not move the monolith into another giant script.

## Mandatory Godot MCP Workflow

Every production change must use the local Godot MCP server. Editing `.gd` files and running console tests alone is not acceptance evidence.

For each task:

1. Inspect the real project and the relevant `.tscn` through Godot MCP.
2. Implement the behavior in an editable Godot scene and its scoped script/resource modules. A script-only subsystem without a production or Bench scene is incomplete.
3. Run the real scene or a production-wiring Bench with Godot MCP.
4. Read MCP debug output, resolve reported errors, and stop the running project.
5. Record the scene path, MCP runtime result, debug error count, and stop result in the handoff.

Headless focused tests remain required, but supplement rather than replace MCP scene/runtime evidence. Every active agent works from an isolated Git worktree with its own local Godot editor, `override.cfg` user directory, Funplay MCP endpoint, and auth token. Agents may develop concurrently but must never point two roles at the same editor endpoint. The user-designated active coordinator owns full regression, headed acceptance, screenshots, integration verdicts, and pushes to protected integration/main branches. When the Supervisor task is unavailable, the user may explicitly assign that coordinator role to another agent; the current local assignment is recorded in `reports/coordination/active_local_coordination.md`.

Agents develop and commit locally inside their own worktrees. Do not fetch or push after every atomic change. The active coordinator integrates reviewed local commits, validates a coherent milestone, and only then performs the explicitly approved cloud synchronization.

When current player rules contradict legacy code in `main.gd`, delete the legacy path after the replacement scene is connected and tested. Do not retain a fallback to obsolete rules merely for old tests; migrate or retire the stale oracle instead.

## Godot Commands

Use the latest stable Godot available on the machine. The current minimum accepted version is Godot 4.7. Prefer the `godot` command from PATH, and verify it reports `4.7.*` or newer:

```powershell
godot --version
```

From repository root:

```powershell
# Fast source/UI text guard
godot --headless --path . --script res://tests/ui_text_smoke_test.gd

# Visual/layout source contract
godot --headless --path . --script res://tests/visual_snapshot.gd

# Fast script/load check
godot --headless --path . --script res://tests/smoke_test.gd --check-only

# Full smoke test
godot --headless --path . --script res://tests/smoke_test.gd
```

Headed UI snapshots should usually run on the second monitor when available:

```powershell
godot --path . --windowed --position -1247,-2140 --resolution 1200x680 --script res://tests/ui_snapshot_capture.gd
```

If monitor layout changes, detect screens with:

```powershell
Add-Type -AssemblyName System.Windows.Forms
[System.Windows.Forms.Screen]::AllScreens | ForEach-Object { $_.DeviceName, $_.Primary, $_.Bounds }
```

Do not interrupt the user's primary screen for headed tests when the second monitor is available.

## Testing Expectations

For most implementation changes, run at least:

1. `tests/ui_text_smoke_test.gd`
2. `tests/visual_snapshot.gd`
3. `tests/smoke_test.gd --check-only`

For gameplay, AI, economy, save/load, map, or card-resolution changes, also run full:

```powershell
tests/smoke_test.gd
```

For UI/layout changes, also capture headed screenshots and inspect:

- `01_main_menu.png`
- `02_card_codex_grid.png`
- `03_card_codex_detail.png`
- `04_play_table.png`

Snapshot output path:

```txt
C:/Users/Administrator/AppData/Roaming/Godot/app_userdata/太空辛迪加/space_syndicate_ui_snapshots/
```

## Performance Expectations

The game has had UI/map stutter. Preserve these rules:

- Avoid rebuilding large UI trees every frame.
- Keep realtime status refresh separate from heavy layout rebuilds.
- Cache signatures for stable card rails, compass strips, and other repeated UI structures.
- Avoid excessive `queue_redraw()` on map interactions.
- Use object pools for frequent temporary effects when implemented.
- Warm up shaders/VFX or async-load large assets before use.
- Profile before and after big animation, monster, map, or UI changes.

## Text and Localization Style

Most player-facing text is currently Chinese.

Guidelines:

- Use concise player-facing language.
- Prefer verbs and outcomes over explanations.
- Use icons/chips where they reduce reading load.
- Do not mention obsolete rules, removed systems, or development reasoning in player UI.
- Put long explanations in 游戏规则, 经济总览, 情报档案, or docs.
- Keep developer-only terms out of player-facing screens.

## Development Workflow

Before editing:

1. Check `git status --short`.
2. Inspect the relevant current code, scene tree, and screenshots; use Godot MCP for engine-aware scene context.
3. Preserve unrelated user changes.

While editing:

- Prefer small, testable changes.
- Every new runtime or presentation responsibility must have an editable `.tscn` production/Bench surface; do not deliver a pure-script-only feature.
- Use existing UI helpers/styles before creating new visual systems.
- Add or update tests when changing behavior or UI contracts.
- Keep docs in sync when rules, workflows, or major UI patterns change.

After editing:

1. Run relevant tests.
2. Run the corresponding real scene or production Bench with Godot MCP, inspect debug output, and stop it.
3. Capture headed UI screenshots for visual changes.
4. Update `docs/development_log.md`.
5. Commit or push only when explicitly assigned and the shared-worktree coordinator confirms ownership.

## V0.7.6 Reuse and Point-Inertia Merge Ratchet

PR #93 and every V0.7.6 descendant use one mandatory current-Head check:

```text
V076 Reuse and Point-Inertia Gate
```

Before an agent marks PR #93 Ready, merges it, creates a V0.7.6 release tag,
or performs a production cutover, the agent must:

1. Read the live PR Head and live status-check rollup from GitHub in the same
   preflight. A success attached only to an older Head is invalid.
2. Require the latest current-Head result named
   `V076 Reuse and Point-Inertia Gate` to be completed `SUCCESS`. Historical
   duplicate runs are allowed only when the latest identified run is green (or,
   when run IDs are unavailable, every current-Head row is green); any newer
   pending, skipped, neutral, cancelled, or failed row fails closed.
3. Pass that freshly captured check list through the Gate validator's
   `merge-ratchet --checks-json <temp-path> --expected-head-sha <live-head>`
   command.
4. Use an action-specific state precondition: `READY` requires an open Draft;
   `MERGE` requires an open non-Draft PR; `TAG` and `CUTOVER` require the PR to
   be merged. Perform none of the guarded actions if any precondition is not
   satisfied. A documentation claim is never a substitute for the live check.

The Gate history root is the immutable activation Head
`f6fe547e1e1db57a8bb3a12eab1d9225d4abdca5`. Every check walks every committed
transition from that root to the current Head; neither an edited PR body nor a
Head-owned ledger field may redefine or shorten the reviewed history.

The Gate implementation itself is a `TOOLING_ONLY` plus `DOCS_ONLY` exception
to the production Godot workflow. When its exact synchronize delta contains
only the allowlisted Gate files and the focused validator confirms zero product
or rule changes, run only the Gate self-test, reused static scanners, JSON/schema
validation, and PR-body comparison. Do not start Godot or MCP, execute gameplay,
or run a full product/release reproof for that delta. Any path outside the exact
Gate allowlist restores the normal production checks.

```text
AGENT_MERGE_REQUIRES_REUSE_GATE=true
READY_TRANSITION_WITHOUT_GATE_COUNT=0
MERGE_WITHOUT_GATE_COUNT=0
```

## Definition of Done

A change is done when:

1. It moves the prototype closer to a human-playable PVE board-game experience.
2. Player-facing UI remains concise and readable.
3. Hidden information stays hidden.
4. Relevant automated tests pass.
5. The real Godot scene or production Bench has passed through MCP with inspected debug output and a clean stop.
6. Visual changes have been inspected in headed screenshots when practical.
7. Development log or docs are updated for meaningful gameplay/UI/rule changes.
8. The worktree is clean after commit/push when a commit is expected.

## When Unsure

If a design choice is ambiguous:

1. Prefer the more human-readable UI.
2. Preserve hidden-information integrity.
3. Preserve data-driven card/economy/AI fields.
4. Prefer Terraforming Mars / Gaia Project style board-game clarity over debug density.
5. Make a small reversible change with tests instead of a broad rewrite.

## Historical Partial V0.7 Records

Pre-constitution V0.7 commodity-track documents and reference tests remain
historical migration evidence. They are not target authority when they conflict
with `docs/rules/v07_game_constitution.json`, and they must not be wired into
production. See `docs/rules/v07_rule_precedence.md` for the exact list and
conflict-scan boundary.

## Active Runtime v0.6 Rule Authority Gate

Before adding any gameplay Owner, Port, Sink, Request, Receipt, RuntimeController,
UI decision window, AI policy, save field, save section, or card effect kind, the
change must identify all of the following:

- `mechanic_id`
- active rule source and section
- player-facing meaning
- authoritative owner
- required privacy
- required persistence

For currently executing production behavior, the authority order is:

1. `docs/tabletop_rulebook_v06.md`
2. `docs/rules_v06_runtime_directive.md`
3. the active Ruleset, card runtime catalog, and data Resources
4. explicit v0.6 decisions in `README.md`
5. approved migration ledgers and design records
6. production code
7. tests and Benches
8. historical code, fixtures, and text

Code and tests are not product-rule authority. When no active rule clause can be
identified, report `RULE_AUTHORITY_NOT_ESTABLISHED` and do not begin production
implementation. A failing legacy test is never a reason to restore a retired
mechanic.

Mechanics marked `RETIRED` in
`docs/rules/v06_mechanic_status_registry.json` may appear only in deletion work,
compatibility reads, data migration, historical documentation, and explicit
negative tests. They may not gain a new production Owner, Port, Sink, Receipt,
window, AI policy, or save state.

## main.gd Extinction Policy

`scripts/main.gd` is frozen legacy code.

No production task may:

- add a new method, field, constant, preload, signal, or branch to `main.gd`;
- add a new consumer of Main;
- call Main through `call`, `get`, `set`, `has_method`, or string method names;
- bind a runtime world bridge to Main;
- create a compatibility facade that keeps both old and new paths alive;
- copy or rename `main.gd` into another monolithic controller.

When a task needs any symbol currently owned by `main.gd`:

1. Stop the feature implementation.
2. Identify the real domain owner.
3. Create or extend a scene-owned typed owner.
4. Migrate every production consumer.
5. Validate that only the new path executes.
6. Delete the old `main.gd` symbol in the same change.
7. Run negative dependency and duplicate-execution gates.
8. Only then resume the original feature.

Every change touching `main.gd` must monotonically reduce its:

- physical line count;
- method count;
- fields and constants;
- external callers.

Independent tasks may proceed only when they do not touch or depend on
`main.gd`.

The end state is:

- `scenes/main.tscn` as composition;
- no `scripts/main.gd`;
- no replacement monolith;
- an optional application bootstrap of at most 120 lines containing no
  gameplay or UI-domain logic.


## Current / Next Continuation Entry

Before resuming the existing commercial work, run from the real project root:

```text
python -B tools/product_continuity/version_continuity_gate.py --resume
```

This is a read-only selection and verification entry, not a task executor. The
default continuity Gate validates the same contract. Use only its validated
selected task; on HOLD, reconcile the listed evidence, source or workspace
conflicts before dispatch. An explicitly authorized repair of those conflicts may
proceed, but an old next-task sentence is never a fallback authorization.

The sole current-work projection is the existing Commercial Presentation M1 item
in the Product Continuity Registry. Historical work rows and earlier checkpoints
remain traceable, but are not dispatch entries. The generated Current Development
Status page is a snapshot; rerun the entry against the actual committed ancestry
and uncommitted delta. Do not choose by modification time or commit ID alone.

Keep verified completed steps completed. Record reviewed successor evidence and
refresh the scoped workspace bindings after changes; unknown additional deltas
need classification, not a full-world reproof. Preserve historical records and
task-owned dirty files. READY here does not mean Required Gate, asset/MCP closure,
Human Green, commercial acceptance, or permission to rerun a frozen formal attempt.
