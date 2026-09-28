"""Read-only continuation selection inside the existing M1 work item.

Historical prose is not dispatch authority. This module selects, never executes.
"""
from __future__ import annotations

import hashlib
import json
import re
import subprocess
from pathlib import Path

from product_surface_reachability_audit import _regular_source, _git_source_paths
import current_work_baseline_successor as successor

WORK_ID = "SPACE-SYNDICATE-WORK-COMMERCIAL-PRESENTATION-M1"
PREFLIGHT016_RUNNER_NULL_MARKER_METADATA = {"path":"reports/reuse/full_convergence/generation10/commercial_slice_development_preflight_016.json","sha256":"398da8ff18e0baf624a3e264a494a963431e9f97e2fa741c6d147610a431c8bd"}
OWNER_ID = "component.current.v075_sample_game_screen"
AUTH_ID = "USER_AUTHORIZATION_V076_REUSE_FULL_CONVERGENCE_AND_MCP_ONLY_20260827"
AUTH_PATH = "docs/architecture/reuse_corrections/v2/schema_full_convergence_20260827.json"
AUTH_HASH = "87acd3a0eaa9ac75e7d5f6ffbd502f8a385275749d3a9ba5eae57a2b3f6b90df"
REGISTRY = "docs/product/SPACE_SYNDICATE_PRODUCT_CONTINUITY_REGISTRY.json"
VIEW_NAMES = ("SPACE_SYNDICATE_PRODUCT_CONTINUITY_REGISTRY.md", "SPACE_SYNDICATE_VERSION_HISTORY.md",
              "SPACE_SYNDICATE_CURRENT_DEVELOPMENT_STATUS.md", "SPACE_SYNDICATE_FUTURE_ROADMAP.md",
              "SPACE_SYNDICATE_RETIRED_AND_CANCELLED_GOALS.md")
PROJECTION_PATHS = {REGISTRY, *("docs/product/" + name for name in VIEW_NAMES)}
REQUIRED_DEPENDENCIES = {
    "V076_CONTINUITY_SOURCE_BOUNDARY_REPAIR": [],
    "V076_CURRENT_NEXT_CONTINUATION_VALIDATION_REPAIR": [
        "V076_CONTINUITY_SOURCE_BOUNDARY_REPAIR"
    ],
    "V076_FULL_CODE_MCP_PROVENANCE_CLOSURE": [
        "V076_CURRENT_NEXT_CONTINUATION_VALIDATION_REPAIR"
    ],
    "V076_ASSET_REGISTRY_STRICT_VALIDATION": [
        "V076_FULL_CODE_MCP_PROVENANCE_CLOSURE"
    ],
    "V076_BATCH013_BOUNDED_PROOF_CLOSURE": [
        "V076_ASSET_REGISTRY_STRICT_VALIDATION"
    ],
    "V076_REQUIRED_GATE_SUCCESSOR_CLOSURE": [
        "V076_BATCH013_BOUNDED_PROOF_CLOSURE"
    ],
    "DECK_LIFECYCLE_PRESENTATION_SLICE_V1": [
        "V076_REQUIRED_GATE_SUCCESSOR_CLOSURE"
    ]
}

REQUEST_REF = {"path":"reports/reuse/full_convergence/generation10/continuity_task_projection_request_001.md","sha256":"cb8ed2133c01f0772bac04a87d2436c6dda40d4927774b9186869d2de20226af"}
TASK_ACTIONS = {
    "V076_CONTINUITY_SOURCE_BOUNDARY_REPAIR": "Preserve the completed source/cache boundary repair; never recreate it.",
    "V076_CURRENT_NEXT_CONTINUATION_VALIDATION_REPAIR": "Validate current/next selection through the existing Registry, generated views and Gate; preserve uncommitted work.",
    "V076_FULL_CODE_MCP_PROVENANCE_CLOSURE": "Extend the existing MCP provenance consumer to code, tests, tools, CI and behavioral config; verify real request/response and diff coverage with independent negatives.",
    "V076_ASSET_REGISTRY_STRICT_VALIDATION": "Strengthen the existing asset registry validator for schema types, missing rows, consumer paths and reference-only downgrades; retain license/export gaps until proved.",
    "V076_BATCH013_BOUNDED_PROOF_CLOSURE": "Finish the existing finite Batch013 caller/argument and receiver-context proof before activating four bindings and materializing the exact 11 records.",
    "V076_REQUIRED_GATE_SUCCESSOR_CLOSURE": "Append the known successor evidence and validate the existing Required Gate after Batch013 and provenance prerequisites; do not rerun frozen Gen9/10.",
    "DECK_LIFECYCLE_PRESENTATION_SLICE_V1": "Resume the existing DECK_LIFECYCLE_PRESENTATION_SLICE_V1 only after its Required Gate prerequisites; no new UI or Owner rewrite."
}
COMPLETION_CHECKS = {
    "V076_CONTINUITY_SOURCE_BOUNDARY_REPAIR": {
        "tools/product_continuity/version_continuity_selftest.py": 139
    },
    "V076_CURRENT_NEXT_CONTINUATION_VALIDATION_REPAIR": {
        "tools/product_continuity/version_continuity_selftest.py": 139,
        "tools/product_continuity/current_work_continuation_selftest.py": 50
    }
}
COMPLETION_SOURCES = {
    "V076_CONTINUITY_SOURCE_BOUNDARY_REPAIR": [
        "tools/product_continuity/product_surface_reachability_audit.py",
        "tools/product_continuity/version_continuity_selftest.py"
    ],
    "V076_CURRENT_NEXT_CONTINUATION_VALIDATION_REPAIR": [
        "tools/product_continuity/current_work_continuation.py",
        "tools/product_continuity/current_work_continuation_selftest.py",
        "tools/product_continuity/version_continuity_gate.py",
        "docs/product/generate_product_continuity_views.py",
        ".github/workflows/space-syndicate-version-continuity-gate.yml"
    ]
}
HISTORY_PATHS = ["reports/handoffs/commercial_presentation_checkpoint.json","reports/reuse/full_convergence/generation10/batch012_013_progress_checkpoint_001.md","reports/reuse/full_convergence/generation10/batch013_dispatch_review_checkpoint_001.md","reports/reuse/full_convergence/generation10/continuity_source_boundary_checkpoint_001.md"]
STATUSES = {"DONE", "PENDING", "BLOCKED", "SUPERSEDED", "CANCELLED"}


