"""Focused authorized-development negatives; never launches or edits the game."""
from __future__ import annotations
import copy
from contextlib import nullcontext
import json
from pathlib import Path
from unittest.mock import patch
import current_work_continuation as c
import version_continuity_gate as gate



def external_evidence_cases():
    """Current-reader positives and fail-closed boundaries; temporary bytes only."""
    import tempfile
    results = []
    def check(name, condition, kind="actual_reader"):
        results.append({"case": name, "pass": bool(condition), "evidence_kind": kind})
    def accepted(name, ref, expected):
        try:
            check(name, c.external_evidence(ref) == expected)
        except (OSError, ValueError, TypeError):
            check(name, False)
    def rejected(name, ref, token=None, kind="actual_reader"):
        try:
            c.external_evidence(ref)
            check(name, False, kind)
        except (OSError, ValueError, TypeError) as error:
            check(name, token is None or token in str(error), kind)
    old = c.SLICE_EVIDENCE_ROOT / "scoped-assets-021.json"
    old_bytes = old.read_bytes()
    accepted("reader_preserves_actual_frozen_D_evidence", {"path": old.as_posix(), "sha256": c.digest(old_bytes)}, old_bytes)
    check("reader_only_two_exact_authorized_roots", c.SLICE_EVIDENCE_ROOTS == (Path("D:/ss-v076-commercial-slice-goal-001-20260905"), Path("E:/SpaceSyndicateData/evidence")))
    with tempfile.TemporaryDirectory(prefix="reader-negative-", dir=c.SLICE_CURRENT_EVIDENCE_ROOT) as directory:
        base = Path(directory).resolve()
        file = base / "evidence.json"
        first, second = b'{"current":1}\n', b'{"current":2}\n'
        file.write_bytes(first)
        valid = {"path": file.as_posix(), "sha256": c.digest(first)}
        accepted("reader_accepts_current_E_bytes", valid, first)
        file.write_bytes(second)
        rejected("reader_changed_bytes_invalidate_prior_hash", valid, "RAW_DRIFT")
        valid = {"path": file.as_posix(), "sha256": c.digest(second)}
        accepted("reader_accepts_rebound_E_bytes", valid, second)
        for name, value in (("missing_hash", {"path":file.as_posix()}), ("extra_claim", dict(valid, approved=True)), ("boolean_hash", dict(valid,sha256=True)), ("non_string_path", dict(valid,path=1)), ("not_object", [])):
            rejected("reader_"+name, value, "RAW_REFERENCE")
        for name, path in (("relative", "evidence.json"), ("C", "C:/evidence.json"), ("D_outside", "D:/evidence.json"), ("E_temp", "E:/SpaceSyndicateData/temp/evidence.json"), ("E_profiles", "E:/SpaceSyndicateData/profiles/evidence.json"), ("prefix_collision", "E:/SpaceSyndicateData/evidence-evil/evidence.json"), ("traversal", base.as_posix()+"/../evidence.json")):
            rejected("reader_rejects_"+name, {"path":path,"sha256":valid["sha256"]}, "RAW_BOUNDARY")
        rejected("reader_rejects_bad_hash_syntax", dict(valid,sha256="x"*64), "RAW_BOUNDARY")
        rejected("reader_rejects_wrong_hash", dict(valid,sha256="0"*64), "RAW_DRIFT")
        rejected("reader_rejects_directory", dict(valid,path=base.as_posix()), "RAW_BOUNDARY")
        # Inject filesystem metadata responses, never claim these are real OS junction creations.
        for name, predicate, suspect in (("file_symlink","is_symlink",file), ("parent_symlink","is_symlink",base), ("root_junction","is_junction",c.SLICE_CURRENT_EVIDENCE_ROOT)):
            with patch.object(Path,predicate,lambda p,s=suspect:p==s), patch.object(Path,"read_bytes",side_effect=AssertionError("must reject before read")):
                rejected("reader_rejects_"+name,valid,"RAW_BOUNDARY","filesystem_metadata_negative")
        file.unlink()
        rejected("reader_rejects_missing_E_file",valid)
    return results


