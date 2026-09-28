"""Focused in-memory negatives through the existing Gate --resume entry.

No fixture clones, no source writes, no Godot launch. The old 139 remain separate.
"""
from __future__ import annotations
import copy
import contextlib
import importlib.util
import io
import json
from pathlib import Path
from unittest.mock import patch

import current_work_continuation as c
import version_continuity_gate as gate


def main():
    root = gate.repo_root()
    data = gate.load_registry(root)
    # The original 50 negatives retain the legacy chain; actual Gate below uses the live authorized lane.
    for item in data["current_work_items"]:
        if item.get("work_item_id") == c.WORK_ID:
            item.get("continuation", {}).pop("development_lane", None)
    audit = gate.audit_repository(root)
    baseline_failures = gate.validate_registry(root, data, audit)
    work = lambda d: next(w for w in d["current_work_items"] if w["work_item_id"] == c.WORK_ID)
    projection = lambda d: work(d)["continuation"]
    ids = list(c.REQUIRED_DEPENDENCIES)
    spec = importlib.util.spec_from_file_location("test_views", root / "docs/product/generate_product_continuity_views.py")
    views = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(views)
    live = c.workspace_state(root, projection(data)["workspace"]["anchor_head_sha"])
    failures, results = [], []
    def expect(name, condition):
        results.append({"case": name, "pass": bool(condition)})
        if not condition:
            failures.append(name)
    # Real, unmocked default and repeated resume choices on this exact worktree.
    actual = gate.run_gate(root)
    expect("actual_default_gate_passes", actual["status"] == "PASS_STATIC")
    expect("actual_legal_pending_selected", actual["continuation"]["status"] == "READY"
           and actual["continuation"]["selected_task_id"] in {ids[1], ids[2], c.DEVELOPMENT_TASK})
    first, second = c.resolve_continuation(root, data), c.resolve_continuation(root, data)
    expect("actual_repeated_resume_no_completed_dispatch", first == second and
           first["selected_task_id"] not in first["completed_task_ids"] and first["executed_task_count"] == 0)
    baseline_views = views.rendered_views(data, root, first)
    original_read = Path.read_text
    def entry(d, state=None, stale_view=False, refs=None):
        state = copy.deepcopy(live) if state is None else state
        real_ref = c.read_ref
        def read_ref(project, ref):
            if refs and ref["path"] in refs:
                raw = refs[ref["path"]]
                if c.digest(raw) != ref["sha256"]:
                    raise ValueError("CONTINUATION_EVIDENCE_DRIFT:" + ref["path"])
                return raw
            return real_ref(project, ref)
        with patch.object(c, "workspace_state", return_value=state), patch.object(c, "read_ref", side_effect=read_ref):
            resolved = c.resolve_continuation(root, d)
            derived = baseline_views if stale_view else views.rendered_views(d, root, resolved)
            def read(path, *args, **kwargs):
                if path.parent == root / "docs/product" and path.name in derived:
                    return derived[path.name]
                return original_read(path, *args, **kwargs)
            # Preserve real resolver, full derived-view comparison, main CLI and exit code.
            # The unchanged historical validator/scanner are separately tested by 139.
            with patch.object(gate, "load_registry", return_value=d), \
                 patch.object(gate, "audit_repository", return_value=audit), \
                 patch.object(gate, "validate_registry", return_value=baseline_failures), \
                 patch.object(Path, "read_text", autospec=True, side_effect=read):
                output = io.StringIO()
                with contextlib.redirect_stdout(output):
                    code = gate.main(["--project", str(root), "--resume"])
                return code, json.loads(output.getvalue())
    def negative(name, mutate, reason, **kwargs):
        d = copy.deepcopy(data)
        mutate(d)
        code, result = entry(d, **kwargs)
        expect(name, code != 0 and result["status"] == "HOLD" and result["selected_task_id"] is None
               and any(reason in r for r in result["reasons"]))
    # Completed source repair remains DONE even if an older current cursor names it.
    d = copy.deepcopy(data)
    p = projection(d)
    p["current_task_id"], p["next_task_id"] = ids[0], ids[1]
    work(d)["next_task"] = ids[1]
    p["steps"][1]["status"] = "PENDING"
    p["steps"][1].pop("completion", None)
    code, result = entry(d)
    expect("completed_old_current_advances_to_legal_pending", code == 0 and result["selected_task_id"] == ids[1])
    code2, result2 = entry(d)
    expect("repeat_old_current_does_not_redispatch_done", code2 == 0 and result2 == result)
    negative("unknown_next", lambda d: projection(d).__setitem__("next_task_id", "GENERATION9_RERUN"), "CURRENT_OR_NEXT_UNKNOWN")
    negative("invalidated_next", lambda d: projection(d)["steps"][2].__setitem__("status", "CANCELLED"), "SUCCESSOR_INVALID" if projection(data)["steps"][1]["status"] == "PENDING" else "TASK_NOT_PENDING")
    negative("unknown_current", lambda d: projection(d).__setitem__("current_task_id", "old-unknown"), "CURRENT_OR_NEXT_UNKNOWN")
    def blocked_dep(d):
        p = projection(d)
        p["current_task_id"], p["next_task_id"] = ids[2], ids[3]
        work(d)["next_task"] = ids[3]
        p["steps"][1]["status"] = "PENDING"
        p["steps"][1].pop("completion", None)
    negative("next_dependency_not_completed", blocked_dep, "DEPENDENCY_NOT_DONE")
    negative("legacy_next_conflicts", lambda d: work(d).__setitem__("next_task", "obtain governance decision or rewrite history"), "LEGACY_NEXT_CONFLICT")
    negative("history_claimed_active", lambda d: projection(d)["historical_sources"][0].__setitem__("disposition", "ACTIVE"), "SOURCE_CONFLICT")
    negative("historical_source_changed", lambda d: projection(d)["historical_sources"][0]["evidence"].__setitem__("sha256", "0" * 64), "EVIDENCE_DRIFT")
    negative("mtime_policy_rejected", lambda d: projection(d).__setitem__("current_source_policy", "NEWEST_MTIME_WINS"), "SOURCE_POLICY_CONFLICT")
    negative("missing_projection", lambda d: work(d).pop("continuation"), "PROJECTION_MISSING")
    negative("effective_request_replaced", lambda d: projection(d).__setitem__("effective_request", projection(d)["historical_sources"][0]["evidence"]), "EFFECTIVE_REQUEST_CONFLICT")
    negative("action_prose_conflict", lambda d: projection(d)["steps"][2].__setitem__("action", "rerun Generation 9"), "ACTION_CONFLICT")
    negative("wrong_owner", lambda d: work(d).__setitem__("owner_component_id", "made-up-owner"), "OWNER_MISMATCH")
    negative("stale_authorization", lambda d: projection(d)["authorization"].__setitem__("sha256", "0" * 64), "AUTHORIZATION_SUPERSEDED")
    negative("wrong_branch", lambda d: projection(d)["workspace"].__setitem__("branch", "old-branch"), "WORKSPACE_IDENTITY_CONFLICT")
    negative("wrong_anchor_tree", lambda d: projection(d)["workspace"].__setitem__("anchor_tree_sha", "0" * 40), "ANCHOR_TREE_MISMATCH")
    negative("missing_untracked_bound_file", lambda d: projection(d)["workspace"]["bound_files"].pop("tools/v076/v076_batch013_dispatch_delta.py"), "UNREVIEWED_WORKTREE_DELTA")
    negative("wrong_live_file_hash", lambda d: projection(d)["workspace"]["bound_files"].__setitem__("tools/v076/v076_batch013_dispatch_delta.py", "0" * 64), "EVIDENCE_DRIFT")
    negative("uid_inventory_changed", lambda d: projection(d)["workspace"].__setitem__("uid_inventory_sha256", "0" * 64), "UNTRACKED_UID_DRIFT")
    changed = copy.deepcopy(live)
    changed["delta_paths"].append("scripts/unreviewed.gd")
    negative("same_head_new_uncommitted_path", lambda d: None, "UNREVIEWED_WORKTREE_DELTA", state=changed)
    negative("duplicate_task", lambda d: projection(d)["steps"].append(copy.deepcopy(projection(d)["steps"][0])), "TASK_ID_OR_STATUS")
    negative("removed_task", lambda d: projection(d)["steps"].pop(), "TASK_SET_INCOMPLETE")
    negative("dependency_removed", lambda d: projection(d)["steps"][2].__setitem__("dependencies", []), "UNAPPROVED_TASK_OR_DEPENDENCIES")
    negative("dependency_cycle", lambda d: projection(d)["steps"][1].__setitem__("dependencies", [ids[1]]), "UNAPPROVED_TASK_OR_DEPENDENCIES")
    negative("done_without_evidence", lambda d: projection(d)["steps"][0].pop("completion"), "completion")
    negative("done_evidence_drift", lambda d: projection(d)["steps"][0]["completion"].__setitem__("sha256", "0" * 64), "EVIDENCE_DRIFT")
    negative("done_marked_pending_but_completion_present", lambda d: projection(d)["steps"][0].__setitem__("status", "PENDING"), "COMPLETION_STATUS_CONFLICT")
    negative("blocked_selected", lambda d: projection(d)["steps"][1 if projection(d)["steps"][1]["status"] == "PENDING" else 2]["blocking_items"].append("needs review"), "TASK_BLOCKED")
    negative("stale_generated_view_even_with_marker", lambda d: work(d).__setitem__("status", "IN_PROGRESS"), "GENERATED_VIEW_STALE", stale_view=True)
    # Change a field actually displayed by the inherited historical table.
    negative("stale_view_of_current_status", lambda d: work(d).__setitem__("priority", "P1"), "GENERATED_VIEW_STALE", stale_view=True)
    d = copy.deepcopy(data)
    ref = projection(d)["steps"][0]["completion"]
    receipt = json.loads(c.read_ref(root, ref))
    receipt["checks"][0]["exit_code"] = 1
    raw = c.canonical(receipt)
    ref["sha256"] = c.digest(raw)
    projection(d)["workspace"]["bound_files"][ref["path"]] = ref["sha256"]
    code, result = entry(d, refs={ref["path"]: raw})
    expect("completion_receipt_failed_check", code != 0 and any("COMPLETION_CHECK_FAILED" in r for r in result["reasons"]))
    def successor(d, next_id):
        projection(d)["next_task_id"] = next_id
        work(d)["next_task"] = next_id
    negative("next_self_reference", lambda d: successor(d, projection(d)["current_task_id"]), "NEXT_NOT_DIRECT_SUCCESSOR")
    negative("next_skips_required_steps", lambda d: successor(d, ids[-1]), "NEXT_NOT_DIRECT_SUCCESSOR")
    negative("early_complete_with_unfinished_steps", lambda d: successor(d, None), "NEXT_NOT_DIRECT_SUCCESSOR")
    negative("historical_source_removed", lambda d: projection(d)["historical_sources"].pop(), "HISTORICAL_SOURCE_SET_CONFLICT")
    negative("historical_projection_removed", lambda d: work(d).pop("historical_projection"), "historical_projection")
    negative("historical_projection_rewritten", lambda d: work(d)["historical_projection"]["value"].__setitem__("next_task", "rewritten"), "HISTORICAL_PROJECTION_CHANGED")
    negative("historical_milestone_rewritten", lambda d: d["commercial_presentation_milestone"]["historical_snapshot"]["value"].__setitem__("status", "GREEN"), "HISTORICAL_MILESTONE_CHANGED")
    detached = copy.deepcopy(live)
    detached.update(branch="", uid_inventory_sha256=c.digest(c.canonical({})), clean_detached_checkout=True)
    code, result = entry(copy.deepcopy(data), state=detached)
    expect("clean_detached_ci_does_not_require_local_uid_files", code == 0 and result["status"] == "READY")
    detached["clean_detached_checkout"] = False
    negative("dirty_detached_uid_loss_rejected", lambda d: None, "UNTRACKED_UID_DRIFT", state=detached)
    d = copy.deepcopy(data)
    ref = projection(d)["steps"][0]["completion"]
    receipt = json.loads(c.read_ref(root, ref))
    receipt["checks"][0]["stdout"] += '\n{"status":"FAIL","failure_count":1}'
    raw = c.canonical(receipt)
    ref["sha256"] = c.digest(raw)
    projection(d)["workspace"]["bound_files"][ref["path"]] = ref["sha256"]
    code, result = entry(d, refs={ref["path"]: raw})
    expect("completion_trailing_fail_rejected", code != 0 and any("COMPLETION_TRAILING_OUTPUT" in r for r in result["reasons"]))

    for label, mutate_report in (
        ("completion_nonempty_failures_rejected", lambda r: r.__setitem__("failures", ["test failed"])),
        ("completion_boolean_failure_count_rejected", lambda r: r.__setitem__("failure_count", False)),
    ):
        d = copy.deepcopy(data)
        ref = projection(d)["steps"][0]["completion"]
        receipt = json.loads(c.read_ref(root, ref))
        output = receipt["checks"][0]["stdout"]
        parsed, end = json.JSONDecoder().raw_decode(output.lstrip())
        mutate_report(parsed)
        receipt["checks"][0]["stdout"] = json.dumps(parsed) + output.lstrip()[end:]
        raw = c.canonical(receipt)
        ref["sha256"] = c.digest(raw)
        projection(d)["workspace"]["bound_files"][ref["path"]] = ref["sha256"]
        code, result = entry(d, refs={ref["path"]: raw})
        expect(label, code != 0 and any("COMPLETION_CHECK_UNPROVEN" in r for r in result["reasons"]))

    # Historical unrelated status prose is retained but never selected.
    d = copy.deepcopy(data)
    d["current_work_items"][0]["next_task"] = "historical wording only"
    code, result = entry(d)
    expect("explicit_historical_rows_not_dispatchable", code == 0 and result["selected_task_id"] == first["selected_task_id"])
    # Real workspace validator rejects a non-commit without any subprocess fixtures.
    try:
        c.workspace_state(root, "not-a-commit")
        rejected = False
    except ValueError:
        rejected = True
    expect("actual_invalid_anchor_rejected", rejected)
    expect("no_game_or_task_executed", first["executed_task_count"] == 0 and first["read_only"] is True)
    report = {"status": "PASS" if not failures else "FAIL", "case_count": len(results),
              "failure_count": len(failures), "failures": failures, "cases": results,
              "fixture_scope": "actual Gate CLI with isolated historical validation; plus unmocked live default selection"}
    print(json.dumps(report, ensure_ascii=True, indent=2))
    return bool(failures)


if __name__ == "__main__":
    raise SystemExit(main())