def digest(payload: bytes) -> str:
    return hashlib.sha256(payload).hexdigest()


def canonical(value) -> bytes:
    return json.dumps(value, ensure_ascii=False, sort_keys=True, separators=(",", ":")).encode("utf-8")


def git_bytes(root: Path, *args: str) -> bytes:
    result = subprocess.run(["git", "-C", str(root), *args], capture_output=True)
    if result.returncode:
        raise ValueError("CONTINUATION_GIT_FAILED:" + args[0])
    return result.stdout


def paths(payload: bytes) -> list[str]:
    if payload and not payload.endswith(b"\0"):
        raise ValueError("CONTINUATION_NON_NUL_INVENTORY")
    return sorted(set(p.decode("utf-8") for p in payload.split(b"\0") if p))


def read_ref(root: Path, ref: dict) -> bytes:
    if not isinstance(ref, dict) or set(ref) != {"path", "sha256"}:
        raise ValueError("CONTINUATION_BAD_EVIDENCE_REFERENCE")
    if not isinstance(ref["path"], str) or not re.fullmatch(r"[0-9a-f]{64}", str(ref["sha256"])):
        raise ValueError("CONTINUATION_BAD_EVIDENCE_IDENTITY")
    path = _regular_source(root, "res://" + ref["path"])
    payload = path.read_bytes()
    if digest(payload) != ref["sha256"]:
        raise ValueError("CONTINUATION_EVIDENCE_DRIFT:" + ref["path"])
    return payload


def workspace_state(root: Path, anchor: str) -> dict:
    # No global cache: every invocation observes index AND uncommitted additions.
    _git_source_paths(root)
    if not re.fullmatch(r"[0-9a-f]{40}", anchor):
        raise ValueError("CONTINUATION_BAD_ANCHOR")
    git_bytes(root, "merge-base", "--is-ancestor", anchor, "HEAD")
    changed = paths(git_bytes(root, "diff", "--name-only", "-z", anchor, "--"))
    untracked = paths(git_bytes(root, "ls-files", "--others", "--exclude-standard", "-z"))
    uid_files = {p: digest(_regular_source(root, "res://" + p).read_bytes())
                 for p in untracked if p.endswith(".uid")}
    for path in paths(git_bytes(root, "diff", "--cached", "--name-only", "-z", "--")):
        if git_bytes(root, "show", ":" + path) != _regular_source(root, "res://" + path).read_bytes():
            raise ValueError("CONTINUATION_INDEX_WORKTREE_CONFLICT:" + path)
    branch = git_bytes(root, "branch", "--show-current").decode().strip()
    clean_detached = not branch and not untracked and not paths(git_bytes(root, "diff", "--name-only", "-z", "HEAD", "--"))
    return {
        "branch": branch,
        "clean_detached_checkout": clean_detached,
        "anchor_tree": git_bytes(root, "rev-parse", anchor + "^{tree}").decode().strip(),
        "delta_paths": sorted((set(changed) | set(untracked)) - set(uid_files) - PROJECTION_PATHS),
        "uid_inventory_sha256": digest(canonical(uid_files)),
    }


def completion(root: Path, task: dict, source_successor=None) -> None:
    receipt = json.loads(read_ref(root, task["completion"]))
    if (receipt.get("task_id") != task["task_id"] or receipt.get("status") != "PASS"
            or receipt.get("evidence_kind") != "LOCAL_TOOLING_ONLY"):
        raise ValueError("CONTINUATION_COMPLETION_IDENTITY:" + task["task_id"])
    if task["task_id"] not in COMPLETION_CHECKS:
        raise ValueError("CONTINUATION_COMPLETION_CONTRACT_NOT_ESTABLISHED:" + task["task_id"])
    sources, checks = receipt.get("source_sha256"), receipt.get("checks")
    if not isinstance(sources, dict) or not sources or not isinstance(checks, list) or not checks:
        raise ValueError("CONTINUATION_COMPLETION_INSUFFICIENT:" + task["task_id"])
    if not set(COMPLETION_SOURCES[task["task_id"]]) <= set(sources):
        raise ValueError("CONTINUATION_COMPLETION_SOURCE_COVERAGE:" + task["task_id"])
    proven = {}
    for check in checks:
        if type(check.get("exit_code")) is not int or check["exit_code"] != 0 or check.get("stderr"):
            raise ValueError("CONTINUATION_COMPLETION_CHECK_FAILED:" + task["task_id"])
        output = check.get("stdout", "").lstrip()
        report, end = json.JSONDecoder().raw_decode(output)
        if (report.get("status") != "PASS" or type(report.get("failure_count")) is not int or report.get("failure_count") != 0
                or type(report.get("case_count")) is not int or report["case_count"] <= 0
                or report.get("failures") != []
                or ("cases" in report and (not isinstance(report["cases"], list)
                    or len(report["cases"]) != report["case_count"]
                    or any(case.get("pass") is not True for case in report["cases"])))):
            raise ValueError("CONTINUATION_COMPLETION_CHECK_UNPROVEN:" + task["task_id"])
        args = check.get("args", [])
        if not isinstance(args, list) or not args or args[0] in proven:
            raise ValueError("CONTINUATION_COMPLETION_CHECK_IDENTITY:" + task["task_id"])
        suffix = output[end:].strip()
        expected_suffix = (f"VERSION_CONTINUITY_SELFTEST|status=PASS|case_count={report['case_count']}|pass_count={report['case_count']}"
                           if args[0] == "tools/product_continuity/version_continuity_selftest.py" else "")
        if suffix != expected_suffix:
            raise ValueError("CONTINUATION_COMPLETION_TRAILING_OUTPUT:" + task["task_id"])
        proven[args[0]] = report["case_count"]
    if any(proven.get(name, 0) < minimum for name, minimum in COMPLETION_CHECKS[task["task_id"]].items()):
        raise ValueError("CONTINUATION_COMPLETION_CHECK_COVERAGE:" + task["task_id"])
    drift = {path: sha for path, sha in sources.items()
             if digest(_regular_source(root, "res://" + path).read_bytes()) != sha}
    if drift:
        successor.verify_completion_successor(root, task, drift, source_successor, read_ref, external_evidence)