def source015_marker_only_cases():
    """Focused exact preflight016 raw-run and tool-ref checks; not a full lane run."""
    root = gate.repo_root()
    preflight_ref = c.PREFLIGHT016_RUNNER_NULL_MARKER_METADATA
    proof = json.loads(c.read_ref(root, preflight_ref))
    results = []
    def check(name, condition):
        results.append({"case": name, "pass": bool(condition)})
    runs = proof["test_runs"]
    check("exact_preflight016_has_20_bound_runs", len(runs) == 20)
    for number, item in enumerate(runs):
        report = json.loads(c.external_evidence(item["raw_result"]))
        stdout_raw = c.external_evidence(item["stdout_raw"])
        stderr = c.external_evidence(item["stderr_raw"])
        stdout = stdout_raw.decode("utf-8", errors="strict")
        target = report["target_path"]
        check(f"actual_raw_run_{number:02d}",
              target in c.SLICE_TESTS
              and report["stdout_capture"]["sha256"] == c.digest(stdout_raw)
              and report["stderr_capture"]["sha256"] == c.digest(stderr)
              and c.runner_completion_accepted(preflight_ref, report, target, stdout, stderr))
        check(f"duplicate_actual_marker_rejected_{number:02d}",
              not c.runner_completion_accepted(preflight_ref, report, target, stdout + "\n" + stdout.splitlines()[-1], stderr))
        check(f"trailing_actual_output_rejected_{number:02d}",
              not c.runner_completion_accepted(preflight_ref, report, target, stdout + "\nINCOMPLETE", stderr))
    first = runs[0]
    report = json.loads(c.external_evidence(first["raw_result"]))
    stdout = c.external_evidence(first["stdout_raw"]).decode("utf-8", errors="strict")
    target = report["target_path"]
    wrong_preflight = proof["predecessor"]
    check("wrong_preflight_rejects_null_runner_metadata",
          not c.runner_completion_accepted(wrong_preflight, report, target, stdout, b""))
    for field, wrong in (("marker_required", True), ("expected_completion_marker", "forged"),
                         ("marker_found", False), ("marker_found", True)):
        changed = dict(report, **{field: wrong})
        if field == "marker_found" and wrong is True:
            continue  # The pre-existing marker_found=true path remains valid.
        check("wrong_" + field + "_" + str(wrong),
              not c.runner_completion_accepted(preflight_ref, changed, target, stdout, b""))
        missing = dict(report)
        missing.pop(field)
        check("missing_" + field,
              not c.runner_completion_accepted(preflight_ref, missing, target, stdout, b""))
    old_report = dict(report, marker_found=True)
    check("old_marker_found_true_path_remains_valid",
          c.runner_completion_accepted(wrong_preflight, old_report, target, stdout, b""))
    for field, wrong in (("status", "failed"), ("process_exit_code", 1),
                         ("runner_exit_code", 1), ("timed_out", True),
                         ("diagnostic_count", 1), ("script_error_count", 1),
                         ("remaining_project_runtime_process_ids", [1])):
        check("failed_" + field,
              not c.runner_completion_accepted(preflight_ref, dict(report, **{field: wrong}), target, stdout, b""))
    check("nonempty_stderr_rejected",
          not c.runner_completion_accepted(preflight_ref, report, target, stdout, b"error"))
    check("different_target_rejected",
          not c.runner_completion_accepted(preflight_ref, report, "res://tests/unknown.gd", stdout, b""))
    for bad in (b"\xff", b"\xc3", b"\x80"):
        try:
            bad.decode("utf-8", errors="strict")
            valid = True
        except UnicodeDecodeError:
            valid = False
        check("bad_utf8_" + bad.hex() + "_rejected", not valid)
    boundary = json.loads(c.read_ref(root, c.successor.FULL_CODE_BOUNDARY_SUCCESSOR))
    old_ref = {"path": "tools/product_continuity/product_surface_reachability_audit.py",
               "sha256": proof["source_sha256"]["tools/product_continuity/product_surface_reachability_audit.py"]}
    current_ref = {"path": old_ref["path"], "sha256": boundary["current_sources"][old_ref["path"]]}
    chain = json.loads(c.external_evidence(proof["bound_run_evidence"]))
    actual_tool_refs = [row for row in chain["tool_inputs_before_and_after_equal"] if row["path"] == old_ref["path"]]
    tooling = {"path": old_ref["path"], "before_sha256": old_ref["sha256"], "sha256": current_ref["sha256"]}
    check("actual_run_chain_uses_exact_boundary_current_ref", actual_tool_refs == [current_ref])
    check("exact_preflight016_current_ref_resolves_to_itself",
          c.run_chain_tool_ref(preflight_ref, current_ref, tooling) == current_ref
          and c.read_ref(root, current_ref) == (root / current_ref["path"]).read_bytes())
    check("old_preimage_still_maps_to_proved_current",
          c.run_chain_tool_ref(preflight_ref, old_ref, tooling) == current_ref)
    for name, preflight, ref in (("third_hash", preflight_ref, dict(current_ref, sha256="0" * 64)),
                                 ("wrong_preflight", wrong_preflight, current_ref)):
        try:
            c.run_chain_tool_ref(preflight, ref, tooling)
            rejected = False
        except ValueError as error:
            rejected = "FULL_CODE_START_BASELINE_TOOL_PREIMAGE" in str(error)
        check(name + "_current_ref_rejected", rejected)
    preflight017 = c.successor.PREFLIGHT017_CURRENT_AUDIT
    tooling017 = dict(tooling, current_pin_preflight=preflight017)
    check("exact_preflight017_current_ref_resolves_to_itself",
          c.run_chain_tool_ref(preflight017, current_ref, tooling017) == current_ref)
    check("preflight017_old_boundary_preimage_resolves_to_current",
          c.run_chain_tool_ref(preflight017, old_ref, tooling017) == current_ref)
    for name, selected, ref in (
        ("preflight017_third_hash", preflight017, dict(current_ref, sha256="0" * 64)),
        ("preflight017_wrong_preflight", wrong_preflight, current_ref),
        ("preflight017_missing_verified_identity", preflight017, current_ref),
    ):
        try:
            c.run_chain_tool_ref(selected, ref,
                tooling if name == "preflight017_missing_verified_identity" else tooling017)
            rejected = False
        except ValueError as error:
            rejected = "FULL_CODE_START_BASELINE_TOOL_PREIMAGE" in str(error)
        check(name + "_rejected", rejected)
    try:
        c.successor.verify_full_code_start_lane(None,
            {"preflight": preflight017}, None, None)
        missing_binding_rejected = False
    except ValueError as error:
        missing_binding_rejected = "FULL_CODE_START_LANE_SCOPE" in str(error)
    check("preflight017_missing_lane_binding_rejected", missing_binding_rejected)
    preflight018 = c.successor.PREFLIGHT018_CURRENT_PLAYABLE_STAGE
    tooling018 = dict(tooling, current_pin_preflight=preflight018)
    check("exact_preflight018_current_ref_resolves_to_itself",
          c.run_chain_tool_ref(preflight018, current_ref, tooling018) == current_ref)
    check("preflight018_old_boundary_preimage_resolves_to_current",
          c.run_chain_tool_ref(preflight018, old_ref, tooling018) == current_ref)
    for name, selected, ref, verified_tooling in (
        ("preflight018_third_hash", preflight018, dict(current_ref, sha256="0" * 64), tooling018),
        ("preflight018_wrong_preflight", preflight017, current_ref, tooling018),
        ("preflight018_missing_verified_identity", preflight018, current_ref, tooling),
        ("preflight018_wrong_pin", preflight018, current_ref,
         dict(tooling, current_pin_preflight=preflight017)),
    ):
        try:
            c.run_chain_tool_ref(selected, ref, verified_tooling)
            rejected = False
        except ValueError as error:
            rejected = "FULL_CODE_START_BASELINE_TOOL_PREIMAGE" in str(error)
        check(name + "_rejected", rejected)
    try:
        c.successor.verify_full_code_start_lane(None,
            {"preflight": preflight018}, None, None)
        missing_binding_rejected = False
    except ValueError as error:
        missing_binding_rejected = "FULL_CODE_START_LANE_SCOPE" in str(error)
    check("preflight018_missing_lane_binding_rejected", missing_binding_rejected)
    preflight019 = c.successor.PREFLIGHT019_CURRENT_DECK_FEEDBACK
    tooling019 = dict(tooling, current_pin_preflight=preflight019)
    check("exact_preflight019_current_ref_resolves_to_itself",
          c.run_chain_tool_ref(preflight019, current_ref, tooling019) == current_ref)
    check("preflight019_old_boundary_preimage_resolves_to_current",
          c.run_chain_tool_ref(preflight019, old_ref, tooling019) == current_ref)
    for name, selected, ref, verified_tooling in (
        ("preflight019_third_hash", preflight019, dict(current_ref, sha256="0" * 64), tooling019),
        ("preflight019_wrong_preflight", preflight018, current_ref, tooling019),
        ("preflight019_missing_verified_identity", preflight019, current_ref, tooling),
        ("preflight019_wrong_pin", preflight019, current_ref,
         dict(tooling, current_pin_preflight=preflight018)),
    ):
        try:
            c.run_chain_tool_ref(selected, ref, verified_tooling)
            rejected = False
        except ValueError as error:
            rejected = "FULL_CODE_START_BASELINE_TOOL_PREIMAGE" in str(error)
        check(name + "_rejected", rejected)
    try:
        c.successor.verify_full_code_start_lane(None,
            {"preflight": preflight019}, None, None)
        missing_binding_rejected = False
    except ValueError as error:
        missing_binding_rejected = "FULL_CODE_START_LANE_SCOPE" in str(error)
    check("preflight019_missing_lane_binding_rejected", missing_binding_rejected)
    check("preflight016_historical_source_pin_unchanged",
          proof["source_sha256"][old_ref["path"]] == old_ref["sha256"])
    return results