LAYERED_AUTH_REF = {"path": "reports/reuse/full_convergence/generation10/commercial_slice_layered_authorization_001.json", "sha256": "73add2b32c712381bde1b0f9fa267c65c08ed413a26274bdd71547d306cdc2b2"}
DEVELOPMENT_TASK = "DECK_LIFECYCLE_PRESENTATION_SLICE_V1"
SLICE_MARKER_CONTRACTS = {
    "res://tests/v076_deck_lifecycle_presentation_test.gd": ("V076_DECK_LIFECYCLE_PRESENTATION_TEST", 69, "standard"),
    "res://tests/v076_deterministic_kernel_test.gd": ("V076_DETERMINISTIC_KERNEL_TEST", 77, "kernel"),
    "res://tests/v076_public_action_arrangement_privacy_test.gd": ("V076_PUBLIC_ACTION_ARRANGEMENT_PRIVACY_TEST", 8, "checks"),
    "res://tests/v075_combat_public_private_projection_test.gd": ("V075_COMBAT_PUBLIC_PRIVATE_PROJECTION_TEST", 70, "standard"),
    "res://tests/v076_commercial_shell_reachability_test.gd": ("V076_COMMERCIAL_SHELL_REACHABILITY_TEST", 32, "standard"),
    "res://tests/v076_commodity_loaded_viewport_test.gd": ("V076_COMMODITY_LOADED_VIEWPORT_TEST", 279, "affected"),
    "res://tests/v075_responsive_viewport_matrix_test.gd": ("V075_RESPONSIVE_VIEWPORT_MATRIX_TEST", 144, "affected"),
    "res://tests/v076_alpha07_human_playability_readiness_test.gd": ("V076_ALPHA07_HUMAN_PLAYABILITY_READINESS", 266, "affected"),
    "res://tests/v076_kernel_world_time_test.gd": ("V076_KERNEL_WORLD_TIME_TEST", 127, "standard"),
    "res://tests/v076_dbg_maintenance_expiry_test.gd": ("V076_DBG_MAINTENANCE_EXPIRY_TEST", 25, "standard"),
    "res://tests/v076_maintenance_kernel_composition_test.gd": ("V076_MAINTENANCE_KERNEL_COMPOSITION_TEST", 32, "standard"),
    "res://tests/v076_failed_genesis_recovery_test.gd": ("V076_FAILED_GENESIS_RECOVERY_TEST", 54, "standard"),
    "res://tests/v076_military_mission_lifecycle_reducer_test.gd": ("V076_MILITARY_MISSION_LIFECYCLE_REDUCER_TEST", 72, "checks_failures"),
    "res://tests/v076_monster_l1_directional_geodesic_move_test.gd": ("V076_MONSTER_L1_DIRECTIONAL_GEODESIC_MOVE_TEST", 47, "ratio"),
    "res://tests/v076_shared_half_edge_partition_test.gd": ("V076_SHARED_HALF_EDGE_PARTITION_TEST", 90, "ratio"),
    "res://tests/v076_terminal_drain_observer_test.gd": ("V076_TERMINAL_DRAIN_OBSERVER", 40, "ratio"),
    "res://tests/v076_production_military_composition_test.gd": ("V076_PRODUCTION_MILITARY_COMPOSITION", 138, "production_military"),
    "res://tests/v076_monster_terminal_drain_observation_test.gd": ("V076_MONSTER_TERMINAL_DRAIN_OBSERVATION_TEST", 43, "standard"),
    "res://tests/v076_production_ai_privacy_test.gd": ("V076_PRODUCTION_AI_PRIVACY_TEST", 78, "standard"),
    "res://tests/v076_production_victory_audit_readiness_test.gd": ("V076_PRODUCTION_VICTORY_AUDIT_READINESS_TEST", 65, "victory_readiness"),
}
SLICE_TESTS = set(SLICE_MARKER_CONTRACTS)



SLICE_EVIDENCE_ROOT = Path("D:/ss-v076-commercial-slice-goal-001-20260905")
# User-authorized new storage, not a replacement or alias for frozen D evidence.
SLICE_CURRENT_EVIDENCE_ROOT = Path("E:/SpaceSyndicateData/evidence")
SLICE_EVIDENCE_ROOTS = (SLICE_EVIDENCE_ROOT, SLICE_CURRENT_EVIDENCE_ROOT)
SLICE_PREFIXES = ("scripts/", "scenes/", "resources/", "assets/", "shaders/", "tests/", "addons/", "data/", "themes/", "localization/")
SLICE_EXACT = {"project.godot", "export_presets.cfg"}
SLICE_ASSETS = {
    "assets/third_party/commercial/ui/kenney_board_game_icons/icons/draw_deck.png",
    "assets/third_party/commercial/ui/kenney_board_game_icons/icons/discard_pile.png",
    "assets/third_party/commercial/ui/kenney_board_game_icons/icons/shuffle.png",
    "assets/third_party/commercial/ui/kenney_board_game_icons/LICENSE-CC0.txt",
}


def external_evidence(ref: dict) -> bytes:
    if not isinstance(ref, dict) or set(ref) != {"path", "sha256"}:
        raise ValueError("DEVELOPMENT_LANE_RAW_REFERENCE")
    if not isinstance(ref["path"], str) or not isinstance(ref["sha256"], str):
        raise ValueError("DEVELOPMENT_LANE_RAW_REFERENCE")
    path = Path(ref["path"])
    if (not path.is_absolute() or ".." in path.parts
            or not re.fullmatch(r"[0-9a-f]{64}", ref["sha256"])
            or not any(path.is_relative_to(base) for base in SLICE_EVIDENCE_ROOTS)):
        raise ValueError("DEVELOPMENT_LANE_RAW_BOUNDARY")
    # Reject file and ancestor aliases, including an approved root moved by junction.
    for segment in (path, *path.parents):
        if segment.is_symlink() or segment.is_junction():
            raise ValueError("DEVELOPMENT_LANE_RAW_BOUNDARY")
    resolved = path.resolve(strict=True)
    if resolved != path or not resolved.is_file():
        raise ValueError("DEVELOPMENT_LANE_RAW_BOUNDARY")
    raw = resolved.read_bytes()
    if digest(raw) != ref["sha256"]:
        raise ValueError("DEVELOPMENT_LANE_RAW_DRIFT")
    return raw



def slice_inputs(root: Path) -> list[dict]:
    rows = []
    for path in sorted(_git_source_paths(root)):
        if path in SLICE_EXACT or path.startswith(SLICE_PREFIXES):
            raw = _regular_source(root, "res://" + path).read_bytes()
            rows.append({"path": path, "sha256": digest(raw), "size_bytes": len(raw)})
    return rows


def slice_marker(target: str, output: str) -> bool:
    contract = SLICE_MARKER_CONTRACTS.get(target)
    if contract is None:
        return False
    name, minimum, kind = contract
    lines = [line.strip() for line in output.splitlines() if line.strip()]
    if not lines or sum(line.startswith(name + "|") for line in lines) != 1:
        return False
    line = lines[-1]
    if kind == "affected":
        return successor.affected_marker(target, line)
    if kind == "kernel":
        match = re.fullmatch(name + r"[|]PASS[|]([0-9]+)/([0-9]+)[|]V076_DETERMINISTIC_REPLAY_COUNT=([0-9]+)[|]V076_STATE_HASH_MISMATCH_COUNT=0", line)
        return bool(match and int(match[1]) == int(match[2]) >= minimum and int(match[3]) >= 2000)
    if kind == "victory_readiness":
        match = re.fullmatch(name + r"[|]status=PASS[|]checks=([0-9]+)[|]failures=0[|]step13_readiness=true[|]step13_golden=false[|]human_executed=false[|]human_confirmed=false[|]details=\[\]", line)
        return bool(match and int(match[1]) >= minimum)
    if kind in {"checks", "checks_failures"}:
        tail = r"[|]failures=0" if kind == "checks_failures" else ""
        match = re.fullmatch(name + r"[|]status=PASS[|]checks=([0-9]+)" + tail, line)
        return bool(match and int(match[1]) >= minimum)
    if kind == "ratio":
        match = re.fullmatch(name + r"[|]PASS[|]([0-9]+)/([0-9]+)", line)
    else:
        tail = r"failures=\[\]"
        if kind == "production_military":
            tail = r"production_scene_path=scenes/main[.]tscn[|]atomic_cutover=true[|]public_batch_entry_count=0[|]shared_sushi_track_resolution_count=0[|]production_green=false[|]human_green=false[|]details=\[\]"
        match = re.fullmatch(name + r"[|]status=PASS[|]passed=([0-9]+)[|]total=([0-9]+)[|]" + tail, line)
    return bool(match and int(match[1]) == int(match[2]) >= minimum)


def runner_marker_metadata_accepted(preflight: dict, report: dict) -> bool:
    # The current runner did not inspect completion markers. For this one
    # pinned preflight, the raw captured stdout still must pass slice_marker.
    if report.get("marker_found") is True:
        return True
    required = {"marker_required", "expected_completion_marker", "marker_found"}
    return (preflight == PREFLIGHT016_RUNNER_NULL_MARKER_METADATA
            and required <= set(report)
            and report["marker_required"] is False
            and report["expected_completion_marker"] is None
            and report["marker_found"] is None)


def runner_completion_accepted(preflight: dict, report: dict, target: str, output: str, stderr: bytes) -> bool:
    """Require successful runner diagnostics and a complete, unique raw marker."""
    return (report.get("status") == "passed"
            and type(report.get("process_exit_code")) is int and report["process_exit_code"] == 0
            and type(report.get("runner_exit_code")) is int and report["runner_exit_code"] == 0
            and report.get("timed_out") is False
            and report.get("remaining_project_runtime_process_ids") == []
            and all(type(report.get(key)) is int and report[key] == 0
                    for key in ("script_error_count", "diagnostic_count"))
            and runner_marker_metadata_accepted(preflight, report)
            and stderr == b"" and slice_marker(target, output))


def run_chain_tool_ref(preflight: dict, ref: dict, tooling_revalidation: dict | None) -> dict:
    """Resolve only exact 016 or authorized current run-chain refs."""
    if (tooling_revalidation is not None
            and ref == {"path": tooling_revalidation["path"],
                        "sha256": tooling_revalidation["sha256"]}):
        if (preflight == PREFLIGHT016_RUNNER_NULL_MARKER_METADATA
                or (preflight in (successor.PREFLIGHT017_CURRENT_AUDIT,
                                  successor.PREFLIGHT018_CURRENT_PLAYABLE_STAGE,
                                  successor.PREFLIGHT019_CURRENT_DECK_FEEDBACK)
                    and tooling_revalidation.get("current_pin_preflight") == preflight)):
            return ref
        raise ValueError("FULL_CODE_START_BASELINE_TOOL_PREIMAGE")
    return successor.revalidated_tool_ref(ref, tooling_revalidation)


def slice_asset_gate_pass(review: dict) -> bool:
    """Check the actual bounded asset gate output, never a summary label."""
    entries = review.get("actual_entry_results")
    if not isinstance(entries, list) or not entries or not isinstance(entries[0], dict):
        return False
    row = entries[0]
    command = row.get("command")
    if (not isinstance(command, list) or len(command) != 3
            or command[1:] != ["-B", "tools/assets/run_asset_registry_gate.py"]
            or type(row.get("exit_code")) is not int or row["exit_code"] != 0
            or row.get("stderr") != "" or not isinstance(row.get("stdout"), str)):
        return False
    if (digest(row["stdout"].encode("utf-8")) != row.get("stdout_sha256")
            or digest(b"") != row.get("stderr_sha256")):
        return False
    lines = [line.strip() for line in row["stdout"].splitlines() if line.strip()]
    if len(lines) != 3 or lines[0] != "ASSET_REGISTRY_GATE|validator_exit=0|query_exit=0":
        return False
    for line, prefix, zero_keys in (
        (lines[1], "ASSET_LICENSE_GATE|", ("attribution_required_but_missing_count", "reference_only_production_import_count", "unknown_license_production_use_count", "unregistered_production_asset_count")),
        (lines[2], "ASSET_REGISTRY_QUERY_SELFTEST|", ("license_unverified_commercial_result_count", "unknown_asset_query_false_accept_count")),
    ):
        if not line.startswith(prefix):
            return False
        try:
            payload = json.loads(line[len(prefix):])
        except (ValueError, TypeError):
            return False
        if (not isinstance(payload, dict) or payload.get("status") != "PASS" or payload.get("failures") != []
                or any(type(payload.get(key)) is not int or payload[key] != 0 for key in zero_keys)):
            return False
    return True