def main():
    root = gate.repo_root()
    registry = gate.load_registry(root)
    projection = next(w["continuation"] for w in registry["current_work_items"] if w["work_item_id"] == c.WORK_ID)
    lane = projection.get("development_lane")
    results = external_evidence_cases()
    def check(name, condition, **details):
        results.append({"case": name, "pass": bool(condition), **details})
    markers = {
        "res://tests/v076_deck_lifecycle_presentation_test.gd": "V076_DECK_LIFECYCLE_PRESENTATION_TEST|status=PASS|passed=74|total=74|failures=[]",
        "res://tests/v076_deterministic_kernel_test.gd": "V076_DETERMINISTIC_KERNEL_TEST|PASS|77/77|V076_DETERMINISTIC_REPLAY_COUNT=2000|V076_STATE_HASH_MISMATCH_COUNT=0",
        "res://tests/v076_public_action_arrangement_privacy_test.gd": "V076_PUBLIC_ACTION_ARRANGEMENT_PRIVACY_TEST|status=PASS|checks=8",
        "res://tests/v075_combat_public_private_projection_test.gd": "V075_COMBAT_PUBLIC_PRIVATE_PROJECTION_TEST|status=PASS|passed=70|total=70|failures=[]",
    }
    markers["res://tests/v076_commercial_shell_reachability_test.gd"] = "V076_COMMERCIAL_SHELL_REACHABILITY_TEST|status=PASS|passed=32|total=32|failures=[]"
    for target, marker in markers.items():
        check("actual_format_" + Path(target).stem, c.slice_marker(target, marker))
        check("foreign_marker_" + Path(target).stem, not c.slice_marker(target, "OTHER|status=PASS"))
        check("trailing_pass_" + Path(target).stem, not c.slice_marker(target, marker.replace("PASS", "FAIL") + "\nOTHER|status=PASS"))
        check("duplicate_marker_" + Path(target).stem, not c.slice_marker(target, marker + "\n" + marker))
        check("trailing_junk_" + Path(target).stem, not c.slice_marker(target, marker + "\nnot complete"))
    # Exact catalogue contracts: no substring dispatch or unknown default.
    new_markers = {
        "res://tests/v076_kernel_world_time_test.gd": "V076_KERNEL_WORLD_TIME_TEST|status=PASS|passed=127|total=127|failures=[]",
        "res://tests/v076_dbg_maintenance_expiry_test.gd": "V076_DBG_MAINTENANCE_EXPIRY_TEST|status=PASS|passed=25|total=25|failures=[]",
        "res://tests/v076_maintenance_kernel_composition_test.gd": "V076_MAINTENANCE_KERNEL_COMPOSITION_TEST|status=PASS|passed=32|total=32|failures=[]",
        "res://tests/v076_failed_genesis_recovery_test.gd": "V076_FAILED_GENESIS_RECOVERY_TEST|status=PASS|passed=54|total=54|failures=[]",
        "res://tests/v076_military_mission_lifecycle_reducer_test.gd": "V076_MILITARY_MISSION_LIFECYCLE_REDUCER_TEST|status=PASS|checks=72|failures=0",
        "res://tests/v076_monster_l1_directional_geodesic_move_test.gd": "V076_MONSTER_L1_DIRECTIONAL_GEODESIC_MOVE_TEST|PASS|47/47",
        "res://tests/v076_shared_half_edge_partition_test.gd": "V076_SHARED_HALF_EDGE_PARTITION_TEST|PASS|90/90",
        "res://tests/v076_terminal_drain_observer_test.gd": "V076_TERMINAL_DRAIN_OBSERVER|PASS|40/40",
        "res://tests/v076_production_military_composition_test.gd": "V076_PRODUCTION_MILITARY_COMPOSITION|status=PASS|passed=138|total=138|production_scene_path=scenes/main.tscn|atomic_cutover=true|public_batch_entry_count=0|shared_sushi_track_resolution_count=0|production_green=false|human_green=false|details=[]",
        "res://tests/v076_monster_terminal_drain_observation_test.gd": "V076_MONSTER_TERMINAL_DRAIN_OBSERVATION_TEST|status=PASS|passed=43|total=43|failures=[]",
        "res://tests/v076_production_ai_privacy_test.gd": "V076_PRODUCTION_AI_PRIVACY_TEST|status=PASS|passed=78|total=78|failures=[]",
        "res://tests/v076_production_victory_audit_readiness_test.gd": "V076_PRODUCTION_VICTORY_AUDIT_READINESS_TEST|status=PASS|checks=65|failures=0|step13_readiness=true|step13_golden=false|human_executed=false|human_confirmed=false|details=[]",
    }
    check("all_eighteen_inherited_and_two_supplementary_contracts", c.SLICE_TESTS == set(markers) | set(new_markers) | {
        "res://tests/v076_commodity_loaded_viewport_test.gd", "res://tests/v075_responsive_viewport_matrix_test.gd",
        "res://tests/v076_alpha07_human_playability_readiness_test.gd"})
    for target, marker in new_markers.items():
        name, minimum, kind = c.SLICE_MARKER_CONTRACTS[target]
        check("new_valid_" + name, c.slice_marker(target, marker))
        check("new_duplicate_" + name, not c.slice_marker(target, marker + "\n" + marker))
        check("new_trailing_" + name, not c.slice_marker(target, marker + "\ntrailing"))
        check("new_wrong_name_" + name, not c.slice_marker(target, marker.replace(name, "OTHER", 1)))
        check("new_failure_" + name, not c.slice_marker(target, marker.replace("PASS", "FAIL")))
        check("new_below_minimum_" + name, not c.slice_marker(target, marker.replace(str(minimum), str(minimum - 1))))
        if kind not in {"checks", "checks_failures", "victory_readiness"}:
            check("new_count_mismatch_" + name, not c.slice_marker(target, marker.replace(str(minimum), str(minimum - 1), 1)))
        if "failures=[]" in marker or "details=[]" in marker:
            check("new_nonempty_failures_" + name, not c.slice_marker(target, marker.replace("[]", '["bad"]')))
    victory = "res://tests/v076_production_victory_audit_readiness_test.gd"
    for field, old, new in (("readiness", "step13_readiness=true", "step13_readiness=false"),
                            ("golden", "step13_golden=false", "step13_golden=true"),
                            ("human_executed", "human_executed=false", "human_executed=true"),
                            ("human_confirmed", "human_confirmed=false", "human_confirmed=true"),
                            ("failure", "failures=0", "failures=1"),
                            ("missing_details", "|details=[]", ""),
                            ("old_check_count", "checks=65", "checks=61")):
        check("victory_field_" + field, not c.slice_marker(victory, new_markers[victory].replace(old, new)))
    ai = "res://tests/v076_production_ai_privacy_test.gd"
    for passed in (45, 53):
        check("ai_old_count_" + str(passed), not c.slice_marker(ai,
              "V076_PRODUCTION_AI_PRIVACY_TEST|status=PASS|passed=" + str(passed) + "|total=53|failures=[]"))
    world = "res://tests/v076_kernel_world_time_test.gd"
    check("world_rejects_forged_old_kernel_format", not c.slice_marker(world, "V076_KERNEL_WORLD_TIME_TEST|PASS|77/77|V076_DETERMINISTIC_REPLAY_COUNT=2000|V076_STATE_HASH_MISMATCH_COUNT=0"))
    check("unknown_target_is_not_generic_seventy_pass", not c.slice_marker("res://tests/unknown_test.gd", "UNKNOWN_TEST|status=PASS|passed=70|total=70|failures=[]"))
    military = "res://tests/v076_production_military_composition_test.gd"
    for field, old, new in (("scene", "scenes/main.tscn", "scenes/fixture.tscn"),
                            ("cutover", "atomic_cutover=true", "atomic_cutover=false"),
                            ("public", "public_batch_entry_count=0", "public_batch_entry_count=1"),
                            ("shared", "shared_sushi_track_resolution_count=0", "shared_sushi_track_resolution_count=1"),
                            ("production", "production_green=false", "production_green=true"),
                            ("human", "human_green=false", "human_green=true")):
        check("military_field_" + field, not c.slice_marker(military, new_markers[military].replace(old, new)))
    deck = "res://tests/v076_deck_lifecycle_presentation_test.gd"
    kernel = "res://tests/v076_deterministic_kernel_test.gd"
    zero_successes_marker = markers[deck].replace("|passed=74|", "|passed=0|")
    check("zero_successes_fixture_changed", zero_successes_marker != markers[deck])
    check("zero_successes", not c.slice_marker(deck, zero_successes_marker))
    check("nonempty_failures", not c.slice_marker(deck, markers[deck].replace("[]", '["failed"]')))
    check("kernel_mismatch", not c.slice_marker(kernel, markers[kernel].replace("MISMATCH_COUNT=0", "MISMATCH_COUNT=1")))
    check("kernel_missing_replays", not c.slice_marker(kernel, markers[kernel].replace("COUNT=2000", "COUNT=0")))
    check("kernel_count_mismatch", not c.slice_marker(kernel, markers[kernel].replace("77/77", "0/77")))
    menu = "res://tests/v076_commercial_shell_reachability_test.gd"
    check("menu_old_31_rejected", not c.slice_marker(menu, markers[menu].replace("32", "31")))
    check("menu_zero_successes", not c.slice_marker(menu, markers[menu].replace("passed=32", "passed=0")))
    # Check the actual 20 pinned runner results. The runner metadata records
    # no native marker check; the consumer still parses each complete raw stdout.
    preflight016 = json.loads(c.read_ref(root, c.PREFLIGHT016_RUNNER_NULL_MARKER_METADATA))
    actual_marker_rows = []
    for item in preflight016["test_runs"]:
        report = json.loads(c.external_evidence(item["raw_result"]))
        stdout = c.external_evidence(item["stdout_raw"]).decode("utf-8", errors="strict")
        stderr = c.external_evidence(item["stderr_raw"])
        actual_marker_rows.append((report, stdout, stderr))
    check("preflight016_actual_20_runner_metadata_and_raw_markers",
          len(actual_marker_rows) == 20 and all(
              c.runner_marker_metadata_accepted(c.PREFLIGHT016_RUNNER_NULL_MARKER_METADATA, report)
              and c.slice_marker(report["target_path"], stdout)
              and stderr == b""
              and report["process_exit_code"] == report["runner_exit_code"] == 0
              and report["diagnostic_count"] == report["script_error_count"] == 0
              for report, stdout, stderr in actual_marker_rows))
    actual_report, actual_stdout, _ = actual_marker_rows[0]
    check("preflight016_wrong_ref_rejects_null_metadata",
          not c.runner_marker_metadata_accepted(preflight016["predecessor"], actual_report))
    for field, value in (("marker_required", True),
                         ("expected_completion_marker", "fabricated"),
                         ("marker_found", False)):
        changed = dict(actual_report, **{field: value})
        check("preflight016_wrong_" + field,
              not c.runner_marker_metadata_accepted(c.PREFLIGHT016_RUNNER_NULL_MARKER_METADATA, changed))
        missing = dict(actual_report)
        missing.pop(field)
        check("preflight016_missing_" + field,
              not c.runner_marker_metadata_accepted(c.PREFLIGHT016_RUNNER_NULL_MARKER_METADATA, missing))
    check("preflight016_bad_raw_marker_rejected",
          not c.slice_marker(actual_report["target_path"], actual_stdout + "\ntrailing junk"))
    old_metadata = dict(actual_report, marker_found=True)
    check("old_marker_found_true_path_preserved",
          c.runner_marker_metadata_accepted(lane["preflight"], old_metadata))

    review_ref = json.loads(c.read_ref(root, lane["preflight"]))["asset_scope"]["review"]
    asset_review = json.loads(c.external_evidence(review_ref))
    check("actual_asset_gate_pass", c.slice_asset_gate_pass(asset_review))
    for name, mutate in (
        ("missing_asset_run", lambda r: r.__setitem__("actual_entry_results", [])),
        ("failed_asset_exit", lambda r: r["actual_entry_results"][0].__setitem__("exit_code", 1)),
        ("boolean_asset_exit", lambda r: r["actual_entry_results"][0].__setitem__("exit_code", False)),
        ("asset_summary_only", lambda r: r["actual_entry_results"][0].__setitem__("stdout", "PASS")),
        ("asset_stdout_changed", lambda r: r["actual_entry_results"][0].__setitem__("stdout_sha256", "0"*64)),
    ):
        modified = copy.deepcopy(asset_review)
        mutate(modified)
        check(name, not c.slice_asset_gate_pass(modified))
    for name, source, replacement in (("asset_failure_hidden", '"failures": []', '"failures": ["bad"]'), ("asset_false_pass", '"status": "PASS"', '"status": "FAIL"'), ("asset_boolean_count", '"unregistered_production_asset_count": 0', '"unregistered_production_asset_count": false')):
        modified = copy.deepcopy(asset_review)
        row = modified["actual_entry_results"][0]
        row["stdout"] = row["stdout"].replace(source, replacement)
        row["stdout_sha256"] = c.digest(row["stdout"].encode("utf-8"))
        check(name, not c.slice_asset_gate_pass(modified))
    # Real entry still evaluates the full acceptance dependency chain.
    # This current finite successor intentionally preserves that selection.
    selected_ref = lane["preflight"] if lane else None
    current_proof = json.loads(c.read_ref(root, selected_ref)) if selected_ref else {}
    finite = c.successor.codex_admission(root, current_proof, selected_ref)
    expected_task = "V076_FULL_CODE_MCP_PROVENANCE_CLOSURE" if finite else c.DEVELOPMENT_TASK
    # Real entry, not a synthetic second scheduler.
    first = gate.run_gate(root)["continuation"]
    second = gate.run_gate(root)["continuation"]
    check("actual_lane_selected", bool(lane) and first["status"] == "READY" and first["selected_task_id"] == expected_task)
    check("actual_repeat_read_only", first == second and first["executed_task_count"] == 0)
    check("actual_release_still_false", first.get("historical_full_code_mcp_status") == "FAIL_UNPROVEN" and first.get("required_gate_complete") is False and first["human_green"] is False and first["production_green"] is False)
    if lane:
        original = json.loads(c.read_ref(root, lane["preflight"]))
        base = {"status":"READY", "selected_task_id":"V076_FULL_CODE_MCP_PROVENANCE_CLOSURE", "completed_task_ids":list(c.COMPLETION_CHECKS)}
        real_ref = c.read_ref
        old_asset_path = c.SLICE_EVIDENCE_ROOT / "scoped-assets-001.json"
        old_asset_ref = {"path": str(old_asset_path).replace(chr(92), "/"), "sha256": c.digest(old_asset_path.read_bytes())}
        observed_inputs = c.slice_inputs(root)
        # Obtain the actual accepted outer result before isolating it in inner negatives.
        real_outer_validator = c.successor.verify_full_code_start_lane
        real_run_chain_tool_ref = c.run_chain_tool_ref
        verified_tooling = real_outer_validator(root, lane, c.read_ref, c.external_evidence)
        def negative(name, mutate, token, isolate_full_code_scope=False):
            p, proof, result = copy.deepcopy(projection), copy.deepcopy(original), copy.deepcopy(base)
            mutate(p, proof, result)
            payload = c.canonical(proof)
            changed_ref = {"path": lane["preflight"]["path"], "sha256": c.digest(payload)}
            p["development_lane"]["preflight"] = changed_ref
            p["development_lane"]["registered_preflights"] = [changed_ref if ref["path"] == changed_ref["path"] else ref for ref in p["development_lane"]["registered_preflights"]]
            def read(project, ref):
                if ref["path"] == lane["preflight"]["path"]:
                    if c.digest(payload) != ref["sha256"]:
                        raise ValueError("FIXTURE_PREFLIGHT_HASH_MISMATCH")
                    return payload
                return real_ref(project, ref)
            def isolated_current_tool_pin(selected, ref, tooling):
                # The synthetic proof has a new hash. Isolate that one outer pin only
                # after run(False) has proved the real finite binding rejects it.
                if (selected == changed_ref and tooling == verified_tooling
                        and ref == {"path": verified_tooling["path"],
                                    "sha256": verified_tooling["sha256"]}):
                    return real_run_chain_tool_ref(lane["preflight"], ref, tooling)
                return real_run_chain_tool_ref(selected, ref, tooling)
            def run(isolate):
                outer = (patch.object(c.successor, "verify_full_code_start_lane", return_value=copy.deepcopy(verified_tooling))
                         if isolate else nullcontext())
                inner_pin = (patch.object(c, "run_chain_tool_ref", side_effect=isolated_current_tool_pin)
                             if isolate else nullcontext())
                try:
                    with patch.object(c, "read_ref", side_effect=read), patch.object(c, "slice_inputs", return_value=observed_inputs), outer as outer_mock, inner_pin:
                        try:
                            c.apply_development_lane(root, copy.deepcopy(p), copy.deepcopy(result))
                        finally:
                            if isolate:
                                outer_mock.assert_called_once()
                    return None
                except (ValueError, KeyError) as error:
                    return type(error).__name__ + ":" + str(error)
            if isolate_full_code_scope:
                # This must fail with the real finite outer pin before the inner layer is isolated.
                outer_error = run(False)
                check(name + "_fixed_scope_rejected", outer_error == "ValueError:FULL_CODE_START_LANE_SCOPE",
                      expected_error="ValueError:FULL_CODE_START_LANE_SCOPE", actual_error=outer_error,
                      evidence_kind="actual_finite_outer_binding")
            actual_error = run(isolate_full_code_scope)
            check(name, actual_error is not None and token in actual_error,
                  expected_error=token, actual_error=actual_error,
                  evidence_kind="inner_field_negative_with_verified_outer_only_isolated" if isolate_full_code_scope else "actual_unisolated_negative")
        control = copy.deepcopy(base)
        c.apply_development_lane(root, copy.deepcopy(projection), control)
        check("unmodified_current_envelope_control", control.get("selected_task_id") == expected_task)
        isolated_control = copy.deepcopy(base)
        with patch.object(c.successor, "verify_full_code_start_lane", return_value=copy.deepcopy(verified_tooling)) as outer_control_mock:
            c.apply_development_lane(root, copy.deepcopy(projection), isolated_control)
            outer_control_mock.assert_called_once()
        check("verified_outer_isolation_preserves_unmodified_control", isolated_control == control,
              evidence_kind="positive_control_for_inner_isolation")
        if finite:
            check("codex_done_tasks_not_dispatched", first["selected_task_id"] not in first["completed_task_ids"])
            check("codex_original_action_preserved", bool(first.get("action")) and first["executed_task_count"] == 0)
            negative("codex_unknown_dispatch",lambda p,q,r:q.__setitem__("dispatch_mode","READY"),"DISPATCH_AUTHORITY", isolate_full_code_scope=True)
            negative("codex_missing_dispatch_authorization",lambda p,q,r:q.pop("continuity_admission"),"DISPATCH_AUTHORITY", isolate_full_code_scope=True)
            negative("codex_wrong_successor_path",lambda p,q,r:q.__setitem__("successor_path","future.json"),"DISPATCH_AUTHORITY", isolate_full_code_scope=True)
            negative("codex_old_main_hash",lambda p,q,r:q["source_sha256"].__setitem__("scenes/main.tscn","d99b7ae769172b1a7d2d7860223fcf397c8526182b9e2983e8411663401a5c94"),"EVIDENCE_DRIFT", isolate_full_code_scope=True)
        negative("wrong_authorization", lambda p,q,r: p["development_lane"]["authorization"].__setitem__("sha256", "0"*64), "AUTHORIZATION")
        negative("wrong_development_task", lambda p,q,r: p["development_lane"].__setitem__("task_id", "V076_REQUIRED_GATE_SUCCESSOR_CLOSURE"), "AUTHORIZATION")
        negative("history_false_green", lambda p,q,r: q.__setitem__("historical_full_code_mcp_status", "PASS"), "FALSE_GREEN")
        negative("required_false_green", lambda p,q,r: q.__setitem__("required_gate_complete", True), "FALSE_GREEN")
        negative("human_false_green", lambda p,q,r: q.__setitem__("human_green", True), "FALSE_GREEN")
        negative("missing_completed_dependency", lambda p,q,r: r.__setitem__("completed_task_ids", []), "COMMON_PREREQUISITE")
        negative("history_task_laundering", lambda p,q,r: p["steps"][2].__setitem__("status", "DONE"), "ACCEPTANCE_STATE_CHANGED")
        negative("missing_source", lambda p,q,r: q["source_sha256"].pop("scripts/presentation/v076_deck_lifecycle_presentation.gd"), "SOURCE_COVERAGE", isolate_full_code_scope=True)
        negative("source_hash_drift", lambda p,q,r: q["source_sha256"].__setitem__("scripts/presentation/v076_deck_lifecycle_presentation.gd", "0"*64), "EVIDENCE_DRIFT", isolate_full_code_scope=True)
        negative("missing_main_source", lambda p,q,r: q["source_sha256"].pop("scenes/main.tscn"), "SOURCE_COVERAGE", isolate_full_code_scope=True)
        negative("missing_menu_source", lambda p,q,r: q["source_sha256"].pop("scripts/runtime/menu_lifecycle_application_flow_controller.gd"), "SOURCE_COVERAGE", isolate_full_code_scope=True)
        negative("old_asset_report", lambda p,q,r: q["asset_scope"].__setitem__("review", old_asset_ref), "EVIDENCE_DRIFT", isolate_full_code_scope=True)
        negative("missing_test", lambda p,q,r: q["test_runs"].pop(), "TEST_COVERAGE", isolate_full_code_scope=True)
        negative("duplicate_test", lambda p,q,r: q["test_runs"].__setitem__(0, q["test_runs"][1]), "TEST_IDENTITY", isolate_full_code_scope=True)
        negative("failed_raw_hash", lambda p,q,r: q["test_runs"][0]["raw_result"].__setitem__("sha256", "0"*64), "RAW_DRIFT", isolate_full_code_scope=True)
        negative("failed_stdout_hash", lambda p,q,r: q["test_runs"][0]["stdout_raw"].__setitem__("sha256", "0"*64), "RUN_CHAIN_RECORD", isolate_full_code_scope=True)
        negative("duplicate_assets", lambda p,q,r: q["asset_scope"].__setitem__("bound_paths", [q["asset_scope"]["bound_paths"][0]]*4), "ASSET_COVERAGE", isolate_full_code_scope=True)
        negative("boolean_asset_count", lambda p,q,r: q["asset_scope"].__setitem__("new_asset_count", False), "ASSET_SCOPE", isolate_full_code_scope=True)
        negative("missing_input_snapshot", lambda p,q,r: q.pop("inputs_before"), "inputs_before", isolate_full_code_scope=True)
        negative("input_snapshot_drift", lambda p,q,r: q["inputs_after"].__setitem__("sha256", "0"*64), "INPUT_CHAIN_CONFLICT", isolate_full_code_scope=True)
        check("outer_validator_restored_after_negatives", c.successor.verify_full_code_start_lane is real_outer_validator)
        check("run_chain_tool_ref_restored_after_negatives", c.run_chain_tool_ref is real_run_chain_tool_ref)
    else:
        check("lane_not_omitted_from_coverage", False)
    failures = [r["case"] for r in results if not r["pass"]]
    print(json.dumps({"status":"PASS" if not failures else "FAIL", "case_count":len(results), "failure_count":len(failures), "failures":failures, "cases":results}, indent=2))
    return bool(failures)


if __name__ == "__main__":
    import sys
    if sys.argv[1:] == ["--source015-marker-only"]:
        rows = source015_marker_only_cases()
        failures = [row["case"] for row in rows if not row["pass"]]
        print(json.dumps({"status":"FAIL" if failures else "PASS", "case_count":len(rows),
                          "failure_count":len(failures), "failures":failures, "cases":rows,
                          "scope":"EXACT_PREFLIGHT016_MARKER_AND_TOOL_REF_ONLY_NOT_FULL_CONTINUATION"}, indent=2))
        raise SystemExit(bool(failures))
    if sys.argv[1:] == ["--external-evidence-only"]:
        rows = external_evidence_cases()
        failures = [row["case"] for row in rows if not row["pass"]]
        print(json.dumps({"status":"FAIL" if failures else "PASS", "case_count":len(rows), "failure_count":len(failures), "failures":failures, "cases":rows, "scope":"EXTERNAL_EVIDENCE_READER_ONLY_NOT_FULL_CONTINUATION"}, indent=2))
        raise SystemExit(bool(failures))
    if sys.argv[1:]:
        raise SystemExit("Unknown selftest arguments")
    raise SystemExit(main())