def apply_development_lane(root: Path, c: dict, result: dict) -> None:
    """Explicit non-release overlay; the original acceptance chain stays unmodified."""
    if "development_lane" not in c:
        return
    lane = c["development_lane"]
    expected_fields = {"authorization", "preflight", "task_id", "registered_preflights"}
    if (not isinstance(lane, dict) or set(lane) not in (expected_fields, expected_fields | {"full_code_start_revalidation"})
            or ("full_code_start_revalidation" in lane and not isinstance(lane["full_code_start_revalidation"], dict))):
        raise ValueError("DEVELOPMENT_LANE_SCHEMA")
    if lane["authorization"] != LAYERED_AUTH_REF or lane["task_id"] != DEVELOPMENT_TASK:
        raise ValueError("DEVELOPMENT_LANE_AUTHORIZATION")
    auth = json.loads(read_ref(root, lane["authorization"]))
    if (auth.get("scope") != "NON_RELEASE_DEVELOPMENT_ONLY"
            or auth.get("required_gate_waived") is not False
            or auth.get("new_code_requires_real_mcp") is not True):
        raise ValueError("DEVELOPMENT_LANE_SCOPE")
    if (result["status"] != "READY" or result["selected_task_id"] != "V076_FULL_CODE_MCP_PROVENANCE_CLOSURE"
            or "V076_CURRENT_NEXT_CONTINUATION_VALIDATION_REPAIR" not in result["completed_task_ids"]):
        raise ValueError("DEVELOPMENT_LANE_COMMON_PREREQUISITE")
    expected = ["DONE", "DONE", "PENDING", "BLOCKED", "BLOCKED", "BLOCKED", "BLOCKED"]
    if [task["status"] for task in c["steps"]] != expected:
        raise ValueError("DEVELOPMENT_LANE_ACCEPTANCE_STATE_CHANGED")
    proof, edges = successor.selected_preflight(root, lane, read_ref)
    if (proof.get("task_id") != DEVELOPMENT_TASK or proof.get("status") != "PASS_AFFECTED_BASELINE_ONLY"
            or proof.get("historical_full_code_mcp_status") != "FAIL_UNPROVEN"
            or any(proof.get(key) is not False for key in ("required_gate_complete", "asset_release_complete", "production_green", "human_green"))):
        raise ValueError("DEVELOPMENT_LANE_FALSE_GREEN")
    tooling_revalidation = successor.verify_full_code_start_lane(root, lane, read_ref, external_evidence)
    sources = proof.get("source_sha256")
    required = {p[6:] for p in SLICE_TESTS} | {"scripts/presentation/v076_deck_lifecycle_presentation.gd", "scenes/ui/v076/V076DeckLifecyclePresentation.tscn", "scenes/main.tscn", "scripts/runtime/menu_lifecycle_application_flow_controller.gd"}
    if not isinstance(sources, dict) or not required <= set(sources):
        raise ValueError("DEVELOPMENT_LANE_SOURCE_COVERAGE")
    for path, sha in sources.items():
        read_ref(root, successor.revalidated_tool_ref({"path": path, "sha256": sha}, tooling_revalidation))
    chain = json.loads(external_evidence(proof["bound_run_evidence"]))
    if (chain.get("before_after_complete_payload_equal") is not True
            or len(chain.get("runs", [])) != len(SLICE_TESTS)):
        raise ValueError("DEVELOPMENT_LANE_RUN_CHAIN")
    tools = chain.get("tool_inputs_before_and_after_equal")
    expected_tools = {"tools/invoke_godot_test.ps1", "tools/product_continuity/product_surface_reachability_audit.py", "C:/Users/Administrator/AppData/Local/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7-stable_win64.exe"}
    if not isinstance(tools, list) or len(tools) != 3 or {ref["path"] for ref in tools} != expected_tools:
        raise ValueError("DEVELOPMENT_LANE_TOOL_INPUT_COVERAGE")
    for ref in tools:
        if Path(ref["path"]).is_absolute():
            if digest(Path(ref["path"]).read_bytes()) != ref["sha256"]:
                raise ValueError("DEVELOPMENT_LANE_ENGINE_DRIFT")
        else:
            read_ref(root, run_chain_tool_ref(lane["preflight"], ref, tooling_revalidation))
    for key, source in (("inputs_before", "input_before"), ("inputs_after", "input_after")):
        if proof[key] != {k: chain[source][k] for k in ("path", "sha256")}:
            raise ValueError("DEVELOPMENT_LANE_INPUT_CHAIN_CONFLICT")
    before = json.loads(external_evidence(proof["inputs_before"]))
    after = json.loads(external_evidence(proof["inputs_after"]))
    live_inputs = slice_inputs(root)
    if (before.get("files") != live_inputs or after.get("files") != live_inputs
            or before.get("files_sha256") != digest(canonical(live_inputs))
            or after.get("files_sha256") != before.get("files_sha256")):
        raise ValueError("DEVELOPMENT_LANE_EXECUTION_INPUT_DRIFT")
    tests = proof.get("test_runs")
    if not isinstance(tests, list) or len(tests) != len(SLICE_TESTS):
        raise ValueError("DEVELOPMENT_LANE_TEST_COVERAGE")
    seen = set()
    for test in tests:
        report = json.loads(external_evidence(test["raw_result"]))
        target = report.get("target_path")
        if target not in SLICE_TESTS or target in seen:
            raise ValueError("DEVELOPMENT_LANE_TEST_IDENTITY")
        seen.add(target)
        members = [run for run in chain["runs"] if run.get("target_path") == target]
        if len(members) != 1:
            raise ValueError("DEVELOPMENT_LANE_RUN_CHAIN_TARGET")
        for refkey, rawkey in (("raw_result", "result_json"), ("stdout_raw", "stdout_raw"), ("stderr_raw", "stderr_raw")):
            if test[refkey] != {k: members[0][rawkey][k] for k in ("path", "sha256")}:
                raise ValueError("DEVELOPMENT_LANE_RUN_CHAIN_RECORD")
        if Path(report.get("project_path", "")).resolve() != root.resolve():
            raise ValueError("DEVELOPMENT_LANE_RUN_ROOT")
        args = report.get("command_arguments", [])
        if (not isinstance(args, list) or len(args) != 7 or args[0:2] != ["--headless", "--path"]
                or Path(args[2]).resolve() != root.resolve() or args[3] != "--log-file"
                or args[5:] != ["--script", target] or report.get("test_arguments") != []
                or type(report.get("process_exit_code")) is not int or report["process_exit_code"] != 0):
            raise ValueError("DEVELOPMENT_LANE_RUN_COMMAND")
        if (report.get("status") != "passed" or report.get("target_type") != "script"
                or type(report.get("runner_exit_code")) is not int or report["runner_exit_code"] != 0
                or report.get("timed_out") is not False or not runner_marker_metadata_accepted(lane["preflight"], report)
                or report.get("remaining_project_runtime_process_ids") != []
                or any(type(report.get(key)) is not int or report[key] != 0 for key in ("script_error_count", "diagnostic_count"))):
            raise ValueError("DEVELOPMENT_LANE_TEST_FAILED")
        for kind in ("stdout", "stderr"):
            capture = report.get(kind + "_capture", {})
            raw = external_evidence(test[kind + "_raw"])
            text = raw.decode("utf-8", errors="strict")
            if (not isinstance(text, str) or capture.get("capture_complete") is not True
                    or capture.get("sha256") != digest(text.encode("utf-8"))
                    or capture.get("byte_length") != len(text.encode("utf-8"))):
                raise ValueError("DEVELOPMENT_LANE_CAPTURE_MISMATCH")
        output = external_evidence(test["stdout_raw"]).decode("utf-8", errors="strict")
        if not runner_completion_accepted(lane["preflight"], report, target, output,
                                          external_evidence(test["stderr_raw"])):
            raise ValueError("DEVELOPMENT_LANE_MARKER_UNPROVEN")
    assets = proof.get("asset_scope")
    if (not isinstance(assets, dict) or type(assets.get("new_asset_count")) is not int or assets["new_asset_count"] != 0
            or assets.get("status") != "FIXED_DECK_ICONS_VERIFIED_DYNAMIC_SCOPE_OPEN"
            or not isinstance(assets.get("bound_paths"), list) or len(assets["bound_paths"]) < 4):
        raise ValueError("DEVELOPMENT_LANE_ASSET_SCOPE")
    asset_paths = [ref["path"] for ref in assets["bound_paths"]]
    if len(set(asset_paths)) != len(asset_paths) or not SLICE_ASSETS <= set(asset_paths):
        raise ValueError("DEVELOPMENT_LANE_ASSET_COVERAGE")
    for ref in assets["bound_paths"]:
        read_ref(root, ref)
    if not set(ref["path"] for ref in assets["bound_paths"]) <= set(sources):
        raise ValueError("DEVELOPMENT_LANE_ASSET_SOURCE_COVERAGE")
    asset_review = json.loads(external_evidence(assets["review"]))
    if not slice_asset_gate_pass(asset_review):
        raise ValueError("DEVELOPMENT_LANE_ACTUAL_ASSET_GATE_FAILED")
    asset_tools = asset_review.get("existing_tool_references")
    if (not isinstance(asset_tools, list) or len(asset_tools) != 3
            or {ref["path"] for ref in asset_tools} != {"tools/assets/validate_asset_registry.py", "tools/assets/run_asset_registry_gate.py", "tools/assets/query_asset_registry.py"}):
        raise ValueError("DEVELOPMENT_LANE_ASSET_TOOL_COVERAGE")
    for ref in asset_tools:
        read_ref(root, ref)
    summary = asset_review.get("summary", {})
    if (summary.get("direct_three_deck_icons_verified") is not True
            or summary.get("static_missing_count") != 0
            or asset_review.get("commercial_acceptance") is not False):
        raise ValueError("DEVELOPMENT_LANE_ASSET_REVIEW")
    for key in ("registry_reference", "notices_reference"):
        ref = asset_review[key]
        relative = Path(ref["path"]).resolve().relative_to(root.resolve()).as_posix()
        read_ref(root, {"path": relative, "sha256": ref["sha256"]})
    dependencies = asset_review["dependencies"]
    dep_paths = [row["path"] for row in dependencies]
    expected_paths = {"res://scenes/ui/v076/V076DeckLifecyclePresentation.tscn"} | {"res://" + p for p in SLICE_ASSETS if p.endswith(".png")}
    if (not dependencies or len(dep_paths) != len(set(dep_paths)) or not expected_paths <= set(dep_paths)
            or type(summary.get("unclosed_asset_leaf_count")) is not int or summary["unclosed_asset_leaf_count"] < 0
            or summary["unclosed_asset_leaf_count"] != len(summary["assets_without_complete_exact_registry_facts"])):
        raise ValueError("DEVELOPMENT_LANE_ASSET_DEPENDENCY_COVERAGE")
    for row in dependencies:
        read_ref(root, {"path": row["path"].removeprefix("res://"), "sha256": row["sha256"]})
    for parent, child in edges:
        successor.verify_preflight_delta(root, parent, child, read_ref, external_evidence, check_live=(child is proof),
            tooling_successor_ref=(tooling_revalidation["source_successor"] if child is proof and tooling_revalidation else None))
    if successor.codex_admission(root, proof, lane["preflight"]) is not None:
        # The existing selector already chose the eligible registered task.
        # Preserve its action, task identity, dependency results and DONE set.
        result.update(selection_kind="DEVELOPMENT_ONLY_NOT_RELEASE",
            development_authorization=lane["authorization"],
            continuity_admission=successor.CODEX_ADMISSION_AUTH,
            historical_full_code_mcp_status="FAIL_UNPROVEN", required_gate_complete=False,
            asset_release_complete=False, slice_candidate_complete=False,
            asset_dynamic_scope="OPEN_NOT_CANDIDATE_APPROVAL",
            unclosed_static_asset_leaf_count=summary["unclosed_asset_leaf_count"])
        return
    result.update(
        selection_kind="DEVELOPMENT_ONLY_NOT_RELEASE",
        acceptance_chain_selected_task_id=result["selected_task_id"],
        selected_task_id=DEVELOPMENT_TASK,
        action="Validate the existing production Deck slice through normal New Game and natural action windows; repair only evidenced local blockers via real MCP. Keep historical provenance, asset release and Required Gate pending; no release or human-green claim.",
        development_authorization=lane["authorization"],
        historical_full_code_mcp_status="FAIL_UNPROVEN", required_gate_complete=False,
        asset_release_complete=False, slice_candidate_complete=False,
        asset_dynamic_scope="OPEN_NOT_CANDIDATE_APPROVAL",
        unclosed_static_asset_leaf_count=summary["unclosed_asset_leaf_count"],
        deferred_acceptance_tasks=[t["task_id"] for t in c["steps"][2:6]],
        prerequisites=["EXPLICIT_LAYERED_USER_AUTHORIZATION", "CURRENT_AFFECTED_BASELINE", "EXISTING_OWNER_CHAIN"],
    )


def resolve_continuation(root: Path, registry: dict) -> dict:
    result = {"status": "HOLD", "work_item_id": WORK_ID, "selected_task_id": None,
              "selection_kind": "TOOLING_PREREQUISITE_ONLY", "read_only": True,
              "executed_task_count": 0, "completed_task_ids": [], "reasons": [],
              "historical_sources_ignored": [], "production_green": False, "human_green": False}
    try:
        matches = [w for w in registry["current_work_items"] if w.get("work_item_id") == WORK_ID]
        if len(matches) != 1:
            raise ValueError("CONTINUATION_WORK_IDENTITY")
        work = matches[0]
        c = work.get("continuation")
        if not isinstance(c, dict) or c.get("schema_version") != 1:
            raise ValueError("CONTINUATION_CURRENT_PROJECTION_MISSING")
        if work.get("owner_component_id") != OWNER_ID or c.get("owner_component_id") != OWNER_ID:
            raise ValueError("CONTINUATION_OWNER_MISMATCH")
        if work.get("status") in {"DONE", "CANCELLED", "SUPERSEDED"}:
            raise ValueError("CONTINUATION_PARENT_NOT_ACTIVE")
        components = json.loads(_regular_source(root, "res://docs/architecture/V076_HISTORICAL_REUSE_REGISTRY.json").read_bytes())["component_inventory"]
        presentation = [r for r in components if r.get("component_id") == OWNER_ID]
        owners = [r for r in components if r.get("component_id") == "component.current.v075_runtime_owner"]
        if (len(presentation) != 1 or len(owners) != 1
                or presentation[0].get("component_role") != "PRESENTATION"
                or presentation[0].get("reuse_disposition") != "ADAPT_AS_CONSUMER"
                or presentation[0].get("owner_component_id") != owners[0]["component_id"]
                or owners[0].get("component_role") != "OWNER"):
            raise ValueError("CONTINUATION_EXISTING_OWNER_CHAIN_INVALID")
        _regular_source(root, "res://" + presentation[0]["path"])
        _regular_source(root, "res://" + owners[0]["path"])
        auth = c["authorization"]
        if auth != {"path": AUTH_PATH, "sha256": AUTH_HASH}:
            raise ValueError("CONTINUATION_AUTHORIZATION_SUPERSEDED_OR_UNKNOWN")
        if json.loads(read_ref(root, auth)).get("authorization_id") != AUTH_ID:
            raise ValueError("CONTINUATION_AUTHORIZATION_IDENTITY")
        if c["effective_request"] != REQUEST_REF:
            raise ValueError("CONTINUATION_EFFECTIVE_REQUEST_CONFLICT")
        read_ref(root, c["effective_request"])
        # Exact prior-source disposition is explicit, not newest-file wins.
        history = c["historical_sources"]
        if not isinstance(history, list) or not history:
            raise ValueError("CONTINUATION_HISTORY_DISPOSITION_MISSING")
        if (len(history) != len(HISTORY_PATHS)
                or {s["evidence"]["path"] for s in history} != set(HISTORY_PATHS)):
            raise ValueError("CONTINUATION_HISTORICAL_SOURCE_SET_CONFLICT")
        archived = work["historical_projection"]
        if (archived.get("disposition") != "HISTORICAL_NOT_DISPATCHABLE"
                or not re.fullmatch(r"[0-9a-f]{40}", str(archived.get("source_anchor", "")))):
            raise ValueError("CONTINUATION_HISTORICAL_PROJECTION_INVALID")
        git_bytes(root, "merge-base", "--is-ancestor", archived["source_anchor"], "HEAD")
        old_registry = json.loads(git_bytes(root, "show", archived["source_anchor"] + ":" + REGISTRY))
        old_work = next(w for w in old_registry["current_work_items"] if w["work_item_id"] == WORK_ID)
        if archived.get("value") != old_work:
            raise ValueError("CONTINUATION_HISTORICAL_PROJECTION_CHANGED")
        old_milestone = registry["commercial_presentation_milestone"]["historical_snapshot"]
        if (old_milestone.get("disposition") != "HISTORICAL_NOT_DISPATCHABLE"
                or old_milestone.get("value") != old_registry["commercial_presentation_milestone"]):
            raise ValueError("CONTINUATION_HISTORICAL_MILESTONE_CHANGED")
        for source in history:
            if source.get("disposition") != "HISTORICAL_NOT_DISPATCHABLE":
                raise ValueError("CONTINUATION_SOURCE_CONFLICT")
            read_ref(root, source["evidence"])
            result["historical_sources_ignored"].append(source["evidence"]["path"])
        if c.get("current_source_policy") != "EXPLICIT_REGISTRY_PROJECTION_NOT_MTIME":
            raise ValueError("CONTINUATION_SOURCE_POLICY_CONFLICT")
        ws = c["workspace"]
        live = workspace_state(root, ws["anchor_head_sha"])
        if (work.get("latest_commit") != ws["anchor_head_sha"]
                or work.get("current_branch") != ws["branch"]
                or (live["branch"] and live["branch"] != ws["branch"])):
            raise ValueError("CONTINUATION_WORKSPACE_IDENTITY_CONFLICT")
        if live["anchor_tree"] != ws["anchor_tree_sha"]:
            raise ValueError("CONTINUATION_ANCHOR_TREE_MISMATCH")
        if (live["uid_inventory_sha256"] != ws["uid_inventory_sha256"]
                and not live.get("clean_detached_checkout", False)):
            raise ValueError("CONTINUATION_UNTRACKED_UID_DRIFT")
        files = ws["bound_files"]
        if not isinstance(files, dict) or not files:
            raise ValueError("CONTINUATION_WORKTREE_BINDINGS_MISSING")
        if set(live["delta_paths"]) != set(ws["delta_paths"]) or not set(live["delta_paths"]) <= set(files):
            raise ValueError("CONTINUATION_UNREVIEWED_WORKTREE_DELTA")
        for path, sha in files.items():
            if path in PROJECTION_PATHS:
                raise ValueError("CONTINUATION_SELF_REFERENTIAL_BINDING")
            read_ref(root, {"path": path, "sha256": sha})
        tasks = c["steps"]
        if not isinstance(tasks, list) or not tasks:
            raise ValueError("CONTINUATION_STEPS_MISSING")
        by_id = {}
        for task in tasks:
            tid = task.get("task_id")
            if not isinstance(tid, str) or not tid or tid in by_id or task.get("status") not in STATUSES:
                raise ValueError("CONTINUATION_TASK_ID_OR_STATUS_INVALID")
            if not isinstance(task.get("dependencies"), list) or not isinstance(task.get("blocking_items"), list):
                raise ValueError("CONTINUATION_DEPENDENCIES_MALFORMED:" + tid)
            if not isinstance(task.get("action"), str) or not task["action"].strip():
                raise ValueError("CONTINUATION_ACTION_MISSING:" + tid)
            if tid not in REQUIRED_DEPENDENCIES or task["dependencies"] != REQUIRED_DEPENDENCIES[tid]:
                raise ValueError("CONTINUATION_UNAPPROVED_TASK_OR_DEPENDENCIES:" + tid)
            if task["action"] != TASK_ACTIONS[tid]:
                raise ValueError("CONTINUATION_ACTION_CONFLICT:" + tid)
            by_id[tid] = task
        if set(by_id) != set(REQUIRED_DEPENDENCIES):
            raise ValueError("CONTINUATION_TASK_SET_INCOMPLETE")
        visiting, visited = set(), set()
        def visit(tid):
            if tid in visiting:
                raise ValueError("CONTINUATION_DEPENDENCY_CYCLE:" + tid)
            if tid in visited:
                return
            if tid not in by_id:
                raise ValueError("CONTINUATION_DEPENDENCY_UNKNOWN:" + str(tid))
            visiting.add(tid)
            for dep in by_id[tid]["dependencies"]:
                visit(dep)
            visiting.remove(tid)
            visited.add(tid)
        for tid, task in by_id.items():
            visit(tid)
            if task["status"] == "DONE":
                if any(by_id[d]["status"] != "DONE" for d in task["dependencies"]):
                    raise ValueError("CONTINUATION_COMPLETED_DEPENDENCY_CONFLICT:" + tid)
                completion_ref = (task.get("source_successor") if tid == "V076_CONTINUITY_SOURCE_BOUNDARY_REPAIR"
                                  else work.get("active_delta_revalidation", {}).get("source_successor"))
                completion(root, task, completion_ref)
                result["completed_task_ids"].append(tid)
            elif "completion" in task:
                raise ValueError("CONTINUATION_COMPLETION_STATUS_CONFLICT:" + tid)
        current, next_id = c["current_task_id"], c["next_task_id"]
        if current not in by_id or (next_id is not None and next_id not in by_id):
            raise ValueError("CONTINUATION_CURRENT_OR_NEXT_UNKNOWN")
        ordered = list(REQUIRED_DEPENDENCIES)
        position = ordered.index(current)
        expected_next = ordered[position + 1] if position + 1 < len(ordered) else None
        if next_id != expected_next:
            raise ValueError("CONTINUATION_NEXT_NOT_DIRECT_SUCCESSOR")
        if work.get("next_task") != next_id:
            raise ValueError("CONTINUATION_LEGACY_NEXT_CONFLICT")
        # A verified DONE current pointer is a historical cursor, never a new dispatch.
        selected = next_id if by_id[current]["status"] == "DONE" else current
        if selected is None:
            if any(t["status"] in {"PENDING", "BLOCKED"} for t in tasks):
                raise ValueError("CONTINUATION_NEXT_MISSING_WITH_REMAINING_WORK")
            result["status"] = "COMPLETE"
            return result
        task = by_id[selected]
        if task["status"] != "PENDING":
            raise ValueError("CONTINUATION_TASK_NOT_PENDING:" + selected)
        if task["blocking_items"]:
            raise ValueError("CONTINUATION_TASK_BLOCKED:" + selected)
        for dep in task["dependencies"]:
            if by_id[dep]["status"] != "DONE":
                raise ValueError("CONTINUATION_DEPENDENCY_NOT_DONE:" + dep)
        # Also reject an invalid successor even while another current task is pending.
        if next_id is not None and by_id[next_id]["status"] in {"CANCELLED", "SUPERSEDED", "DONE"}:
            raise ValueError("CONTINUATION_SUCCESSOR_INVALID:" + next_id)
        result.update(status="READY", selected_task_id=selected, action=task["action"],
                      prerequisites=list(task["dependencies"]), current_task_id=current,
                      next_task_id=next_id, anchor_head_sha=ws["anchor_head_sha"],
                      snapshot_kind="COMMITTED_ANCESTOR_PLUS_VERIFIED_WORKTREE_DELTA")
        apply_development_lane(root, c, result)
    except (OSError, ValueError, KeyError, TypeError, AttributeError, RecursionError, StopIteration) as exc:
        result["status"] = "HOLD"
        result["selected_task_id"] = None
        result["reasons"] = [str(exc)]
    return result
