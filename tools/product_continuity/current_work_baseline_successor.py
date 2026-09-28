"""Finite baseline/source successor checks for the existing M1 projection.

No scheduler, release authority, historical provenance promotion or task reset.
Callers still validate the selected leaf's live inputs, raw tests and assets.
"""
from __future__ import annotations
import json
import math
from datetime import datetime
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "v076"))
import v076_full_code_mcp_provenance as provenance

GRAPH_ROOT = {"path": "reports/reuse/full_convergence/generation10/commercial_slice_development_preflight_001.json", "sha256": "67d9f9dcaa96114da742d589d37e373315025a122b79d760730496344876cfd9"}
DELTA_ANCHOR = {"path": "reports/reuse/full_convergence/generation10/commercial_slice_development_preflight_002.json", "sha256": "fdc2a5bd501a1f3470bf052cc8ca47a23124161f5c45221e23c1fc643e34efdd"}
COMPLETION_ANCHOR = {"path": "reports/reuse/full_convergence/generation10/continuity_task_projection_completion_004.json", "sha256": "61e0af58f95f7a92a882cc3e0ee86825d67a60d6e4af3764e0ebb4a7444f5e81"}
PROJECT_IDENTITY = "17151af3e3831ae9"


def ref_key(ref):
    if not isinstance(ref, dict) or set(ref) != {"path", "sha256"}:
        raise ValueError("PREFLIGHT_REFERENCE_SCHEMA")
    path, sha = ref["path"], ref["sha256"]
    if (not isinstance(path, str) or not path or not isinstance(sha, str)
            or not re.fullmatch(r"[0-9a-f]{64}", sha)):
        raise ValueError("PREFLIGHT_REFERENCE_IDENTITY")
    return path, sha


def validate_linear_preflight_chain(nodes, selected_ref, anchor_ref):
    """Already byte-verified (reference,payload) pairs; input order is irrelevant."""
    if not isinstance(nodes, list) or not nodes:
        raise ValueError("PREFLIGHT_NODES_MISSING")
    root, selected = ref_key(anchor_ref), ref_key(selected_ref)
    records, seen_paths = {}, set()
    for node in nodes:
        if not isinstance(node, (tuple, list)) or len(node) != 2:
            raise ValueError("PREFLIGHT_NODE_SCHEMA")
        ref, payload = node
        key = ref_key(ref)
        if not isinstance(payload, dict):
            raise ValueError("PREFLIGHT_PAYLOAD_SCHEMA")
        if key[0] in seen_paths:
            raise ValueError("PREFLIGHT_DUPLICATE_PATH")
        seen_paths.add(key[0])
        records[key] = payload
    if root not in records or selected not in records:
        raise ValueError("PREFLIGHT_ROOT_OR_SELECTED_REFERENCE_MISSING")
    children = {key: [] for key in records}
    for key, payload in records.items():
        predecessor = payload.get("predecessor")
        if key == root:
            if predecessor is not None:
                raise ValueError("PREFLIGHT_FIXED_ROOT_HAS_PARENT")
            continue
        if predecessor is None:
            raise ValueError("PREFLIGHT_ADDITIONAL_ROOT")
        parent = ref_key(predecessor)
        if parent not in records:
            raise ValueError("PREFLIGHT_PREDECESSOR_REFERENCE_MISSING")
        children[parent].append(key)
        if len(children[parent]) > 1:
            raise ValueError("PREFLIGHT_FORK")
    ordered, visited, cursor = [], set(), root
    while cursor is not None:
        if cursor in visited:
            raise ValueError("PREFLIGHT_CYCLE")
        visited.add(cursor)
        ordered.append(cursor)
        cursor = children[cursor][0] if children[cursor] else None
    if len(visited) != len(records):
        raise ValueError("PREFLIGHT_CYCLE_OR_DISCONNECTED")
    if ordered[-1] != selected:
        raise ValueError("PREFLIGHT_SELECTED_NOT_UNIQUE_LEAF")
    return tuple({"path": path, "sha256": sha} for path, sha in ordered)


def input_rows(snapshot):
    """Canonical full input list, not a caller-selected set of changed scripts."""
    rows = snapshot.get("files") if isinstance(snapshot, dict) else None
    if not isinstance(rows, list) or not rows:
        raise ValueError("SUCCESSOR_INPUTS_MISSING")
    by_path = {}
    for row in rows:
        if not isinstance(row, dict) or set(row) != {"path", "sha256", "size_bytes"}:
            raise ValueError("SUCCESSOR_INPUT_ROW_SCHEMA")
        path = row["path"]
        ref_key({"path": path, "sha256": row["sha256"]})
        if (path.startswith("/") or ":" in path or "\\" in path
                or any(part in {"", ".", ".."} for part in path.split("/"))):
            raise ValueError("SUCCESSOR_INPUT_NONCANONICAL_PATH")
        if path in by_path or type(row["size_bytes"]) is not int or row["size_bytes"] < 0:
            raise ValueError("SUCCESSOR_INPUT_DUPLICATE_OR_SIZE")
        by_path[path] = row
    if [row["path"] for row in rows] != sorted(by_path):
        raise ValueError("SUCCESSOR_INPUT_ORDER")
    if provenance.sha(provenance.canonical(rows)) != snapshot.get("files_sha256"):
        raise ValueError("SUCCESSOR_INPUT_SET_HASH")
    return by_path


def actual_input_delta(parent_snapshot, child_snapshot):
    before, after = input_rows(parent_snapshot), input_rows(child_snapshot)
    return [{"path": path, "change": "A" if path not in before else "D" if path not in after else "M",
             "before": before.get(path), "after": after.get(path)}
            for path in sorted(set(before) | set(after)) if before.get(path) != after.get(path)]


def verify_indexed_source_chains(project_root, source_specs, index, first_id, last_id,
                                 read_external, trace_validator=None, operation_validator=None):
    """Bind a complete indexed interval, actual project identity and content chain.

    read_external must enforce caller-pinned hashes and the evidence boundary.
    Unknown transport can only use the caller's separately verified real tool
    trace; this result never grants full-code or historical provenance PASS.
    """
    if (type(first_id) is not int or type(last_id) is not int or first_id <= 0
            or last_id < first_id or last_id-first_id > 10000):
        raise ValueError("SOURCE_CHAIN_INTERVAL")
    rows = index.get("records") if isinstance(index, dict) else None
    if not isinstance(rows, list) or not rows:
        raise ValueError("SOURCE_CHAIN_RECORDS_MISSING")
    by_id = {}
    for row in rows:
        oid = row.get("id") if isinstance(row, dict) else None
        if type(oid) is not int or oid <= 0 or oid in by_id:
            raise ValueError("SOURCE_CHAIN_RECORD_IDENTITY")
        by_id[oid] = row
    if any(i not in by_id for i in range(first_id, last_id + 1)):
        raise ValueError("SOURCE_CHAIN_UNINDEXED_OPERATION")
    if not isinstance(source_specs, list) or not source_specs:
        raise ValueError("SOURCE_CHAIN_SCOPE_MISSING")
    specs = {}
    for spec in source_specs:
        if (not isinstance(spec, dict) or set(spec) != {"path", "before_sha256", "sha256"}
                or not isinstance(spec["path"], str) or spec["path"] in specs):
            raise ValueError("SOURCE_CHAIN_SCOPE_IDENTITY")
        ref_key({"path": spec["path"], "sha256": spec["sha256"]})
        specs[spec["path"]] = spec
    operations = {path: [] for path in specs}
    unknown_transport, project_seen = [], False
    permitted_observations = {"get_project_info", "read_file", "validate_script", "get_play_state"}
    for oid in sorted(by_id):
        if oid > last_id:
            break
        row = by_id[oid]
        # Outside the interval, only use a fully bound project identity observation.
        if oid < first_id and row.get("tool") != "get_project_info":
            continue
        request = provenance.strict_json(read_external({k: row["request"][k] for k in ("path", "sha256")}))
        response = provenance.strict_json(read_external({k: row["response"][k] for k in ("path", "sha256")}))
        method = request.get("method")
        if request.get("id") != oid or method not in {"tools/call", "tools/list"}:
            raise ValueError("SOURCE_CHAIN_RAW_IDENTITY")
        if row.get("method", "tools/call") != method:
            raise ValueError("SOURCE_CHAIN_METHOD_IDENTITY")
        name = request["params"].get("name") if method == "tools/call" else None
        if row.get("tool") != name:
            raise ValueError("SOURCE_CHAIN_TOOL_IDENTITY")
        raw_error = response.get("result", {}).get("isError", False)
        if "is_error" in row and (type(row["is_error"]) is not bool or row["is_error"] != raw_error):
            raise ValueError("SOURCE_CHAIN_ERROR_IDENTITY")
        if oid >= first_id and name != "get_project_info" and not project_seen:
            raise ValueError("SOURCE_CHAIN_PROJECT_NOT_OBSERVED_BEFORE_OPERATION")
        if operation_validator is not None and operation_validator(row, request, response):
            continue
        if method != "tools/call":
            raise ValueError("SOURCE_CHAIN_UNREVIEWED_EXECUTION")
        status = row.get("transport_http_observed")
        if status is None:
            data = provenance.rpc_body(request, response)
            if trace_validator is None:
                raise ValueError("SOURCE_CHAIN_REAL_TRACE_REQUIRED")
            if trace_validator(row, request, response) is not True:
                raise ValueError("SOURCE_CHAIN_REAL_TRACE_FAILED")
            unknown_transport.append(oid)
        else:
            data = provenance.rpc_pair(request, response, status)
        if name == "get_project_info":
            if (Path(data.get("project_root", "")).resolve() != project_root.resolve()
                    or data.get("project_identity") != PROJECT_IDENTITY):
                raise ValueError("SOURCE_CHAIN_PROJECT_IDENTITY")
            project_seen = True
        if oid < first_id:
            continue
        if not project_seen:
            raise ValueError("SOURCE_CHAIN_PROJECT_NOT_OBSERVED_BEFORE_OPERATION")
        args = request["params"]["arguments"]
        if name == "validate_script" and (set(args) != {"path"}
                or not isinstance(args["path"], str) or not args["path"].endswith(".gd")):
            raise ValueError("SOURCE_CHAIN_UNREVIEWED_VALIDATION_EXECUTION")
        resource = args.get("path", "")
        path = resource.removeprefix("res://") if isinstance(resource, str) else ""
        if name in {"write_file", "patch_script"}:
            if resource != "res://" + path or path not in specs:
                # Every interleaved write must belong to the reviewed source set.
                raise ValueError("SOURCE_CHAIN_UNREVIEWED_MUTATION")
        elif name not in permitted_observations:
            raise ValueError("SOURCE_CHAIN_UNREVIEWED_EXECUTION")
        if path in specs and name in {"read_file", "write_file", "patch_script"}:
            operations[path].append({"request": request, "response": response})
    if not project_seen:
        raise ValueError("SOURCE_CHAIN_PROJECT_NOT_OBSERVED")
    results = {}
    for path, spec in specs.items():
        result = provenance.verify_current_body_chain(path, spec["before_sha256"], operations[path])
        if result["sha256"] != spec["sha256"]:
            raise ValueError("SOURCE_CHAIN_CURRENT_CONTENT_MISMATCH")
        results[path] = result
    if operation_validator is not None:
        operation_validator.finish()
    return {"sources": results, "unknown_transport_ids": unknown_transport,
            "status": "INDEXED_CURRENT_CONTENT_CHAINS_VERIFIED_NOT_HISTORICAL_PROVENANCE"}


# A finite, independently reviewed runtime-operation profile. It classifies
# retained evidence, not historical authorship, successful gameplay or release.
OP_SPECIAL_TOOLS = {"enter_play_mode", "play_main_scene", "exit_play_mode",
    "get_console_logs", "get_runtime_bridge_status", "get_scene_tree",
    "query_runtime_node", "send_runtime_input", "capture_runtime_view", "get_performance_snapshot"}
OP_SOURCE_PATHS = {"addons/funplay_mcp/core/funplay_core_tools.gd",
    "addons/funplay_mcp/core/funplay_tool_registry.gd",
    "addons/funplay_mcp/runtime/funplay_mcp_runtime_bridge.gd",
    "tools/product_continuity/current_work_baseline_successor.py",
    "tools/v076/v076_full_code_mcp_provenance.py"}
# These four immutable failures were reviewed at the server's pre-effect
# rejection branches. No generic failed-call exemption is provided.
OP_FROZEN_FAILURES = {
    ("055debda5d42035603df0c7373545a086476db74b66c261aeabe22ad6352675d", "31223ddebd22c93bcadf1cce3d220c2556ec52afc6eee7df9462bce2e593db20"): "REJECTED_PLAY_BEFORE_START",
    ("a3fb7b0cf8eb86a732df745eb5f0c2ac44cbcb16d1a5c9d9609aee88a60d02d5", "3f04b550bef89342738833907e3b1cfa710d37a304c48f7bb4b5f42ee1f7cf11"): "REJECTED_QUERY_BEFORE_PUBLICATION",
    ("22f263c701e2f404b0ad536da56894e6ada6d973b2096e262abe7848f3527d19", "1a8ed39da7a5be2ce001779b4fb315b886704b2624f7e50000ff61311724b230"): "REJECTED_CAPTURE_BEFORE_IMAGE_WRITE",
    ("d1fb184d9323fe7d209a8a6495e221206d97e48d2c1682dd2fab4f6c5146c076", "becedd18780f7d73e4a6915da852aa979828571a2718dc0d6fc594f7705433c0"): "REJECTED_SINGLE_MOUSE_BEFORE_INPUT",
}


# One retained failed read was rejected by file_exists before FileAccess.open.
# No general read_file failure or observation exemption is introduced.
OP_EXACT_READ_FAILURE_PAIR = (
    "2e79e536534d5b678f5a625649230a028fad0a7522564b84a2097c7d04605f01",
    "b46feefd1cabf840cf325d1d7113362c97039b69c525e599ff865046d946a3ab",
)


def is_reviewed_profile_operation(row):
    if row.get("tool") in OP_SPECIAL_TOOLS or row.get("method") == "tools/list":
        return True
    request_ref, response_ref = row.get("request"), row.get("response")
    return (row.get("method", "tools/call") == "tools/call"
        and row.get("tool") == "read_file" and row.get("is_error") is True
        and isinstance(request_ref, dict) and isinstance(response_ref, dict)
        and (request_ref.get("sha256"), response_ref.get("sha256")) == OP_EXACT_READ_FAILURE_PAIR)


def _op_need(value, reason):
    if not value:
        raise ValueError("SOURCE_OPERATION_" + reason)


def classify_profile_operation(row, request, response, scenes):
    """Only called after raw hashes/metadata and exact independent scope bind."""
    _op_need(type(row.get("transport_http_observed")) is int
        and row["transport_http_observed"] == 200, "TRANSPORT")
    _op_need(request.get("jsonrpc") == response.get("jsonrpc") == "2.0"
        and type(request.get("id")) is int and request["id"] == row["id"]
        and provenance.wire_integer(response.get("id")) and response["id"] == row["id"]
        and "error" not in response and isinstance(response.get("result"), dict), "ENVELOPE")
    method = request.get("method")
    _op_need(row.get("method", "tools/call") == method, "METHOD_CONFLICT")
    result = response["result"]
    is_error = result.get("isError", False)
    _op_need(type(is_error) is bool and type(row.get("is_error", is_error)) is bool
        and row.get("is_error", is_error) == is_error, "ERROR_CONFLICT")
    if method == "tools/list":
        _op_need(row.get("tool") is None and request.get("params") == {}
            and set(result) == {"tools"} and isinstance(result["tools"], list)
            and result["tools"] and all(isinstance(t, dict) and isinstance(t.get("name"), str)
                and t["name"] and isinstance(t.get("inputSchema"), dict) for t in result["tools"])
            and len({t["name"] for t in result["tools"]}) == len(result["tools"]), "CATALOG")
        return "TOOL_CATALOG_OBSERVED"
    _op_need(method == "tools/call" and isinstance(request.get("params"), dict), "METHOD")
    name, args = request["params"].get("name"), request["params"].get("arguments")
    _op_need(is_reviewed_profile_operation(row) and row.get("tool") == name
        and isinstance(args, dict), "TOOL")
    if name == "read_file":
        requested = "res://res://reports/reuse/full_convergence/generation10/commercial_slice_public_arrangement_mini_readability_scope_001.json"
        error = "File not found: res://res:/reports/reuse/full_convergence/generation10/commercial_slice_public_arrangement_mini_readability_scope_001.json"
        _op_need(is_error is True and request["id"] == 2735
            and args == {"path": requested, "max_chars": 2000000}
            and result == {"content": [{"type": "text", "text": "Error: " + error}],
                "isError": True, "structuredContent": {"code": "TOOL_ERROR",
                    "error": error, "success": False}}, "EXACT_READ_FAILURE_RESULT")
        return "REJECTED_READ_NOT_FOUND_BEFORE_OPEN"
    if is_error:
        outcome = OP_FROZEN_FAILURES.get((row["request"]["sha256"], row["response"]["sha256"]))
        _op_need(outcome is not None, "UNREVIEWED_FAILURE")
        return outcome
    if name in {"enter_play_mode", "play_main_scene", "exit_play_mode"}:
        _op_need("structuredContent" not in result, "TEXT_RESULT_CONFLICT")
        expected = {"play_main_scene": "Started the main scene.", "exit_play_mode": "Stopped the running scene.",
                    "enter_play_mode": "Entered play mode using 'custom' scene selection."}
        _op_need(result.get("content") == [{"type": "text", "text": expected[name]}], "PLAY_STOP_TEXT")
        if name == "enter_play_mode":
            _op_need(set(args) == {"mode", "scene_path"} and args["mode"] == "custom"
                and args["scene_path"] in scenes, "SCENE_SCOPE")
        else:
            _op_need(args == {} and (name != "play_main_scene" or "res://scenes/main.tscn" in scenes), "MAIN_SCOPE")
        return "RUNTIME_STOPPED" if name == "exit_play_mode" else "RUNTIME_STARTED"
    if name == "get_performance_snapshot":
        # This reads the EDITOR Engine and edited scene, never the game process FPS.
        _op_need(args == {}, "PERFORMANCE_ARGUMENTS")
        content = result.get("content")
        _op_need(set(result) == {"content", "isError", "structuredContent"}
            and result["isError"] is False and isinstance(content, list) and len(content) == 1
            and isinstance(content[0], dict) and set(content[0]) == {"type", "text"}
            and content[0]["type"] == "text" and isinstance(content[0]["text"], str),
            "PERFORMANCE_RESULT")
        data = provenance.rpc_pair(request, response, row["transport_http_observed"])
        _op_need(set(data) == {"is_playing_scene", "frames_per_second", "time_scale",
                "open_scene_count", "edited_scene", "scene_node_count",
                "viewport_2d_size", "viewport_3d_size"}, "PERFORMANCE_RESULT")
        edited = data.get("edited_scene")
        _op_need(isinstance(edited, dict)
            and set(edited) == {"id", "instance_id", "name", "path", "scene_file_path", "type"}
            and all(isinstance(edited.get(key), str) and edited[key]
                and edited[key] == edited[key].strip()
                for key in ("id", "name", "path", "scene_file_path", "type"))
            and provenance.wire_integer(edited.get("instance_id"))
            and edited["instance_id"] > 0
            and edited["id"] == str(int(edited["instance_id"]))
            and edited["name"] == "Main" and edited["type"] == "Control"
            and edited["scene_file_path"] == "res://scenes/main.tscn"
            and edited["scene_file_path"] in scenes
            and re.fullmatch(r"/root/@EditorNode@[0-9]+(?:/[^/]+)*/Main", edited["path"])
            and all(part not in {"", ".", ".."} for part in edited["path"].split("/")[1:]),
            "PERFORMANCE_SCENE")
        _op_need(type(data.get("is_playing_scene")) is bool
            and all(provenance.wire_integer(data.get(key)) and data[key] >= minimum
                for key, minimum in (("frames_per_second", 0), ("open_scene_count", 1),
                    ("scene_node_count", 1))), "PERFORMANCE_COUNTERS")
        _op_need(type(data.get("time_scale")) in {int, float}
            and math.isfinite(data["time_scale"]) and data["time_scale"] >= 0,
            "PERFORMANCE_METRICS")
        for key in ("viewport_2d_size", "viewport_3d_size"):
            size = data.get(key)
            _op_need(isinstance(size, dict) and set(size) == {"x", "y"}
                and all(type(v) in {int, float} and math.isfinite(v) and v >= 0
                    for v in size.values()), "PERFORMANCE_VIEWPORT")
        return "EDITOR_PERFORMANCE_SNAPSHOT_OBSERVED"
    drag_input = name == "send_runtime_input" and args.get("type") == "mouse_drag"
    if drag_input:
        content = result.get("content")
        _op_need(set(result) == {"content", "isError", "structuredContent"}
            and result["isError"] is False and isinstance(content, list) and len(content) == 1
            and isinstance(content[0], dict) and set(content[0]) == {"type", "text"}
            and content[0]["type"] == "text" and isinstance(content[0]["text"], str),
            "DRAG_MCP_SHAPE")
    data = provenance.rpc_pair(request, response, row["transport_http_observed"])
    if drag_input:
        _op_need(set(data) == {"command", "command_id", "elapsed_msec", "error",
                "response", "result", "success"}
            and isinstance(data.get("response"), dict)
            and set(data["response"]) == {"command", "elapsed_msec", "id", "result",
                "success", "timestamp"}, "DRAG_BRIDGE_SHAPE")
    if name in {"get_console_logs", "get_runtime_bridge_status", "get_scene_tree"}:
        allowed = {"get_console_logs": {"max_lines", "include_rotated", "severity", "filter"},
                   "get_runtime_bridge_status": set(), "get_scene_tree": {"max_depth"}}
        _op_need(set(args) <= allowed[name], "OBSERVATION_ARGUMENTS")
        if name == "get_console_logs":
            _op_need(type(args.get("max_lines", 200)) is int and 1 <= args.get("max_lines", 200) <= 4000
                and type(args.get("include_rotated", True)) is bool
                and args.get("severity", "all") in {"all", "info", "warning", "error"}
                and isinstance(args.get("filter", ""), str), "LOG_ARGUMENTS")
        elif name == "get_scene_tree":
            _op_need(type(args.get("max_depth", 4)) is int and 0 <= args.get("max_depth", 4) <= 32, "SCENE_ARGUMENTS")
        if name == "get_console_logs":
            _op_need(isinstance(data.get("lines"), list) and all(isinstance(x, str) for x in data["lines"])
                and provenance.wire_integer(data.get("line_count")) and data["line_count"] == len(data["lines"])
                and isinstance(data.get("log_path"), str) and isinstance(data.get("available_logs"), list)
                and all(isinstance(x, str) for x in data["available_logs"]), "LOG_RESULT")
        elif name == "get_runtime_bridge_status":
            _op_need(isinstance(data.get("state"), dict) and data.get("script_path") == "res://addons/funplay_mcp/runtime/funplay_mcp_runtime_bridge.gd"
                and data.get("command_path") == "user://funplay_mcp_runtime_command.json", "BRIDGE_IDENTITY")
        else:
            pending = [data]
            while pending:
                node = pending.pop()
                _op_need(isinstance(node, dict) and isinstance(node.get("children"), list)
                    and all(isinstance(node.get(k), str) for k in ("id", "name", "type", "path", "scene_file_path"))
                    and provenance.wire_integer(node.get("instance_id"))
                    and ("truncated" not in node or type(node["truncated"]) is bool), "SCENE_TREE")
                pending.extend(node["children"])
        return name.upper() + "_OBSERVED"
    command = {"query_runtime_node": "query_node", "send_runtime_input": "send_input", "capture_runtime_view": "capture_view"}[name]
    inner = data.get("response", {})
    _op_need(data.get("command") == inner.get("command") == command
        and isinstance(data.get("command_id"), str) and re.fullmatch(command + r"_[0-9]+", data["command_id"])
        and inner.get("id") == data["command_id"] and data.get("success") is True and inner.get("success") is True
        and data.get("error") == "" and not inner.get("error") and isinstance(data.get("result"), dict)
        and data["result"] == inner.get("result"), "BRIDGE_CONFLICT")
    _op_need(all(type(v) in {int, float} and math.isfinite(v) and v >= 0 for v in
        (data.get("elapsed_msec"), inner.get("elapsed_msec")))
        and isinstance(inner.get("timestamp"), str) and inner["timestamp"], "BRIDGE_TIMING")
    if "timeout_msec" in args:
        _op_need(type(args["timeout_msec"]) is int and 100 <= args["timeout_msec"] <= 30000, "TIMEOUT")
    payload = data["result"]
    if name == "query_runtime_node":
        _op_need(set(args) <= {"node_path", "properties", "include_children", "max_depth", "max_nodes", "timeout_msec"}
            and isinstance(args.get("node_path", "current_scene"), str)
            and isinstance(args.get("properties", []), list) and all(isinstance(x, str) and x and x.strip() == x for x in args.get("properties", []))
            and len(set(args.get("properties", []))) == len(args.get("properties", []))
            and type(args.get("include_children", False)) is bool
            and type(args.get("max_depth", 2)) is int and 0 <= args.get("max_depth", 2) <= 32
            and type(args.get("max_nodes", 80)) is int and 1 <= args.get("max_nodes", 80) <= 1000
            and payload.get("found") is True and isinstance(payload.get("properties"), dict)
            and isinstance(payload.get("requested_properties", {}), dict)
            and set(payload.get("requested_properties", {})) == set(args.get("properties", [])), "QUERY_BINDING")
        if args.get("node_path", "current_scene") != "current_scene":
            _op_need(payload.get("path") == args["node_path"], "QUERY_PATH")
        if args.get("include_children", False):
            _op_need(isinstance(payload.get("tree"), dict) and type(payload.get("tree_truncated")) is bool
                and payload["tree"].get("path") == payload.get("path"), "QUERY_TREE")
        return "RUNTIME_NODE_QUERIED_GETTERS_AND_BRIDGE_IO"
    if name == "capture_runtime_view":
        path = args.get("save_path", "")
        _op_need(set(args) <= {"save_path", "timeout_msec", "return_data_uri"} and args.get("return_data_uri", False) is False
            and isinstance(path, str) and path.startswith("user://") and path.endswith(".png") and chr(92) not in path
            and all(part not in {"", ".", ".."} for part in path[7:].split("/"))
            and payload.get("captured") is True and payload.get("save_path") == path, "CAPTURE_SCOPE")
        size = payload.get("size")
        _op_need(isinstance(size, dict) and set(size) == {"x", "y"}
            and all(provenance.wire_integer(v) and v > 0 for v in size.values()), "CAPTURE_SIZE")
        return "RUNTIME_IMAGE_WRITTEN_USERDATA"
    if drag_input:
        def drag_position(value):
            if not isinstance(value, dict) or set(value) != {"x", "y"}:
                return False
            try:
                return all(type(v) in {int, float} and math.isfinite(v) and v >= 0
                    for v in value.values())
            except OverflowError:
                return False
        _op_need(set(args) == {"type", "from_position", "to_position", "button", "steps"}
            and args["button"] == "left" and type(args["steps"]) is int
            and 1 <= args["steps"] <= 240
            and drag_position(args["from_position"]) and drag_position(args["to_position"])
            and args["from_position"] != args["to_position"], "DRAG_INPUT_SCOPE")
        rows = payload.get("results")
        _op_need(set(payload) == {"event_count", "results"}
            and provenance.wire_integer(payload.get("event_count")) and payload["event_count"] == 1
            and isinstance(rows, list) and len(rows) == 1 and isinstance(rows[0], dict)
            and set(rows[0]) == {"success", "type", "button_index", "from_position", "to_position", "steps"}
            and rows[0]["success"] is True and rows[0]["type"] == "mouse_drag"
            and provenance.wire_integer(rows[0]["button_index"]) and rows[0]["button_index"] == 1
            and provenance.wire_integer(rows[0]["steps"]) and rows[0]["steps"] == args["steps"]
            and drag_position(rows[0]["from_position"]) and drag_position(rows[0]["to_position"])
            and rows[0]["from_position"] == args["from_position"]
            and rows[0]["to_position"] == args["to_position"], "DRAG_INPUT_RESULT")
        # Bridge submission only: not drop acceptance, elapsed frames, FPS, or human proof.
        return "RUNTIME_SINGLE_POINTER_DRAG_INPUT_SENT"
    _op_need(set(args) == {"type", "position", "button", "mode"} and args.get("type") == "mouse_button"
        and args.get("button") == "left" and args.get("mode") == "tap"
        and isinstance(args.get("position"), dict) and set(args["position"]) == {"x", "y"}
        and all(type(v) in {int, float} and math.isfinite(v) and v >= 0 for v in args["position"].values()), "INPUT_SCOPE")
    rows = payload.get("results")
    _op_need(provenance.wire_integer(payload.get("event_count")) and payload["event_count"] == 1
        and isinstance(rows, list) and len(rows) == 1 and isinstance(rows[0], dict)
        and rows[0].get("success") is True and rows[0].get("type") == "mouse_button"
        and rows[0].get("mode") == "tap" and provenance.wire_integer(rows[0].get("button_index")) and rows[0]["button_index"] == 1
        and rows[0].get("position") == args["position"], "INPUT_RESULT")
    return "RUNTIME_SINGLE_POINTER_INPUT_SENT"


def reviewed_operation_validator(root, document, index, read_external, check_live):
    profile_ref, review_ref = document["operation_profile"], document["operation_review"]
    profile, review = [provenance.strict_json(read_external(ref)) for ref in (profile_ref, review_ref)]
    bindings = {"index": document["index"], "first_id": document["first_id"], "last_id": document["last_id"],
                "project_root": root.resolve().as_posix(), "project_identity": PROJECT_IDENTITY}
    _op_need(all(profile.get(k) == v for k, v in bindings.items()), "PROFILE_SCOPE")
    for payload in (profile, review):
        _op_need(payload.get("historical_full_code_mcp_status") == "FAIL_UNPROVEN"
            and all(payload.get(k) is False for k in ("required_gate_complete", "production_green", "human_green")), "FALSE_GREEN")
    sources = profile.get("bound_sources")
    _op_need(isinstance(sources, dict) and set(sources) == OP_SOURCE_PATHS, "SOURCE_COVERAGE")
    for path, sha in sources.items():
        ref_key({"path": path, "sha256": sha})
        if check_live:
            actual = root / path
            _op_need(actual.resolve().is_relative_to(root.resolve()) and actual.is_file()
                and provenance.sha(actual.read_bytes()) == sha, "SOURCE_DRIFT")
    scenes, evidence = profile.get("entry_scenes"), profile.get("runtime_evidence")
    _op_need(isinstance(scenes, list) and scenes and len(set(scenes)) == len(scenes)
        and set(scenes) <= {"res://scenes/main.tscn", "res://scenes/bench/V076KernelWorldTimeBench.tscn"}, "SCENES")
    _op_need(isinstance(evidence, list) and evidence and len({ref_key(r) for r in evidence}) == len(evidence), "EVIDENCE")
    for ref in evidence:
        read_external(ref)
    bindings.update({"profile": profile_ref, "bound_sources": sources, "entry_scenes": scenes, "runtime_evidence": evidence})
    _op_need(all(review.get(k) == v for k, v in bindings.items())
        and review.get("status") == "PASS_SCOPED_OPERATION_CLASSIFICATION"
        and review.get("reviewer") in {"/root/governance_history_audit", "/root/batch013_dynamic_audit"}
        and isinstance(review.get("findings_checked"), list) and review["findings_checked"]
        and review.get("unresolved_blockers") == [], "INDEPENDENT_REVIEW")
    expected = {r["id"]: r for r in index["records"] if document["first_id"] <= r["id"] <= document["last_id"]
                and is_reviewed_profile_operation(r)}
    entries = profile.get("entries")
    _op_need(isinstance(entries, list), "ENTRIES")
    by_id = {}
    for entry in entries:
        _op_need(isinstance(entry, dict) and set(entry) == {"id", "request", "response", "outcome"}
            and type(entry["id"]) is int and entry["id"] not in by_id, "ENTRY_SCHEMA")
        by_id[entry["id"]] = entry
    _op_need(set(by_id) == set(expected), "EXACT_COVERAGE")
    used = set()
    def validate(row, request, response):
        oid = row["id"]
        if oid not in expected:
            return False
        entry = by_id[oid]
        _op_need(oid not in used and entry["request"] == narrow_ref(row["request"])
            and entry["response"] == narrow_ref(row["response"]), "ENTRY_BINDING")
        _op_need(classify_profile_operation(row, request, response, set(scenes)) == entry["outcome"], "OUTCOME")
        used.add(oid)
        return True
    def finish():
        _op_need(used == set(expected), "UNCONSUMED")
    validate.finish = finish
    return validate


AFFECTED_TESTS = {
    "res://tests/v076_commodity_loaded_viewport_test.gd": 279,
    "res://tests/v075_responsive_viewport_matrix_test.gd": 144,
    "res://tests/v076_alpha07_human_playability_readiness_test.gd": 266,
}


def affected_marker(target, line):
    minimum = AFFECTED_TESTS.get(target)
    if minimum is None:
        return False
    if "responsive" in target:
        if not line.startswith("V075_RESPONSIVE_VIEWPORT_MATRIX_TEST|"):
            return False
        try:
            payload = provenance.strict_json(line.split("|", 1)[1].encode())
            return (payload.get("status") == "PASS" and payload.get("failures") == []
                    and type(payload.get("checks")) is int and payload["checks"] >= minimum
                    and type(payload.get("cases")) is int and payload["cases"] >= 7
                    and type(payload.get("green_cases")) is int and payload["green_cases"] == payload["cases"]
                    and isinstance(payload.get("rows"), list) and len(payload["rows"]) == payload["cases"]
                    and responsive_rows_complete(payload["rows"]))
        except (ValueError, IndexError, TypeError):
            return False
    name = Path(target).stem.upper()
    if "readiness" in target:
        name = name.removesuffix("_TEST")
        tail = r"production_main_scene_used=true[|]fixture_state_injection_count=0[|]human_green_claimed=false[|]direct_method_call_false_green_count=0[|]real_pointer_trace=(.+)[|]details=\[\]"
    else:
        tail = r"human_green=false[|]rows=(.+)[|]failures=\[\]"
    match = re.fullmatch(name + r"[|]status=PASS[|]passed=([0-9]+)[|]total=([0-9]+)[|]" + tail, line)
    if not match or not (int(match[1]) == int(match[2]) >= minimum):
        return False
    try:
        rows = provenance.strict_json(match[3].encode())
        return affected_rows_complete(target, rows)
    except (ValueError, TypeError, KeyError):
        return False


def selected_preflight(root, lane, read_ref):
    refs = lane.get("registered_preflights")
    if not isinstance(refs, list):
        raise ValueError("PREFLIGHT_REGISTRY_MISSING")
    nodes = [(ref, provenance.strict_json(read_ref(root, ref))) for ref in refs]
    ordered = validate_linear_preflight_chain(nodes, lane["preflight"], GRAPH_ROOT)
    if len(ordered) < 3 or ordered[1] != DELTA_ANCHOR:
        raise ValueError("PREFLIGHT_FROZEN_DELTA_ANCHOR_REQUIRED")
    # Registered records are the sole source of dispatch. No filename/mtime lookup.
    payloads = {ref_key(ref): value for ref, value in nodes}
    edges = [(payloads[ref_key(ordered[i - 1])], payloads[ref_key(ordered[i])]) for i in range(2, len(ordered))]
    return payloads[ref_key(ordered[-1])], edges


def narrow_ref(row):
    return {key: row[key] for key in ("path", "sha256")}


def verify_current_metadata(index, first_id, last_id, read_external, retained_root=None):
    for row in index["records"]:
        if not first_id <= row["id"] <= last_id and row.get("tool") != "get_project_info":
            continue
        if retained_root is not None and row == retained_root[1]:
            verify_retained_root_metadata(retained_root[0], row, read_external)
            continue
        metadata = provenance.strict_json(read_external(row["metadata"]))
        if (type(metadata.get("http_status")) is not int or metadata["http_status"] != 200
                or metadata["http_status"] != row.get("transport_http_observed")
                or metadata.get("id") != row["id"]
                or metadata.get("request_sha256") != row["request"]["sha256"]
                or metadata.get("response_sha256") != row["response"]["sha256"]
                or metadata.get("endpoint") != "http://127.0.0.1:23207/mcp"
                or not isinstance(metadata.get("started_utc"), str)
                or not isinstance(metadata.get("finished_utc"), str)
                or metadata["started_utc"] > metadata["finished_utc"]):
            raise ValueError("SOURCE_CHAIN_TRANSPORT_METADATA_CONFLICT")



# This authorization is finite: one retained Codex transcript, three PNGs,
# one preflight edge and one source-review successor. It is not asset policy.
CODEX_ADMISSION_AUTH = {"path":"reports/reuse/full_convergence/generation10/current_codex_continuity_admission_authorization_001.json","sha256":"00d0e9d42a7db890d1586d57b8b1a071e2680ec750a3d1a3ee1a7e4b7952b04e"}
CODEX_PROFILE = "CURRENT_CODEX_RETAINED_MCP_DERIVATION_V1"


def codex_authorization(root):
    raw = (root / CODEX_ADMISSION_AUTH["path"]).read_bytes()
    if provenance.sha(raw) != CODEX_ADMISSION_AUTH["sha256"]:
        raise ValueError("CODEX_ADMISSION_AUTHORIZATION_DRIFT")
    value = provenance.strict_json(raw)
    if value.get("kind") != "USER_AUTHORIZED_FINITE_CODEX_CONTINUITY_ADMISSION":
        raise ValueError("CODEX_ADMISSION_AUTHORIZATION_KIND")
    return value


def codex_admission(root, proof, selected_ref=None):
    mode, grant = proof.get("dispatch_mode"), proof.get("continuity_admission")
    if mode is None and grant is None:
        return None
    auth = codex_authorization(root)
    if (mode != "EXISTING_ACCEPTANCE_CHAIN" or grant != CODEX_ADMISSION_AUTH
            or proof.get("successor_path") != auth["preflight_path"]
            or proof.get("predecessor") != auth["preflight_predecessor"]
            or (selected_ref is not None and selected_ref["path"] != auth["preflight_path"])):
        raise ValueError("CODEX_ADMISSION_DISPATCH_AUTHORITY")
    return auth


def codex_rpc_data(request, response):
    # Funplay represents an array result as text JSON plus {items: array}.
    if (request.get("jsonrpc") != "2.0" or response.get("jsonrpc") != "2.0"
            or response.get("id") != request.get("id") or "error" in response):
        raise ValueError("CODEX_DERIVATION_RPC_ENVELOPE")
    result = response.get("result", {})
    content = result.get("content")
    if (result.get("isError") is not False or not isinstance(content, list)
            or len(content) != 1 or content[0].get("type") != "text"):
        raise ValueError("CODEX_DERIVATION_RPC_RESULT")
    parsed = provenance.strict_json(content[0]["text"].encode("utf-8"))
    expected = {"items": parsed} if isinstance(parsed, list) else parsed
    if result.get("structuredContent") != expected:
        raise ValueError("CODEX_DERIVATION_RPC_REPRESENTATION_CONFLICT")
    return expected


def verify_codex_source_document(root, document, read_external, check_live=True):
    import base64
    import binascii
    auth = codex_authorization(root)
    if (document.get("format") != CODEX_PROFILE
            or document.get("authorization") != CODEX_ADMISSION_AUTH
            or document.get("index") != auth["product_index"]
            or document.get("sources") != auth["product_sources"]
            or document.get("derived_assets") != auth["derived_assets"]
            or document.get("generated_imports") != auth["generated_imports"]
            or document.get("first_id") != 4000 or document.get("last_id") != 4256):
        raise ValueError("CODEX_DERIVATION_FINITE_SCOPE")
    index = provenance.strict_json(read_external(document["index"]))
    rows = index.get("records", [])
    if [r.get("id") for r in rows] != list(range(4000, 4257)):
        raise ValueError("CODEX_DERIVATION_COMPLETE_TRANSCRIPT")
    # Original bytes and every failed/interleaved operation remain retained.
    # This normalized view only translates existing metadata field names.
    normalized = {"records": [dict(r, transport_http_observed=r["http_status"],
        metadata=narrow_ref(r["metadata"])) for r in rows]}
    verify_current_metadata(normalized, 4000, 4256, read_external)
    pairs = {}
    for row in rows:
        request = provenance.strict_json(read_external(narrow_ref(row["request"])))
        response = provenance.strict_json(read_external(narrow_ref(row["response"])))
        if request.get("id") != row["id"] or response.get("id") != row["id"]:
            raise ValueError("CODEX_DERIVATION_RAW_IDENTITY")
        pairs[row["id"]] = (request, response)
    info = provenance.rpc_pair(*pairs[4000], 200)
    if (Path(info.get("project_root", "")).resolve() != root.resolve()
            or info.get("project_identity") != PROJECT_IDENTITY):
        raise ValueError("CODEX_DERIVATION_PROJECT_IDENTITY")
    review = provenance.strict_json(read_external(auth["product_review"]))
    if (review.get("status") != "PASS_SCOPED_CURRENT_CODEX_SOURCE_AND_NATIVE_INPUT_REVIEW"
            or review.get("source_sha256") != {s["path"]: s["sha256"] for s in document["sources"]}
            or review.get("unresolved_blockers") != []):
        raise ValueError("CODEX_DERIVATION_PRODUCT_REVIEW")
    for oid in (4154, 4166, 4192):
        if pairs[oid][0].get("params", {}).get("name") != "execute_code":
            raise ValueError("CODEX_DERIVATION_CREATOR")
        codex_rpc_data(*pairs[oid])
    derivation = provenance.strict_json(read_external(document["derived_assets"]))
    if (derivation.get("format") != CODEX_PROFILE or derivation.get("assets") != auth["assets"]
            or derivation.get("source_inputs") != auth["source_inputs"]
            or derivation.get("source_authority") != auth["source_authority"]
            or derivation.get("write_read_rounds") != [[4158, 4159], [4167, 4168], [4193, 4194]]):
        raise ValueError("CODEX_DERIVATION_SOURCE_OR_PROCESS")
    for ref in derivation["source_authority"]:
        read_external(ref)
    for ref in derivation["source_inputs"]:
        ref_key(ref)
        if (check_live and provenance.sha((root / ref["path"]).read_bytes()) != ref["sha256"]):
            raise ValueError("CODEX_DERIVATION_INPUT_HASH:" + ref["path"])
    assets = derivation["assets"]
    specs = {s["path"]: s for s in document["sources"]}
    if (len(assets) != 3 or len({a["path"] for a in assets}) != 3
            or any(specs.get(a["path"], {}).get("sha256") != a["sha256"] for a in assets)):
        raise ValueError("CODEX_DERIVATION_ASSET_COVERAGE")
    mappings = codex_rpc_data(*pairs[4154])["items"]
    if mappings != [{"asset_key": a["resource_identity"], "source": "res://" + a["model_path"],
                     "type": a["facility_type"]} for a in assets]:
        raise ValueError("CODEX_DERIVATION_RESOURCE_IDENTITY")
    # These are actual editor execute_code writes/readbacks, never text writes.
    results = {}
    for a in assets:
        history = []
        for write_id, read_id in derivation["write_read_rounds"]:
            for oid in (write_id, read_id):
                if pairs[oid][0].get("params", {}).get("name") != "execute_code":
                    raise ValueError("CODEX_DERIVATION_PROCESS_TOOL")
            saved = codex_rpc_data(*pairs[write_id])["items"]
            read = codex_rpc_data(*pairs[read_id])["items"]
            paths = ["res://" + item["path"] for item in assets]
            if ([r.get("path") for r in saved] != paths or [r.get("path") for r in read] != paths
                    or any(type(r.get("error")) not in (int, float) or r["error"] != 0 for r in saved)):
                raise ValueError("CODEX_DERIVATION_OUTPUT_SCOPE")
            encoded = next(r["base64"] for r in read if r["path"] == "res://" + a["path"])
            try:
                payload = base64.b64decode(encoded, validate=True)
            except (ValueError, binascii.Error, TypeError) as exc:
                raise ValueError("CODEX_DERIVATION_BASE64") from exc
            if (not payload.startswith(b"\x89PNG\r\n\x1a\n") or payload[12:16] != b"IHDR"
                    or int.from_bytes(payload[16:20], "big") != 640
                    or int.from_bytes(payload[20:24], "big") != 360):
                raise ValueError("CODEX_DERIVATION_PNG_FORMAT")
            history.append({"write_id": write_id, "read_id": read_id,
                            "sha256": provenance.sha(payload), "size_bytes": len(payload)})
        if history != a["write_history"] or provenance.sha(payload) != a["sha256"]:
            raise ValueError("CODEX_DERIVATION_OUTPUT_HASH")
        results[a["path"]] = {"sha256": a["sha256"], "binary_write_history": history,
                             "status": "RETAINED_EDITOR_PNG_DERIVATION_NOT_HISTORICAL_AUTHORSHIP"}
    for spec in document["sources"]:
        path = spec["path"]
        if path not in results:
            operations = [{"request": q, "response": r} for q, r in pairs.values()
                if q.get("method") == "tools/call"
                and q.get("params", {}).get("name") in {"read_file", "write_file", "patch_script"}
                and q["params"].get("arguments", {}).get("path") == "res://" + path]
            results[path] = provenance.verify_current_body_chain(path, spec["before_sha256"], operations)
        if results[path]["sha256"] != spec["sha256"]:
            raise ValueError("CODEX_DERIVATION_CURRENT_CONTENT")
        if check_live and provenance.sha((root / path).read_bytes()) != spec["sha256"]:
            raise ValueError("CODEX_DERIVATION_CURRENT_CONTENT:" + path)
    for generated in document["generated_imports"]:
        q, r = pairs[generated["read_id"]]
        data = provenance.rpc_pair(q, r, 200)
        content = provenance.complete_read_content(q["params"]["arguments"], data)
        path = generated["path"]
        if (q["params"]["name"] != "read_file" or data.get("path") != "res://" + path
                or q["params"]["arguments"].get("path") != "res://" + path
                or provenance.sha(content.encode()) != generated["sha256"]
                or 'source_file="res://' + path.removesuffix(".import") + '"' not in content
                or 'importer="texture"' not in content or 'type="CompressedTexture2D"' not in content
                or not re.search(r'uid="uid://[a-z0-9]+"', content)
                or (check_live and (root / path).read_bytes() != content.encode())):
            raise ValueError("CODEX_DERIVATION_IMPORT_METADATA")
    return {"sources": results, "status": "FINITE_CODEX_CONTENT_ONLY_NOT_FULL_CODE_OR_RELEASE"}


# One original root fetch is retained verbatim; this is not a generic URL alias.
RETAINED_ROOT_PROFILE = "FINITE_RETAINED_ROOT_FETCH_METADATA_3844_V1"


def verify_retained_root_metadata(root, row, read_external):
    from datetime import datetime
    request = provenance.strict_json(read_external(row["request"]))
    response_raw = read_external(row["response"])
    response = provenance.strict_json(response_raw)
    metadata = provenance.strict_json(read_external(row["metadata"]))
    expected_keys = {"id", "method", "tool", "http_status", "started_at_utc",
                     "completed_at_utc", "endpoint", "request_sha256",
                     "response_sha256", "response_bytes", "project_root"}
    if (set(metadata) != expected_keys or type(row.get("id")) is not int
            or row["id"] != 3844 or type(request.get("id")) is not int
            or request != {"jsonrpc": "2.0", "id": 3844, "method": "tools/call",
                           "params": {"name": "get_project_info", "arguments": {}}}
            or row.get("tool") != "get_project_info"
            or type(row.get("transport_http_observed")) is not int
            or row["transport_http_observed"] != 200
            or type(metadata.get("id")) is not int or metadata["id"] != 3844
            or metadata.get("method") != "tools/call"
            or metadata.get("tool") != "get_project_info"
            or type(metadata.get("http_status")) is not int or metadata["http_status"] != 200
            or metadata.get("request_sha256") != row["request"]["sha256"]
            or metadata.get("response_sha256") != row["response"]["sha256"]
            or type(metadata.get("response_bytes")) is not int
            or metadata["response_bytes"] != len(response_raw)
            or metadata.get("endpoint") != "http://127.0.0.1:23207/"
            or metadata.get("project_root") != root.as_posix()):
        raise ValueError("RETAINED_ROOT_METADATA_CONFLICT")
    times = [metadata.get(k) for k in ("started_at_utc", "completed_at_utc")]
    if any(not isinstance(t, str) or not re.fullmatch(
            r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z", t) for t in times):
        raise ValueError("RETAINED_ROOT_METADATA_TIME")
    try:
        parsed = [datetime.fromisoformat(t.replace("Z", "+00:00")) for t in times]
    except ValueError as exc:
        raise ValueError("RETAINED_ROOT_METADATA_TIME") from exc
    if parsed[0] > parsed[1]:
        raise ValueError("RETAINED_ROOT_METADATA_TIME")
    data = provenance.rpc_pair(request, response, 200)
    if (data.get("project_identity") != PROJECT_IDENTITY
            or data.get("project_root") != root.as_posix() + "/"):
        raise ValueError("RETAINED_ROOT_PROJECT_IDENTITY")


def _retained_creation_observer(path, first_id):
    """One pinned absence observation, never a generic file_exists exemption."""
    seen = []

    def observe(row, request, response):
        if row["id"] != first_id:
            return False
        expected = {"jsonrpc": "2.0", "id": first_id, "method": "tools/call",
                    "params": {"name": "file_exists", "arguments": {"path": "res://" + path}}}
        if request != expected or seen:
            raise ValueError("RETAINED_CREATION_OBSERVATION_IDENTITY")
        data = provenance.rpc_pair(request, response, row.get("transport_http_observed"))
        if set(data) != {"path", "exists"} or data["path"] != "res://" + path or data["exists"] is not False:
            raise ValueError("RETAINED_CREATION_ABSENCE_NOT_PROVEN")
        seen.append(first_id)
        return True

    def finish():
        if seen != [first_id]:
            raise ValueError("RETAINED_CREATION_OBSERVATION_MISSING")

    observe.finish = finish
    return observe


def verify_retained_root_document(root, document, read_external, check_live=True):
    authorization = document.get("authorization")
    if authorization not in (FULL_CODE_ROOT_METADATA_AUTH, FULL_CODE_FOUR_CREATIONS_AUTH):
        raise ValueError("RETAINED_ROOT_FINITE_SCOPE")
    raw = (root / authorization["path"]).read_bytes()
    if provenance.sha(raw) != authorization["sha256"]:
        raise ValueError("RETAINED_ROOT_AUTHORIZATION_DRIFT")
    auth = provenance.strict_json(raw)
    scope = auth["retained_root_metadata"]
    creation = authorization == FULL_CODE_FOUR_CREATIONS_AUTH
    intervals = scope["documents"] if creation else [scope]
    matching = [entry for entry in intervals if all(document.get(k) == entry[k]
                for k in ("first_id", "last_id", "sources"))]
    if (set(document) != {"format", "authorization", "index", "first_id", "last_id",
                          "sources", "historical_full_code_mcp_status"}
            or document.get("format") != RETAINED_ROOT_PROFILE
            or document.get("index") != scope["index"] or len(matching) != 1
            or type(document.get("first_id")) is not int or type(document.get("last_id")) is not int):
        raise ValueError("RETAINED_ROOT_FINITE_SCOPE")
    review = provenance.strict_json(read_external(scope["review"]))
    if (review.get("status") != "REVIEW_COMPLETE_EXISTING_CONTRACT_HOLD_PRESERVED"
            or review.get("reviewer") != auth["reviewer"]
            or review.get("reviewer_thread_id") != auth["reviewer_thread_id"]):
        raise ValueError("RETAINED_ROOT_PRODUCER_REVIEW")
    operation_validator = None
    if creation:
        creation_review = provenance.strict_json(read_external(scope["creation_review"]))
        if (creation_review.get("status") != "REVIEW_COMPLETE_LOCATED_BOUNDARIES_AND_LANDING_BYTES_NOT_ADMITTED"
                or creation_review.get("reviewer") != auth["reviewer"]
                or creation_review.get("reviewer_thread_id") != auth["reviewer_thread_id"]):
            raise ValueError("RETAINED_CREATION_PRODUCER_REVIEW")
        sources = document["sources"]
        if (len(sources) != 1 or sources[0]["before_sha256"] is not None
                or document["last_id"] != document["first_id"] + 2):
            raise ValueError("RETAINED_CREATION_INTERVAL")
        operation_validator = _retained_creation_observer(sources[0]["path"], document["first_id"])
    for record in scope["original_producer_records"]:
        read_external(narrow_ref(record))
    index = provenance.strict_json(read_external(document["index"]))
    rows = index.get("records", [])
    if ([r.get("id") for r in rows] != list(range(3844, 3914))
            or any(type(r.get("id")) is not int for r in rows)
            or {k: rows[0].get(k) for k in ("id", "request", "response", "metadata")} != scope["root_record"]):
        raise ValueError("RETAINED_ROOT_COMPLETE_INDEX")
    # Retain every original pair, including failures outside the finite interval.
    for row in rows:
        for key in ("request", "response", "metadata"):
            read_external(row[key])
    verify_current_metadata(index, document["first_id"], document["last_id"],
                            read_external, retained_root=(root, rows[0]))
    result = verify_indexed_source_chains(root, document["sources"], index,
        document["first_id"], document["last_id"], read_external,
        operation_validator=operation_validator)
    for spec in document["sources"]:
        if check_live and provenance.sha((root / spec["path"]).read_bytes()) != spec["sha256"]:
            raise ValueError("RETAINED_ROOT_CURRENT_CONTENT")
    return result


DECK_FEEDBACK_PROFILE = "FINITE_DECK_FEEDBACK_SOURCE_V1"
DECK_FEEDBACK_SCOPE = {"path": "reports/reuse/full_convergence/generation10/commercial_slice_deck_feedback_scope_001.json",
                       "sha256": "b897fb5efa92e5e46983c7a8395b57c07806c358f464a56a1d6e3723495f8da9"}
DECK_FEEDBACK_EVIDENCE = "E:/SpaceSyndicateData/evidence/ae850e00e6a28132/deck-feedback-20260927-001"
DECK_FEEDBACK_OWNER_PID = 30880
DECK_FEEDBACK_PATHS = (
    "scenes/ui/v076/V076DeckLifecyclePresentation.tscn",
    "scripts/presentation/v076_deck_lifecycle_presentation.gd",
    "tests/v076_deck_lifecycle_presentation_test.gd",
    "tests/v076_playable_stage_smoke_test.gd",
)
DECK_FEEDBACK_CALLS = (
    (20001, "project-info", "get_project_info", None),
    (20010, "before-read", "read_file", DECK_FEEDBACK_PATHS[0]),
    (20011, "before-read", "read_file", DECK_FEEDBACK_PATHS[1]),
    (20012, "before-read", "read_file", DECK_FEEDBACK_PATHS[2]),
    (20013, "before-read", "read_file", DECK_FEEDBACK_PATHS[3]),
    (20020, "scene-write", "write_file", DECK_FEEDBACK_PATHS[0]),
    (20021, "scene-readback", "read_file", DECK_FEEDBACK_PATHS[0]),
    (20022, "script-write", "write_file", DECK_FEEDBACK_PATHS[1]),
    (20023, "script-readback", "read_file", DECK_FEEDBACK_PATHS[1]),
    (20024, "deck-test-write", "write_file", DECK_FEEDBACK_PATHS[2]),
    (20025, "deck-test-readback", "read_file", DECK_FEEDBACK_PATHS[2]),
    (20026, "stage-smoke-write", "write_file", DECK_FEEDBACK_PATHS[3]),
    (20027, "stage-smoke-readback", "read_file", DECK_FEEDBACK_PATHS[3]),
    (20040, "scope-write", "write_file", DECK_FEEDBACK_SCOPE["path"]),
    (20041, "scope-readback", "read_file", DECK_FEEDBACK_SCOPE["path"]),
)


def verify_finite_deck_feedback_source(root, document, read_external, check_live=True):
    """Replay only the recorded sparse Deck call set against its raw metadata.

    Numeric gaps are not represented as calls or treated as proof that no
    other call occurred. The result proves these current-content transitions,
    not historical MCP completeness or physical absence of the new scope file.
    """
    keys = {"format", "authorization", "scope_record", "index", "sources",
            "historical_full_code_mcp_status"}
    if (set(document) != keys or document["format"] != DECK_FEEDBACK_PROFILE
            or document["authorization"] != {
                "path": "reports/reuse/full_convergence/generation10/commercial_slice_layered_authorization_001.json",
                "sha256": "73add2b32c712381bde1b0f9fa267c65c08ed413a26274bdd71547d306cdc2b2"}
            or document["scope_record"] != DECK_FEEDBACK_SCOPE
            or document["historical_full_code_mcp_status"] != "FAIL_UNPROVEN"
            or not isinstance(document["sources"], list)
            or len(document["sources"]) != len(DECK_FEEDBACK_PATHS) + 1):
        raise ValueError("DECK_FEEDBACK_SOURCE_SCHEMA")
    auth_ref, scope_ref = document["authorization"], document["scope_record"]
    for ref in (auth_ref, scope_ref, PREFLIGHT018_CURRENT_PLAYABLE_STAGE):
        if provenance.sha((root / ref["path"]).read_bytes()) != ref["sha256"]:
            raise ValueError("DECK_FEEDBACK_AUTH_OR_PARENT_DRIFT")
    scope = provenance.strict_json((root / scope_ref["path"]).read_bytes())
    parent = provenance.strict_json((root / PREFLIGHT018_CURRENT_PLAYABLE_STAGE["path"]).read_bytes())
    if (scope.get("files") != list(DECK_FEEDBACK_PATHS)
            or scope.get("predecessor") != PREFLIGHT018_CURRENT_PLAYABLE_STAGE
            or scope.get("authorization") != auth_ref
            or scope.get("task_id") != "DECK_LIFECYCLE_PRESENTATION_SLICE_V1"
            or scope.get("scope") != "NON_RELEASE_DEVELOPMENT_ONLY"
            or any(scope.get(key) is not False for key in
                   ("required_gate_complete", "asset_release_complete",
                    "production_green", "human_green", "full_behavioral_smoke_executed"))):
        raise ValueError("DECK_FEEDBACK_SCOPE_CONFLICT")
    specs = document["sources"]
    expected_paths = DECK_FEEDBACK_PATHS + (scope_ref["path"],)
    if ([s.get("path") for s in specs if isinstance(s, dict)] != list(expected_paths)
            or any(not isinstance(s, dict) or set(s) != {"path", "before_sha256", "sha256"}
                   for s in specs)):
        raise ValueError("DECK_FEEDBACK_SOURCE_PATHS")
    by_path = {s["path"]: s for s in specs}
    if (any(by_path[path]["before_sha256"] != parent["source_sha256"].get(path)
            for path in DECK_FEEDBACK_PATHS)
            or by_path[scope_ref["path"]] != {"path": scope_ref["path"],
                                               "before_sha256": None,
                                               "sha256": scope_ref["sha256"]}):
        raise ValueError("DECK_FEEDBACK_PREIMAGE_OR_SCOPE")
    index_ref = document["index"]
    ref_key(index_ref)
    if index_ref["path"] != DECK_FEEDBACK_EVIDENCE + "/deck-feedback-source-index-001.json":
        raise ValueError("DECK_FEEDBACK_INDEX_PATH")
    index = provenance.strict_json(read_external(index_ref))
    rows = index.get("records") if isinstance(index, dict) else None
    if (set(index) != {"records"} or not isinstance(rows, list)
            or [r.get("id") for r in rows if isinstance(r, dict)]
               != [call[0] for call in DECK_FEEDBACK_CALLS]
            or len(rows) != len(DECK_FEEDBACK_CALLS)):
        raise ValueError("DECK_FEEDBACK_EXACT_IDS")
    operations = {path: [] for path in expected_paths}
    previous_end, owner_pid = None, None
    for row, (oid, stem, tool, path) in zip(rows, DECK_FEEDBACK_CALLS):
        if (set(row) != {"id", "method", "tool", "transport_http_observed",
                         "request", "response", "metadata"}
                or row["id"] != oid or row["method"] != "tools/call"
                or row["tool"] != tool or type(row["transport_http_observed"]) is not int
                or row["transport_http_observed"] != 200):
            raise ValueError("DECK_FEEDBACK_ROW_SCHEMA")
        raw = {}
        for kind in ("request", "response", "metadata"):
            ref = row[kind]
            ref_key(ref)
            expected = f"{DECK_FEEDBACK_EVIDENCE}/{oid}-{stem}.{kind}.json"
            if ref["path"] != expected:
                raise ValueError("DECK_FEEDBACK_RAW_PATH")
            raw[kind] = provenance.strict_json(read_external(ref))
        request, response, metadata = (raw[k] for k in ("request", "response", "metadata"))
        if (set(metadata) != {"id", "tool", "method", "project_root", "endpoint",
                              "endpoint_owner_pid", "transport_http_observed", "is_error",
                              "started_utc", "ended_utc", "request_sha256", "response_sha256"}
                or metadata["id"] != oid or metadata["tool"] != tool
                or metadata["method"] != "tools/call"
                or Path(metadata["project_root"]).resolve() != root.resolve()
                or metadata["endpoint"] != "http://127.0.0.1:23207/"
                or type(metadata["endpoint_owner_pid"]) is not int
                or metadata["endpoint_owner_pid"] <= 0
                or metadata["transport_http_observed"] != 200
                or metadata["is_error"] is not False
                or metadata["request_sha256"] != row["request"]["sha256"]
                or metadata["response_sha256"] != row["response"]["sha256"]):
            raise ValueError("DECK_FEEDBACK_RAW_METADATA")
        if owner_pid is None:
            owner_pid = metadata["endpoint_owner_pid"]
        if owner_pid != DECK_FEEDBACK_OWNER_PID or owner_pid != metadata["endpoint_owner_pid"]:
            raise ValueError("DECK_FEEDBACK_PROCESS_IDENTITY")
        try:
            started = datetime.fromisoformat(metadata["started_utc"].replace("Z", "+00:00"))
            ended = datetime.fromisoformat(metadata["ended_utc"].replace("Z", "+00:00"))
        except (ValueError, TypeError, KeyError) as exc:
            raise ValueError("DECK_FEEDBACK_RAW_TIME") from exc
        if (started.tzinfo is None or ended.tzinfo is None
                or started.utcoffset().total_seconds() != 0
                or ended.utcoffset().total_seconds() != 0
                or started > ended or (previous_end is not None and started < previous_end)):
            raise ValueError("DECK_FEEDBACK_RAW_TIME")
        previous_end = ended
        if (request.get("jsonrpc") != "2.0" or request.get("id") != oid
                or request.get("method") != "tools/call"
                or request.get("params", {}).get("name") != tool):
            raise ValueError("DECK_FEEDBACK_REQUEST_IDENTITY")
        data = provenance.rpc_pair(request, response, 200)
        args = request["params"].get("arguments")
        if tool == "get_project_info":
            if (args != {} or data.get("project_identity") != PROJECT_IDENTITY
                    or Path(data.get("project_root", "")).resolve() != root.resolve()):
                raise ValueError("DECK_FEEDBACK_PROJECT_IDENTITY")
        else:
            resource = "res://" + path
            if (not isinstance(args, dict) or args.get("path") != resource
                    or data.get("path") != resource):
                raise ValueError("DECK_FEEDBACK_TARGET")
            if tool == "read_file":
                required = {"path"} if path == DECK_FEEDBACK_SCOPE["path"] else {"path", "max_chars"}
                if set(args) != required or ("max_chars" in args and args["max_chars"] != 500000):
                    raise ValueError("DECK_FEEDBACK_READ_ARGS")
                provenance.complete_read_content(args, data)
            elif set(args) != {"path", "content"}:
                raise ValueError("DECK_FEEDBACK_WRITE_ARGS")
            operations[path].append({"request": request, "response": response})
    results = {}
    expected_ids = ((20010, 20020, 20021), (20011, 20022, 20023),
                    (20012, 20024, 20025), (20013, 20026, 20027),
                    (None, 20040, 20041))
    for path, ids in zip(expected_paths, expected_ids):
        spec = by_path[path]
        replay = provenance.verify_current_body_chain(path, spec["before_sha256"], operations[path])
        if (replay["sha256"] != spec["sha256"]
                or [r["request"]["id"] for r in operations[path]] != [i for i in ids if i is not None]
                or replay["read_ids"] != [i for i in (ids[0], ids[2]) if i is not None]
                or len(replay["transitions"]) != 1
                or replay["transitions"][0]["write_id"] != ids[1]
                or replay["transitions"][0]["before_read_id"] != ids[0]
                or replay["transitions"][0]["after_read_id"] != ids[2]):
            raise ValueError("DECK_FEEDBACK_CONTENT_CHAIN")
        if check_live and provenance.sha((root / path).read_bytes()) != spec["sha256"]:
            raise ValueError("DECK_FEEDBACK_LIVE_DRIFT")
        results[path] = replay
    return {"sources": results, "unknown_transport_ids": [],
            "unobserved_numeric_id_ranges": [[20002, 20009], [20014, 20019], [20028, 20039]],
            "call_set_scope": "EXACT_DECLARED_SPARSE_BATCH_NO_GAP_ABSENCE_CLAIM",
            "status": "FINITE_DECK_FEEDBACK_CURRENT_CONTENT_NOT_HISTORICAL_PROVENANCE"}


def verify_source_document(root, document, read_external, check_live_sources=True):
    if document.get("historical_full_code_mcp_status") != "FAIL_UNPROVEN":
        raise ValueError("SOURCE_CHAIN_HISTORICAL_PROMOTION")
    if document.get("format") == DECK_FEEDBACK_PROFILE:
        return verify_finite_deck_feedback_source(root, document, read_external, check_live_sources)
    if document.get("format") == RETAINED_ROOT_PROFILE:
        return verify_retained_root_document(root, document, read_external, check_live_sources)
    if document.get("format") == FINITE_WRAPPER_PROFILE:
        return verify_finite_wrapper_source_document(root, document, read_external, check_live_sources)
    if document.get("format") == SOURCE013_BRIDGE_PROFILE:
        return verify_source013_terminal_bridge(root, document, read_external, check_live_sources)
    if document.get("format") == SOURCE016_INHERITED_PREIMAGE_PROFILE:
        return verify_source016_inherited_preimage(root, document, read_external, check_live_sources)
    if document.get("format") == FINITE_PRODUCT_PATCH_BATCH_PROFILE:
        return verify_finite_product_patch_batch(root, document, read_external, check_live_sources)
    if document.get("format") is not None:
        if document["format"] != CODEX_PROFILE:
            raise ValueError("SOURCE_CHAIN_UNSUPPORTED_FORMAT")
        return verify_codex_source_document(root, document, read_external, check_live_sources)
    index = provenance.strict_json(read_external(document["index"]))
    first, last = document["first_id"], document["last_id"]
    trace = None
    if document.get("legacy_trace") is not None:
        trace = legacy_trace_validator(document, index, read_external)
    else:
        verify_current_metadata(index, first, last, read_external)
    operation_validator = None
    if document.get("operation_profile") is not None or document.get("operation_review") is not None:
        if document.get("operation_profile") is None or document.get("operation_review") is None or trace is not None:
            raise ValueError("SOURCE_OPERATION_PROFILE_REVIEW_PAIR")
        operation_validator = reviewed_operation_validator(root, document, index, read_external, check_live_sources)
    return verify_indexed_source_chains(root, document["sources"], index, first, last, read_external, trace, operation_validator)



# Only these already-declared consumer files may accompany a product delta.
MIXED_TOOLING_PATHS = {
    "tools/product_continuity/current_work_baseline_successor.py",
    "tools/product_continuity/current_work_baseline_successor_selftest.py",
}


def _tool_transition_identity(document, path, result, read_external):
    """Bind each proved mutation to its exact retained request/response/metadata."""
    index = provenance.strict_json(read_external(document["index"]))
    rows = {row["id"]: row for row in index["records"]}
    identities = []
    for transition in result["sources"][path]["transitions"]:
        bound = []
        after_read = next((i for i in result["sources"][path]["read_ids"]
                           if i > transition["write_id"]), None)
        for oid in (transition["before_read_id"], transition["write_id"], after_read):
            if type(oid) is not int or not document["first_id"] <= oid <= document["last_id"]:
                raise ValueError("PREFLIGHT_TOOLING_TRANSITION_INTERVAL")
            row = rows[oid]
            bound.append({kind: narrow_ref(row[kind]) for kind in ("request", "response", "metadata")})
        identities.append({"transition": transition, "raw": bound})
    if not identities:
        raise ValueError("PREFLIGHT_TOOLING_EMPTY_TRANSITION")
    return identities


def _preflight_tooling_sources(root, parent, proof, scope, read_ref, read_external, check_live, tooling_successor_ref=None):
    admission = codex_admission(root, proof)
    allowed_tools = set(admission["tooling_paths"]) if admission else MIXED_TOOLING_PATHS
    declared = scope.get("tooling_files", [])
    if not isinstance(declared, list):
        raise ValueError("PREFLIGHT_TOOLING_SCOPE")
    if not declared:
        return {}
    if (any(not isinstance(p, str) for p in declared)
            or len(set(declared)) != len(declared) or not set(declared) <= allowed_tools
            or set(declared) & set(scope["files"])):
        raise ValueError("PREFLIGHT_TOOLING_SCOPE")
    parent_ref = parent["supplementary_inherited_checks"]["source_successor"]
    leaf_ref = proof["supplementary_inherited_checks"]["source_successor"]
    ref_key(parent_ref)
    ref_key(leaf_ref)
    if leaf_ref == parent_ref:
        raise ValueError("PREFLIGHT_TOOLING_EMPTY_SUCCESSOR")
    parent_proof = provenance.strict_json(read_ref(root, parent_ref))
    leaf = provenance.strict_json(read_ref(root, leaf_ref))
    anchor = provenance.strict_json(read_ref(root, COMPLETION_ANCHOR))["source_sha256"]
    drift = {p: h for p, h in anchor.items()
             if p in leaf["current_sources"] and leaf["current_sources"][p] != h}
    task = {"task_id": "V076_CURRENT_NEXT_CONTINUATION_VALIDATION_REPAIR", "completion": COMPLETION_ANCHOR}
    # Current and historical modes are chosen by the caller, never proof fields.
    leaf_live = check_live
    if tooling_successor_ref is not None:
        current_leaf = provenance.strict_json(read_ref(root, tooling_successor_ref))
        auth = full_code_start_authorization(root, read_ref, current_leaf.get("full_code_start_authorization"))
        if (not check_live or proof.get("successor_path") != auth["preflight"]["path"]
                or leaf_ref != auth.get("preflight_source_predecessor", auth["source_predecessor"])
                or tooling_successor_ref.get("path") != auth["source_successor_path"]
                or current_leaf.get("predecessor") != auth["source_predecessor"]):
            raise ValueError("FULL_CODE_START_TOOL_SUCCESSOR_SCOPE")
        current_drift = {p:h for p,h in anchor.items()
                         if p in current_leaf["current_sources"] and current_leaf["current_sources"][p] != h}
        verify_completion_successor(root, task, current_drift, tooling_successor_ref, read_ref, read_external)
        leaf_live = False
    verify_completion_successor(root, task, drift, leaf_ref, read_ref, read_external, check_live=leaf_live)
    hops, seen, cursor = [], set(), leaf_ref
    while cursor != parent_ref:
        path, _ = ref_key(cursor)
        if path in seen or len(hops) >= 64:
            raise ValueError("PREFLIGHT_TOOLING_PARENT_NOT_ANCESTOR")
        seen.add(path)
        value = provenance.strict_json(read_ref(root, cursor))
        hops.append(value)
        cursor = value.get("predecessor")
        if cursor is None:
            raise ValueError("PREFLIGHT_TOOLING_PARENT_NOT_ANCESTOR")
    inherited = parent_proof["current_sources"]
    expected, documents = {}, {}
    for hop in reversed(hops):
        current = hop["current_sources"]
        changed = {p for p in inherited if current[p] != inherited[p]}
        if not changed <= set(declared):
            raise ValueError("PREFLIGHT_TOOLING_UNDECLARED_CHANGE")
        transitions = {row["path"]: row["chain"] for row in hop["source_transitions"]}
        for path in sorted(changed):
            chain_ref = transitions[path]
            key = ref_key(chain_ref)
            if key not in documents:
                document = provenance.strict_json(read_external(chain_ref))
                documents[key] = (document, verify_source_document(
                    root, document, read_external, check_live_sources=False))
            document, result = documents[key]
            spec = next(row for row in document["sources"] if row["path"] == path)
            if spec != {"path": path, "before_sha256": inherited[path], "sha256": current[path]}:
                raise ValueError("PREFLIGHT_TOOLING_HOP_PREIMAGE")
            identities = _tool_transition_identity(document, path, result, read_external)
            if path not in expected:
                expected[path] = {"path": path, "before_sha256": inherited[path],
                                  "sha256": current[path], "identities": []}
            elif expected[path]["sha256"] != inherited[path]:
                raise ValueError("PREFLIGHT_TOOLING_HOP_GAP")
            expected[path]["sha256"] = current[path]
            expected[path]["identities"].extend(identities)
        inherited = current
    if set(expected) != set(declared):
        raise ValueError("PREFLIGHT_TOOLING_DECLARED_CHANGE_COVERAGE")
    return expected


def _product_segment_window(document, path, result, read_external):
    """Return verified raw time bounds for a repeated product write segment."""
    source = result["sources"][path]
    transitions = source["transitions"]
    first_read = min(item["before_read_id"] for item in transitions)
    final_write = max(item["write_id"] for item in transitions)
    final_read = max(oid for oid in source["read_ids"] if oid > final_write)
    index = provenance.strict_json(read_external(document["index"]))
    rows = {row["id"]: row for row in index["records"]}

    def timestamp(oid, field):
        metadata = provenance.strict_json(read_external(rows[oid]["metadata"]))
        raw = metadata.get(field)
        if metadata.get("id") != oid or not isinstance(raw, str) or not raw.endswith("Z"):
            raise ValueError("PREFLIGHT_PRODUCT_SEGMENT_TIME_UNPROVEN")
        try:
            return datetime.fromisoformat(raw[:-1] + "+00:00")
        except ValueError as exc:
            raise ValueError("PREFLIGHT_PRODUCT_SEGMENT_TIME_UNPROVEN") from exc

    start = timestamp(first_read, "started_utc")
    end_field = "ended_utc" if document.get("format") == DECK_FEEDBACK_PROFILE else "finished_utc"
    end = timestamp(final_read, end_field)
    if start > end:
        raise ValueError("PREFLIGHT_PRODUCT_SEGMENT_TIME_UNPROVEN")
    return start, end


DECK019_ASSET_CANDIDATE = {
    "path": "E:/SpaceSyndicateData/evidence/ae850e00e6a28132/deck-readability-asset-successor-20260927-001/finite-deck-asset-review-candidate-001.json",
    "sha256": "23a4875d46c9f08442d3b5b5eed8985713f17ba43c2bc074307fd419ae92434c",
}
DECK019_ASSET_EDGE_AUDIT = {
    "path": "E:/SpaceSyndicateData/evidence/ae850e00e6a28132/deck-readability-asset-successor-20260927-001/finite-deck-asset-edge-audit-001.json",
    "sha256": "20c82f21d1d422d865e0203129dd4d09ab49e05a4c7ff6efba887639a7b8c844",
}
DECK019_ASSET_INDEPENDENT_REVIEW = {
    "path": "E:/SpaceSyndicateData/evidence/ae850e00e6a28132/deck-readability-asset-independent-review-20260927-001/independent-finite-deck-asset-review-001.json",
    "sha256": "2c270a44494e9269543094bfdc7fb9138838ebbce7d0b9da0860d941b865862b",
}
DECK019_ADDED_DEPENDENCIES = frozenset({
    "res://scripts/presentation/v075_card_codex_projection.gd",
    "res://scripts/presentation/card_player_face_public_token_manifest_v1.gd",
})
DECK019_CHANGED_DEPENDENCIES = frozenset({
    "res://scenes/ui/v076/V076DeckLifecyclePresentation.tscn",
    "res://scripts/presentation/v076_deck_lifecycle_presentation.gd",
})
DECK019_BOUNDED_DERIVED_PNGS = frozenset({
    "res://assets/presentation/current_codex/model.facility.factory.base.png",
    "res://assets/presentation/current_codex/model.facility.market.base.png",
    "res://assets/presentation/current_codex/model.facility.warehouse.base.png",
})


def _deck019_ref_matches(record, pinned):
    return isinstance(record, dict) and {"path", "sha256"} <= set(record) and narrow_ref(record) == pinned


def verify_deck019_finite_asset_successor(root, parent, proof, parent_assets, child_assets,
                                          input_snapshot, read_ref, read_external, check_live):
    """Accept only this reviewed Deck dependency increment, never future assets."""
    if (parent.get("successor_path") != PREFLIGHT018_CURRENT_PLAYABLE_STAGE["path"]
            and proof.get("successor_path") != PREFLIGHT019_CURRENT_DECK_FEEDBACK["path"]):
        return
    if (proof.get("predecessor") != PREFLIGHT018_CURRENT_PLAYABLE_STAGE
            or proof.get("successor_path") != PREFLIGHT019_CURRENT_DECK_FEEDBACK["path"]):
        raise ValueError("PREFLIGHT_DECK_ASSET_SUCCESSOR_SCOPE")
    scope, inherited = proof.get("asset_scope"), proof.get("supplementary_inherited_checks")
    if not isinstance(scope, dict) or scope.get("review") != DECK019_ASSET_CANDIDATE:
        raise ValueError("PREFLIGHT_DECK_ASSET_CANDIDATE_BINDING")
    if (not isinstance(inherited, dict)
            or inherited.get("finite_asset_independent_review") != DECK019_ASSET_INDEPENDENT_REVIEW):
        raise ValueError("PREFLIGHT_DECK_ASSET_INDEPENDENT_REVIEW_BINDING")
    audit = provenance.strict_json(read_external(DECK019_ASSET_EDGE_AUDIT))
    review = provenance.strict_json(read_external(DECK019_ASSET_INDEPENDENT_REVIEW))
    parent_review = parent["asset_scope"]["review"]
    parent_independent = parent["supplementary_inherited_checks"]["finite_asset_independent_review"]
    asset_before, asset_after = child_assets.get("input_before"), child_assets.get("input_after")
    if (child_assets.get("schema") != "SpaceSyndicateScopedCommercialAssetReviewV1"
            or child_assets.get("classification") != "FINITE_CURRENT_DEPENDENCY_HASH_SUCCESSOR_CANDIDATE_NOT_ADMITTED"
            or child_assets.get("predecessor") != parent_review
            or child_assets.get("inherited_asset_review") != parent_review
            or child_assets.get("independent_review_status") != "PENDING"
            or child_assets.get("commercial_acceptance") is not False
            or child_assets.get("asset_release_complete") is not False
            or child_assets.get("required_gate_complete") is not False
            or child_assets.get("production_green") is not False
            or child_assets.get("human_green") is not False
            or child_assets.get("finite_successor", {}).get("parent_asset_review") != parent_review
            or child_assets.get("finite_successor", {}).get("static_edge_and_dependency_audit") != DECK019_ASSET_EDGE_AUDIT
            or child_assets.get("finite_successor", {}).get("independent_review_completed") is not False
            or child_assets.get("finite_successor", {}).get("status") != "CANDIDATE_REVIEW_REQUIRED_NOT_ADMITTED"
            or audit.get("schema") != "SpaceSyndicateDeckReadabilityFiniteAssetEdgeAuditV1"
            or audit.get("status") != "PASS_FINITE_STATIC_EDGE_AND_DEPENDENCY_REHASH_ONLY"
            or audit.get("parent_asset_review") != parent_review
            or audit.get("independent_review_completed") is not False
            or review.get("schema") != "SpaceSyndicateIndependentFiniteAssetSuccessorReviewV1"
            or review.get("kind") != "INDEPENDENT_DECK_READABILITY_FINITE_ASSET_DEPENDENCY_REVIEW"
            or review.get("verdict") != "PASS_BOUNDED_DECK_ASSET_DEPENDENCY_AND_INPUT_BINDING_NOT_PREFLIGHT_ADMISSION"
            or not _deck019_ref_matches(review.get("candidate"), DECK019_ASSET_CANDIDATE)
            or not _deck019_ref_matches(review.get("edge_audit"), DECK019_ASSET_EDGE_AUDIT)
            or not _deck019_ref_matches(review.get("parent_asset_review"), parent_review)
            or not _deck019_ref_matches(review.get("parent_independent_review"), parent_independent)
            or review.get("reviewer") != "/root/source019_independent_review"
            or review.get("unresolved_blockers") != []
            or review.get("preflight019_admitted") is not False
            or review.get("historical_full_code_mcp_status") != "FAIL_UNPROVEN"
            or any(review.get(key) is not False for key in
                   ("required_gate_complete", "asset_release_complete", "production_green",
                    "human_green", "commercial_complete"))):
        raise ValueError("PREFLIGHT_DECK_ASSET_EVIDENCE_CONFLICT")
    if (scope.get("bound_paths") != parent["asset_scope"].get("bound_paths")
            or scope.get("new_asset_count") != 0
            or review.get("input_before") != asset_before
            or review.get("input_after") != asset_after
            or audit.get("current_inputs_before") != asset_before
            or audit.get("current_inputs_after") != asset_after
            or audit.get("current_inputs_before_after_equal") is not True
            or not _deck019_ref_matches(review.get("native20_input_before"), proof["inputs_before"])
            or not _deck019_ref_matches(review.get("native20_input_after"), proof["inputs_after"])
            or not _deck019_ref_matches(review.get("parent_preflight"), {
                "path": (root / PREFLIGHT018_CURRENT_PLAYABLE_STAGE["path"]).as_posix(),
                "sha256": PREFLIGHT018_CURRENT_PLAYABLE_STAGE["sha256"],
            })
            or review.get("reviewed_project_root") != root.as_posix()
            or read_external(narrow_ref(asset_before)) != read_external(narrow_ref(asset_after))
            or read_external(narrow_ref(asset_before)) != read_external(proof["inputs_before"])):
        raise ValueError("PREFLIGHT_DECK_ASSET_INPUT_BINDING")
    summary = child_assets.get("summary", {})
    parent_rows, child_rows = parent_assets.get("dependencies"), child_assets.get("dependencies")
    if (not isinstance(parent_rows, list) or not isinstance(child_rows, list)
            or len(parent_rows) != 345 or len(child_rows) != 347
            or any(not isinstance(row, dict) or not isinstance(row.get("path"), str)
                   or not row["path"].startswith("res://") for row in child_rows)):
        raise ValueError("PREFLIGHT_DECK_ASSET_DEPENDENCY_COVERAGE")
    old, current = {row["path"]: row for row in parent_rows}, {row["path"]: row for row in child_rows}
    added, changed = set(current) - set(old), {path for path in old.keys() & current.keys() if old[path] != current[path]}
    unknown = parent_assets["summary"]["assets_without_complete_exact_registry_facts"]
    if (len(old) != 345 or len(current) != 347 or not set(old) <= set(current)
            or added != DECK019_ADDED_DEPENDENCIES
            or changed != DECK019_CHANGED_DEPENDENCIES
            or summary.get("static_dependency_count") != 347
            or summary.get("retained_dependencies_rehashed") != 345
            or summary.get("retained_dependencies_same_bytes") != 343
            or summary.get("new_source_dependency_count") != 2
            or summary.get("current_input_count") != len(input_rows(input_snapshot))
            or summary.get("unclosed_asset_leaf_count") != 63
            or summary.get("assets_without_complete_exact_registry_facts") != unknown
            or summary.get("unknown_paths_dropped") != []
            or audit.get("parent_dependency_count") != 345
            or audit.get("current_dependency_count") != 347
            or audit.get("unchanged_parent_dependency_count") != 343
            or audit.get("unresolved_leaf_count_preserved") != 63
            or {row["path"] for row in audit.get("new_dependencies", [])} != added
            or {row["path"] for row in audit.get("changed_dependencies", [])} != changed
            or review.get("independent_checks", {}).get("dependency_paths_and_current_hashes", {}).get("current_count") != 347
            or review.get("independent_checks", {}).get("dependency_paths_and_current_hashes", {}).get("result") != "PASS"
            or review.get("independent_checks", {}).get("current_input_snapshot", {}).get("asset_before_after_native20_before_after_exact_bytes_equal") is not True
            or review.get("independent_checks", {}).get("current_input_snapshot", {}).get("result") != "PASS"
            or review.get("independent_checks", {}).get("unresolved_asset_leaves", {}).get("count") != 63):
        raise ValueError("PREFLIGHT_DECK_ASSET_DEPENDENCY_COVERAGE")
    for row in audit["new_dependencies"]:
        if row != current[row["path"]]:
            raise ValueError("PREFLIGHT_DECK_ASSET_AUDIT_CONFLICT")
    for row in audit["changed_dependencies"]:
        old_row, new_row = old[row["path"]], current[row["path"]]
        if (row.get("before_sha256") != old_row.get("sha256")
                or row.get("before_size_bytes") != old_row.get("size_bytes")
                or row.get("sha256") != new_row.get("sha256")
                or row.get("size_bytes") != new_row.get("size_bytes")):
            raise ValueError("PREFLIGHT_DECK_ASSET_AUDIT_CONFLICT")
    rows = input_rows(input_snapshot)
    for path, row in current.items():
        source = path.removeprefix("res://")
        if (source not in rows or row.get("sha256") != rows[source]["sha256"]
                or (path in DECK019_BOUNDED_DERIVED_PNGS
                    and set(row) != {"path", "sha256"})
                or (path not in DECK019_BOUNDED_DERIVED_PNGS
                    and (row.get("exists") is not True
                         or row.get("size_bytes") != rows[source]["size_bytes"]))):
            raise ValueError("PREFLIGHT_DECK_ASSET_INPUT_BINDING")
        if check_live:
            read_ref(root, {"path": source, "sha256": row["sha256"]})
    if check_live:
        for ref in scope["bound_paths"]:
            read_ref(root, ref)


def verify_preflight_delta(root, parent, proof, read_ref, read_external, check_live=True, tooling_successor_ref=None):
    if (proof.get("task_id") != "DECK_LIFECYCLE_PRESENTATION_SLICE_V1"
            or proof.get("status") != "PASS_AFFECTED_BASELINE_ONLY"
            or proof.get("historical_full_code_mcp_status") != "FAIL_UNPROVEN"
            or any(proof.get(key) is not False for key in ("required_gate_complete", "asset_release_complete", "production_green", "human_green"))):
        raise ValueError("PREFLIGHT_HISTORICAL_FALSE_GREEN")
    before = provenance.strict_json(read_external(parent["inputs_after"]))
    after = provenance.strict_json(read_external(proof["inputs_before"]))
    child_after = provenance.strict_json(read_external(proof["inputs_after"]))
    if input_rows(after) != input_rows(child_after) or provenance.canonical(after) != provenance.canonical(child_after):
        raise ValueError("PREFLIGHT_BEFORE_AFTER_INPUT_DRIFT")
    chain = provenance.strict_json(read_external(proof["bound_run_evidence"]))
    if (chain.get("before_after_complete_payload_equal") is not True
            or narrow_ref(chain["input_before"]) != proof["inputs_before"]
            or narrow_ref(chain["input_after"]) != proof["inputs_after"]):
        raise ValueError("PREFLIGHT_HISTORICAL_RUN_INPUT_CHAIN_CONFLICT")
    expected_authorization = {"path": "reports/reuse/full_convergence/generation10/commercial_slice_layered_authorization_001.json", "sha256": "73add2b32c712381bde1b0f9fa267c65c08ed413a26274bdd71547d306cdc2b2"}
    if proof.get("authorization") != expected_authorization:
        raise ValueError("PREFLIGHT_SCOPE_AUTHORITY")
    read_ref(root, expected_authorization)
    delta = actual_input_delta(before, after)
    if proof.get("input_delta") != delta or not delta:
        raise ValueError("PREFLIGHT_EXACT_INPUT_DELTA_REQUIRED")
    admission = codex_admission(root, proof)
    scope = provenance.strict_json(read_ref(root, proof["scope_record"]))
    if admission and (scope.get("continuity_admission") != CODEX_ADMISSION_AUTH
            or sorted(scope.get("files", [])) != sorted(s["path"] for s in admission["product_sources"])):
        raise ValueError("CODEX_ADMISSION_SCOPE")
    if (scope.get("scope") != "NON_RELEASE_DEVELOPMENT_ONLY"
            or scope.get("task_id") != proof.get("task_id")
            or scope.get("authorization") != proof.get("authorization")
            or type(scope.get("new_asset_count")) is not int
            or scope["new_asset_count"] != (len(admission["assets"]) if admission else 0)
            or any(type(scope.get(k)) is not int or scope[k] != 0 for k in
                   ("new_owner_count", "product_reimplementation_count"))):
        raise ValueError("PREFLIGHT_SCOPE_AUTHORITY")
    code_delta, generated = [], []
    imports = {r["path"]: r for r in admission["generated_imports"]} if admission else {}
    for row in delta:
        if row["path"] in imports:
            if row["change"] != "A" or row["after"]["sha256"] != imports[row["path"]]["sha256"]:
                raise ValueError("CODEX_DERIVATION_IMPORT_DELTA")
            generated.append(row["path"])
        elif row["path"].endswith(".uid"):
            source = row["path"].removesuffix(".uid")
            if (row["change"] != "A" or source not in scope["files"]
                    or not re.fullmatch(rb"uid://[a-z0-9]+\r?\n", read_ref(root, narrow_ref(row["after"])))):
                raise ValueError("PREFLIGHT_GENERATED_METADATA_NOT_PROVED")
            generated.append(row["path"])
        else:
            if row["change"] == "D":
                raise ValueError("PREFLIGHT_DELETION_REVIEW_REQUIRED")
            code_delta.append(row)
    if (not isinstance(scope.get("files"), list) or len(set(scope["files"])) != len(scope["files"])
            or set(scope["files"]) != {row["path"] for row in code_delta}):
        raise ValueError("PREFLIGHT_SCOPE_DELTA_MISMATCH")
    documents = proof.get("source_chains")
    if not isinstance(documents, list) or not documents:
        raise ValueError("PREFLIGHT_SOURCE_CHAINS_MISSING")
    tooling = _preflight_tooling_sources(root, parent, proof, scope, read_ref, read_external, check_live, tooling_successor_ref)
    observed, specs, observed_tools, product_segments = {}, {}, {}, {}
    for ref in documents:
        document = provenance.strict_json(read_external(ref))
        # An intermediate product segment is historical by the time its
        # successor is written. Verify each raw MCP interval, then check the
        # complete ordered chain and the selected leaf against live bytes.
        result = verify_source_document(root, document, read_external, check_live_sources=False)
        for spec in document["sources"]:
            path = spec["path"]
            if path in tooling:
                prior = observed_tools.get(path)
                expected_before = prior["sha256"] if prior is not None else tooling[path]["before_sha256"]
                if spec["before_sha256"] != expected_before:
                    raise ValueError("PREFLIGHT_TOOLING_SOURCE_GAP_OR_REORDER")
                identities = _tool_transition_identity(document, path, result, read_external)
                if prior is None:
                    prior = {"path": path, "before_sha256": spec["before_sha256"],
                             "sha256": spec["sha256"], "identities": []}
                    observed_tools[path] = prior
                prior["sha256"] = spec["sha256"]
                prior["identities"].extend(identities)
                continue
            if path in observed:
                prior = specs[path]
                if prior["sha256"] != spec["before_sha256"]:
                    raise ValueError("PREFLIGHT_PRODUCT_SOURCE_GAP_OR_REORDER")
                previous_doc, previous_result = product_segments[path]
                if (_product_segment_window(previous_doc, path, previous_result, read_external)[1]
                        >= _product_segment_window(document, path, result, read_external)[0]):
                    raise ValueError("PREFLIGHT_PRODUCT_SEGMENT_TIME_REORDER")
                observed[path] = result["sources"][path]
                specs[path] = {"path": path, "before_sha256": prior["before_sha256"],
                               "sha256": spec["sha256"]}
                product_segments[path] = (document, result)
                continue
            observed[path] = result["sources"][path]
            specs[path] = spec
            product_segments[path] = (document, result)
    if observed_tools != tooling:
        raise ValueError("PREFLIGHT_TOOLING_EXACT_RAW_CHAIN_REQUIRED")
    expected = {row["path"]: {"path": row["path"], "before_sha256": row["before"]["sha256"] if row["before"] else None,
                              "sha256": row["after"]["sha256"]} for row in code_delta}
    # Explicit exact ancillary scope record, not a reports-directory write exemption.
    expected[proof["scope_record"]["path"]] = {"path": proof["scope_record"]["path"], "before_sha256": None,
                                               "sha256": proof["scope_record"]["sha256"]}
    parent_sources, child_sources = parent["source_sha256"], proof["source_sha256"]
    if not set(parent_sources) <= set(child_sources):
        raise ValueError("PREFLIGHT_INHERITED_SOURCE_DROPPED")
    for path, sha in parent_sources.items():
        if sha != child_sources[path] and path not in expected:
            expected[path] = {"path": path, "before_sha256": sha, "sha256": child_sources[path]}
    parent_inputs = input_rows(before)
    for row in code_delta:
        if child_sources.get(row["path"]) != row["after"]["sha256"]:
            raise ValueError("PREFLIGHT_CHANGED_SOURCE_BINDING_CONFLICT")
    for path in set(child_sources) - set(parent_sources):
        if path in expected:
            if child_sources[path] != expected[path]["sha256"]:
                raise ValueError("PREFLIGHT_NEW_SOURCE_BINDING_CONFLICT")
        elif path not in parent_inputs or parent_inputs[path]["sha256"] != child_sources[path]:
            raise ValueError("PREFLIGHT_NEW_SOURCE_NOT_INHERITED_OR_PROVEN")
    if specs != expected:
        raise ValueError("PREFLIGHT_COMPLETE_SOURCE_DELTA_MISMATCH")
    parent_assets = provenance.strict_json(read_external(parent["asset_scope"]["review"]))
    child_assets = provenance.strict_json(read_external(proof["asset_scope"]["review"]))
    old_paths = {row["path"] for row in parent_assets["dependencies"]}
    new_paths = [row["path"] for row in child_assets["dependencies"]]
    old_unknown = set(parent_assets["summary"]["assets_without_complete_exact_registry_facts"])
    new_unknown = child_assets["summary"]["assets_without_complete_exact_registry_facts"]
    if (not old_paths <= set(new_paths) or len(set(new_paths)) != len(new_paths)
            or not old_unknown <= set(new_unknown) or len(set(new_unknown)) != len(new_unknown)):
        raise ValueError("PREFLIGHT_ASSET_DEPENDENCY_OR_GAP_DROPPED")
    verify_deck019_finite_asset_successor(root, parent, proof, parent_assets, child_assets,
                                          after, read_ref, read_external, check_live)
    if check_live:
        for path, spec in specs.items():
            read_ref(root, {"path": path, "sha256": spec["sha256"]})


COMPLETION_SOURCE_ROOT = {"path": "reports/reuse/full_convergence/generation10/continuity_source_successor_revalidation_002.json", "sha256": "bbbb1a3df2deca60e3c021adc824e98a0a41a67e25c9bbfcbd540b85e752e24f"}


# Explicit current-task authorization. It does not replace either historical anchor.
FULL_CODE_START_AUTH = {"path":"reports/reuse/full_convergence/generation10/full_code_start_revalidation_authorization_001.json","sha256":"f0641de64795d9fddd168183b17413a725c01632c65b3d6ed0f2911d73d252f5"}


FULL_CODE_NEGATIVE_LAYER_AUTH = {"path":"reports/reuse/full_convergence/generation10/full_code_start_revalidation_authorization_002.json","sha256":"12e5fe05a42d72cf0317de96aac99a8ac77817d035ca578b7c16a718866a7c35"}
FULL_CODE_FOUR_CREATIONS_AUTH = {"path":"reports/reuse/full_convergence/generation10/full_code_start_revalidation_authorization_004.json","sha256":"9e76daee71f0d2c5f599f4fba665a8ce12c6794cda3132e882e8a2e3ef4616ef"}
FULL_CODE_SOURCE013_BRIDGE_AUTH = {"path":"reports/reuse/full_convergence/generation10/full_code_start_revalidation_authorization_006.json","sha256":"3dbc82a542969e788dd10420421120ccb4df8606fe36f029e9ab4157fff80134"}
FULL_CODE_SOURCE014_PREFLIGHT_AUTH = {"path":"reports/reuse/full_convergence/generation10/full_code_start_revalidation_authorization_007.json","sha256":"49b6951f0857897a638d74138896d9b1a13f889a3e39dd7b5a8cdb55202575b6"}
FULL_CODE_SOURCE015_MARKER_AUTH = {"path":"reports/reuse/full_convergence/generation10/full_code_start_revalidation_authorization_008.json","sha256":"30255f6a6a423478bc770695f5d03f9c09db477f3955a27b105dcc58b25f9282"}
FULL_CODE_SOURCE016_CURRENT_AUTH = {"path":"reports/reuse/full_convergence/generation10/full_code_start_revalidation_authorization_009.json","sha256":"105121dc730b9c8c49787e74e3985b6719cc68828b905131e4ec70180d8dffff"}
FULL_CODE_SOURCE016_BRIDGE_AUTH = {"path":"reports/reuse/full_convergence/generation10/full_code_start_revalidation_authorization_010.json","sha256":"372541eeb119e9e11ffff997dc997122006cd5822a624df1868e9dcfad237c5c"}
FULL_CODE_SOURCE016_FINAL_AUTH = {"path":"reports/reuse/full_convergence/generation10/full_code_start_revalidation_authorization_011.json","sha256":"251c6186b59dfc9bd6004f32ef6615434b1fdbd625bc9ca98f1501384f4ec2f2"}
FULL_CODE_SOURCE017_AUTH = {"path":"reports/reuse/full_convergence/generation10/full_code_start_revalidation_authorization_012.json","sha256":"41a18ffe4d2834bb99315a4ec419535431e6f201c8f5588578f20e98e18c31bf"}
PREFLIGHT017_CURRENT_AUDIT = {"path":"reports/reuse/full_convergence/generation10/commercial_slice_development_preflight_017.json","sha256":"9dd35e17e12365d107b32c18063b895d82a489ff7bc5c0f901f64e9f425d33aa"}
FULL_CODE_SOURCE017_AUTH_SOURCE_DOCUMENT = {"path":"E:/SpaceSyndicateData/evidence/ae850e00e6a28132/source017-admission-20260927-001/auth012-source-document-001.json","sha256":"b46954d09a56f2b055fb5ca876b3333bc01c636e679895f0c59f9ba6251a129e"}
FULL_CODE_SOURCE018_AUTH = {"path":"reports/reuse/full_convergence/generation10/full_code_start_revalidation_authorization_013.json","sha256":"0b15d34aa38defe9410ce175a28869d4713150ee585936d55fbbd2a20d61ee2f"}
PREFLIGHT018_CURRENT_PLAYABLE_STAGE = {"path":"reports/reuse/full_convergence/generation10/commercial_slice_development_preflight_018.json","sha256":"a99c7d3eaa42d4d3f198f0c0b8bf7c09ccde19b4aa6fc5a4a0a6775d92776447"}
SOURCE017_CURRENT_CONTENT = {"path":"reports/reuse/full_convergence/generation10/continuity_source_successor_revalidation_017.json","sha256":"12b1516c930e7234291940b47ee1f9e49af1dfa9dc90fca7383ea45c65564416"}
FULL_CODE_SOURCE018_AUTH_SOURCE_DOCUMENT = {"path":"E:/SpaceSyndicateData/evidence/ae850e00e6a28132/source018-admission-20260927-001/auth013-source-document-001.json","sha256":"307e723115ee91d6f5df27be67f83e688a492bbab1ac8ad4aa5b143be893823d"}
SOURCE018_CHANGED_PATHS = frozenset({
    "tools/product_continuity/current_work_baseline_successor.py",
    "tools/product_continuity/current_work_baseline_successor_selftest.py",
    "tools/product_continuity/current_work_continuation.py",
    "tools/product_continuity/current_work_development_lane_selftest.py",
})
SOURCE018_SIX_TOOL_PATHS = SOURCE018_CHANGED_PATHS | {
    "tools/v076/v076_full_code_mcp_provenance.py",
    "tools/v076/v076_full_code_mcp_provenance_selftest.py",
}
FULL_CODE_SOURCE019_AUTH = {"path":"reports/reuse/full_convergence/generation10/full_code_start_revalidation_authorization_014.json","sha256":"6929344de6496695db4736345f6f2d81a71d778abc0b222f59492fb81687f45c"}
PREFLIGHT019_CURRENT_DECK_FEEDBACK = {"path":"reports/reuse/full_convergence/generation10/commercial_slice_development_preflight_019.json","sha256":"e5e521c76a0c85da26240ae4782e4278673eeddef7cf097eeed377b78f22879a"}
SOURCE018_CURRENT_CONTENT = {"path":"reports/reuse/full_convergence/generation10/continuity_source_successor_revalidation_018.json","sha256":"49c0e8020a3dff8aeb32cb6e9d9de763df4016175c1dc95304fb7864c61d80f6"}
FULL_CODE_SOURCE019_AUTH_SOURCE_DOCUMENT = {"path":"E:/SpaceSyndicateData/evidence/ae850e00e6a28132/source019-admission-20260927-001/auth014-source-document-001.json","sha256":"4d5a128ef32ca20cdf94d1d469c9ea832b28103eea54a84f0da650a036ddcc75"}
SOURCE019_CHANGED_PATHS = SOURCE018_CHANGED_PATHS
SOURCE019_SIX_TOOL_PATHS = SOURCE018_SIX_TOOL_PATHS
SOURCE019_CURRENT_CONTENT = {"path":"reports/reuse/full_convergence/generation10/continuity_source_successor_revalidation_019.json","sha256":"87a8d0643802d865281ef7c4960f621f9b1dd5da6129dad80cf25433543896f1"}
# source020 finite authorization is bound to actual MCP write/readback evidence.
FULL_CODE_SOURCE020_AUTH = {"path":"reports/reuse/full_convergence/generation10/full_code_start_revalidation_authorization_015.json","sha256":"98fb76f8a876b6d897a148df18b71181b9dca9d84557e72c955c8e10881c8756"}
FULL_CODE_SOURCE020_AUTH_SOURCE_DOCUMENT = {"path":"E:/SpaceSyndicateData/evidence/ae850e00e6a28132/source020-admission-20260928-001/auth015-source-document-001.json","sha256":"d4bff9d5d960d5741e796a194f03312653de18463ce899fdf65cebd27a1a78f9"}
SOURCE020_CHANGED_PATHS = frozenset({
    "tools/product_continuity/current_work_baseline_successor.py",
    "tools/product_continuity/current_work_baseline_successor_selftest.py",
    "tools/product_continuity/current_work_development_lane_selftest.py",
})
SOURCE020_SIX_TOOL_PATHS = SOURCE019_SIX_TOOL_PATHS
FULL_CODE_ROOT_METADATA_AUTH = {"path":"reports/reuse/full_convergence/generation10/full_code_start_revalidation_authorization_003.json","sha256":"efb8037d3beee506271215c14ba4c76de21dd16c8fa006d4680453a18a9c38f1"}
FULL_CODE_BOUNDARY_SUCCESSOR = {"path":"reports/reuse/full_convergence/generation10/continuity_source_boundary_successor_001.json","sha256":"7a9942e75c4c3cc9c7b1b6a0b997477a670c4509f6680474a6f6c9bf92a733be"}


def full_code_start_authorization(root, read_ref, authorization=FULL_CODE_START_AUTH):
    if authorization not in (FULL_CODE_START_AUTH, FULL_CODE_NEGATIVE_LAYER_AUTH, FULL_CODE_ROOT_METADATA_AUTH, FULL_CODE_FOUR_CREATIONS_AUTH, FULL_CODE_SOURCE013_BRIDGE_AUTH, FULL_CODE_SOURCE014_PREFLIGHT_AUTH, FULL_CODE_SOURCE015_MARKER_AUTH, FULL_CODE_SOURCE016_CURRENT_AUTH, FULL_CODE_SOURCE016_BRIDGE_AUTH, FULL_CODE_SOURCE016_FINAL_AUTH, FULL_CODE_SOURCE017_AUTH, FULL_CODE_SOURCE018_AUTH, FULL_CODE_SOURCE019_AUTH, FULL_CODE_SOURCE020_AUTH):
        raise ValueError("FULL_CODE_START_AUTHORIZATION")
    value = provenance.strict_json(read_ref(root, authorization))
    if (value.get("kind") != "USER_AUTHORIZED_FINITE_FULL_CODE_START_REVALIDATION"
            or value.get("task_id") != "V076_FULL_CODE_MCP_PROVENANCE_CLOSURE"):
        raise ValueError("FULL_CODE_START_AUTHORIZATION")
    return value


def verify_source018_authorization_contract(root, auth, read_ref):
    """Bind this one finite grant to the exact new input and inherited source."""
    paths, changed = auth.get("source_paths"), auth.get("changed_source_paths")
    if (auth.get("preflight") != PREFLIGHT018_CURRENT_PLAYABLE_STAGE
            or auth.get("predecessor_authorization") != FULL_CODE_SOURCE017_AUTH
            or auth.get("source_predecessor") != SOURCE017_CURRENT_CONTENT
            or not isinstance(paths, list) or len(paths) != len(SOURCE018_SIX_TOOL_PATHS)
            or set(paths) != SOURCE018_SIX_TOOL_PATHS
            or not isinstance(changed, list) or len(changed) != len(SOURCE018_CHANGED_PATHS)
            or set(changed) != SOURCE018_CHANGED_PATHS):
        raise ValueError("FULL_CODE_SOURCE018_FINITE_SCOPE")
    preflight = provenance.strict_json(read_ref(root, PREFLIGHT018_CURRENT_PLAYABLE_STAGE))
    inherited = preflight.get("supplementary_inherited_checks")
    if (preflight.get("predecessor") != PREFLIGHT017_CURRENT_AUDIT
            or auth.get("native20_inputs") != preflight.get("inputs_before")
            or not isinstance(inherited, dict)
            or auth.get("preflight_source_predecessor") != inherited.get("source_successor")):
        raise ValueError("FULL_CODE_SOURCE018_FINITE_SCOPE")
    return preflight


def verify_source019_authorization_contract(root, auth, read_ref):
    """Bind only the new Deck input and exact 018-to-019 six-tool successor."""
    paths, changed = auth.get("source_paths"), auth.get("changed_source_paths")
    if (auth.get("preflight") != PREFLIGHT019_CURRENT_DECK_FEEDBACK
            or auth.get("predecessor_authorization") != FULL_CODE_SOURCE018_AUTH
            or auth.get("source_predecessor") != SOURCE018_CURRENT_CONTENT
            or not isinstance(paths, list) or len(paths) != len(SOURCE019_SIX_TOOL_PATHS)
            or set(paths) != SOURCE019_SIX_TOOL_PATHS
            or not isinstance(changed, list) or len(changed) != len(SOURCE019_CHANGED_PATHS)
            or set(changed) != SOURCE019_CHANGED_PATHS):
        raise ValueError("FULL_CODE_SOURCE019_FINITE_SCOPE")
    preflight = provenance.strict_json(read_ref(root, PREFLIGHT019_CURRENT_DECK_FEEDBACK))
    inherited = preflight.get("supplementary_inherited_checks")
    if (preflight.get("predecessor") != PREFLIGHT018_CURRENT_PLAYABLE_STAGE
            or auth.get("native20_inputs") != preflight.get("inputs_before")
            or not isinstance(inherited, dict)
            or auth.get("preflight_source_predecessor") != inherited.get("source_successor")):
        raise ValueError("FULL_CODE_SOURCE019_FINITE_SCOPE")
    return preflight


def verify_source020_authorization_contract(root, auth, read_ref):
    """Bind one tool-only repair hop to preflight019 and source019."""
    paths, changed = auth.get("source_paths"), auth.get("changed_source_paths")
    if (auth.get("preflight") != PREFLIGHT019_CURRENT_DECK_FEEDBACK
            or auth.get("predecessor_authorization") != FULL_CODE_SOURCE019_AUTH
            or auth.get("source_predecessor") != SOURCE019_CURRENT_CONTENT
            or not isinstance(paths, list) or len(paths) != len(SOURCE020_SIX_TOOL_PATHS)
            or set(paths) != SOURCE020_SIX_TOOL_PATHS
            or not isinstance(changed, list) or len(changed) != len(SOURCE020_CHANGED_PATHS)
            or set(changed) != SOURCE020_CHANGED_PATHS
            or auth.get("source_successor_path") != "reports/reuse/full_convergence/generation10/continuity_source_successor_revalidation_020.json"):
        raise ValueError("FULL_CODE_SOURCE020_FINITE_SCOPE")
    preflight = provenance.strict_json(read_ref(root, PREFLIGHT019_CURRENT_DECK_FEEDBACK))
    inherited = preflight.get("supplementary_inherited_checks")
    if (preflight.get("predecessor") != PREFLIGHT018_CURRENT_PLAYABLE_STAGE
            or auth.get("native20_inputs") != preflight.get("inputs_before")
            or not isinstance(inherited, dict)
            or auth.get("preflight_source_predecessor") != inherited.get("source_successor")):
        raise ValueError("FULL_CODE_SOURCE020_FINITE_SCOPE")
    return preflight


def verify_boundary_successor(root, task, drift, ref, read_ref, read_external):
    auth = full_code_start_authorization(root, read_ref)
    if (task.get("task_id") != auth["boundary_task_id"]
            or task.get("completion") != auth["boundary_completion_anchor"]
            or not isinstance(ref, dict) or ref.get("path") != auth["boundary_successor_path"]):
        raise ValueError("BOUNDARY_SUCCESSOR_TASK_ANCHOR")
    proof = provenance.strict_json(read_ref(root, ref))
    anchor = provenance.strict_json(read_ref(root, auth["boundary_completion_anchor"]))
    old = anchor["source_sha256"]
    current = proof.get("current_sources", {})
    if (proof.get("kind") != "CURRENT_SOURCE_BOUNDARY_DELTA_NOT_TASK_RECOMPLETION"
            or proof.get("authorization") != FULL_CODE_START_AUTH
            or proof.get("predecessor") != auth["boundary_completion_anchor"]
            or set(current) != set(auth["boundary_source_paths"])
            or set(old) != set(current)
            or proof.get("historical_full_code_mcp_status") != "FAIL_UNPROVEN"
            or any(proof.get(k) is not False for k in ("required_gate_complete", "asset_release_complete", "production_green", "human_green"))):
        raise ValueError("BOUNDARY_SUCCESSOR_IDENTITY")
    expected = {p: h for p, h in old.items() if current[p] != h}
    if drift != expected or not expected:
        raise ValueError("BOUNDARY_SUCCESSOR_EXACT_DRIFT")
    documents = proof.get("source_documents")
    if not isinstance(documents, list) or not documents:
        raise ValueError("BOUNDARY_SUCCESSOR_SOURCE_COVERAGE")
    state, observed = dict(old), set()
    for document_ref in documents:
        document = provenance.strict_json(read_external(document_ref))
        verify_source_document(root, document, read_external)
        for spec in document["sources"]:
            path = spec["path"]
            if path not in expected or spec["before_sha256"] != state[path]:
                raise ValueError("BOUNDARY_SUCCESSOR_SOURCE_CHAIN_GAP")
            state[path] = spec["sha256"]
            observed.add(path)
    if observed != set(expected) or state != current:
        raise ValueError("BOUNDARY_SUCCESSOR_SOURCE_COVERAGE")
    for p, h in current.items():
        read_ref(root, {"path": p, "sha256": h})
    read_ref(root, auth["main_scene"])
    review = provenance.strict_json(read_external(proof["independent_direct_review"]))
    if (review.get("status") != "PASS_SCOPED_SOURCE_BOUNDARY_REVALIDATION"
            or review.get("authorization") != FULL_CODE_START_AUTH
            or review.get("reviewer") != auth["reviewer"]
            or review.get("reviewer_thread_id") != auth["reviewer_thread_id"]
            or review.get("source_sha256") != current
            or review.get("main_resource_roles") != auth["main_resource_roles"]
            or not isinstance(review.get("findings_checked"), list) or not review["findings_checked"]
            or review.get("unresolved_blockers") != []):
        raise ValueError("BOUNDARY_SUCCESSOR_INDEPENDENT_REVIEW")
    check = provenance.strict_json(read_external(proof["focused_check"]))
    report = provenance.strict_json(check["stdout"].encode())
    if (check.get("kind") != "ACTUAL_SOURCE_BOUNDARY_AND_MAIN_CONTRACT"
            or check.get("source_sha256") != current or type(check.get("exit_code")) is not int
            or check["exit_code"] != 0 or check.get("stderr") != ""
            or report.get("status") != "PASS" or report.get("failures") != []
            or any(type(report.get(k)) is not int or report[k] != value for k, value in
                   (("failure_count", 0), ("case_count", 40), ("source_boundary_case_count", 34), ("main_contract_case_count", 6)))):
        raise ValueError("BOUNDARY_SUCCESSOR_FOCUSED_CHECK")
    return current


def verify_full_code_start_lane(root, lane, read_ref, read_external):
    binding = lane.get("full_code_start_revalidation")
    if binding is None:
        selected = lane.get("preflight")
        if isinstance(selected, dict) and selected.get("path") in (PREFLIGHT017_CURRENT_AUDIT["path"], PREFLIGHT018_CURRENT_PLAYABLE_STAGE["path"], PREFLIGHT019_CURRENT_DECK_FEEDBACK["path"]):
            raise ValueError("FULL_CODE_START_LANE_SCOPE")
        return None
    if not isinstance(binding, dict):
        raise ValueError("FULL_CODE_START_LANE_SCOPE")
    auth = full_code_start_authorization(root, read_ref, binding.get("authorization"))
    if (set(binding) != {"authorization", "boundary_successor", "source_successor"}
            or lane["preflight"] != auth["preflight"]
            or (binding["authorization"] == FULL_CODE_SOURCE017_AUTH
                and lane["preflight"] != PREFLIGHT017_CURRENT_AUDIT)
            or (binding["authorization"] == FULL_CODE_SOURCE018_AUTH
                and (lane["preflight"] != PREFLIGHT018_CURRENT_PLAYABLE_STAGE
                     or auth.get("predecessor_authorization") != FULL_CODE_SOURCE017_AUTH
                     or auth.get("source_predecessor") != SOURCE017_CURRENT_CONTENT))
            or (binding["authorization"] == FULL_CODE_SOURCE019_AUTH
                and (lane["preflight"] != PREFLIGHT019_CURRENT_DECK_FEEDBACK
                     or auth.get("predecessor_authorization") != FULL_CODE_SOURCE018_AUTH
                     or auth.get("source_predecessor") != SOURCE018_CURRENT_CONTENT))
            or (binding["authorization"] == FULL_CODE_SOURCE020_AUTH
                and (lane["preflight"] != PREFLIGHT019_CURRENT_DECK_FEEDBACK
                     or auth.get("predecessor_authorization") != FULL_CODE_SOURCE019_AUTH
                     or auth.get("source_predecessor") != SOURCE019_CURRENT_CONTENT))
            or binding["boundary_successor"] != FULL_CODE_BOUNDARY_SUCCESSOR
            or binding["source_successor"].get("path") != auth["source_successor_path"]):
        raise ValueError("FULL_CODE_START_LANE_SCOPE")
    if binding["authorization"] == FULL_CODE_SOURCE018_AUTH:
        verify_source018_authorization_contract(root, auth, read_ref)
    if binding["authorization"] == FULL_CODE_SOURCE019_AUTH:
        verify_source019_authorization_contract(root, auth, read_ref)
    if binding["authorization"] == FULL_CODE_SOURCE020_AUTH:
        verify_source020_authorization_contract(root, auth, read_ref)
    boundary = provenance.strict_json(read_ref(root, binding["boundary_successor"]))
    anchor = provenance.strict_json(read_ref(root, auth["boundary_completion_anchor"]))["source_sha256"]
    drift = {p:h for p,h in anchor.items() if boundary["current_sources"].get(p) != h}
    current = verify_boundary_successor(root,
        {"task_id": auth["boundary_task_id"], "completion": auth["boundary_completion_anchor"]},
        drift, binding["boundary_successor"], read_ref, read_external)
    leaf = provenance.strict_json(read_ref(root, binding["source_successor"]))
    old = provenance.strict_json(read_ref(root, COMPLETION_ANCHOR))["source_sha256"]
    tool_drift = {p:h for p,h in old.items() if p in leaf["current_sources"] and leaf["current_sources"][p] != h}
    verify_completion_successor(root,
        {"task_id": "V076_CURRENT_NEXT_CONTINUATION_VALIDATION_REPAIR", "completion": COMPLETION_ANCHOR},
        tool_drift, binding["source_successor"], read_ref, read_external)
    read_external(auth["native20_inputs"])
    resolved = {"path": auth["baseline_tool_path"], "before_sha256": auth["baseline_tool_before_sha256"],
                "sha256": current[auth["baseline_tool_path"]], "source_successor": binding["source_successor"]}
    if binding["authorization"] in (FULL_CODE_SOURCE017_AUTH, FULL_CODE_SOURCE018_AUTH, FULL_CODE_SOURCE019_AUTH, FULL_CODE_SOURCE020_AUTH):
        if (resolved["before_sha256"] != "f4dbf4f2abc7442e725c8db798da1a41cf39b8687684e5906c279454c118bfac"
                or resolved["sha256"] != "bdf7f2799e4edfe2517a60cfcea9e71e3f1889b8abca6c1560585816a371fa04"):
            raise ValueError("FULL_CODE_START_BASELINE_TOOL_PREIMAGE")
        resolved["current_pin_preflight"] = lane["preflight"]
    return resolved


def revalidated_tool_ref(ref, revalidation):
    if revalidation is not None and ref["path"] == revalidation["path"]:
        if (ref["sha256"] == revalidation["sha256"]
                and revalidation.get("current_pin_preflight") in (PREFLIGHT017_CURRENT_AUDIT, PREFLIGHT018_CURRENT_PLAYABLE_STAGE, PREFLIGHT019_CURRENT_DECK_FEEDBACK)):
            return ref
        if ref["sha256"] != revalidation["before_sha256"]:
            raise ValueError("FULL_CODE_START_BASELINE_TOOL_PREIMAGE")
        return {"path": ref["path"], "sha256": revalidation["sha256"]}
    return ref


def verify_completion_successor(root, task, drift, ref, read_ref, read_external, check_live=True):
    """Preserve the proved six-source root; append exact changed-source hops.

    Historical mode only omits live byte comparison. All original raw chains,
    reviews and checks are still verified; only the selected leaf is live proof.
    """
    if task.get("task_id") == "V076_CONTINUITY_SOURCE_BOUNDARY_REPAIR":
        if check_live is not True:
            raise ValueError("BOUNDARY_SUCCESSOR_LIVE_REQUIRED")
        return verify_boundary_successor(root, task, drift, ref, read_ref, read_external)
    if type(check_live) is not bool:
        raise ValueError("COMPLETION_SUCCESSOR_LIVE_MODE")
    if ref is None:
        raise ValueError("COMPLETION_CURRENT_SOURCE_SUCCESSOR_REQUIRED")
    leaf = provenance.strict_json(read_ref(root, ref))
    if leaf.get("predecessor") is None:
        return _verify_completion_proof(root, task, drift, ref, read_ref, read_external, check_live=check_live)
    chain, seen_paths, cursor = [], set(), ref
    while True:
        path, _ = ref_key(cursor)
        if path in seen_paths or len(chain) >= 64:
            raise ValueError("COMPLETION_SUCCESSOR_CYCLE_OR_DEPTH")
        seen_paths.add(path)
        proof = provenance.strict_json(read_ref(root, cursor))
        chain.append((cursor, proof))
        if cursor == COMPLETION_SOURCE_ROOT:
            if proof.get("predecessor") is not None:
                raise ValueError("COMPLETION_SUCCESSOR_FIXED_ROOT_HAS_PARENT")
            break
        cursor = proof.get("predecessor")
        if cursor is None:
            raise ValueError("COMPLETION_SUCCESSOR_FIXED_SOURCE_ROOT_REQUIRED")
    chain.reverse()
    anchor = provenance.strict_json(read_ref(root, COMPLETION_ANCHOR))["source_sha256"]
    parent = chain[0][1]["current_sources"]
    initial_drift = {p: h for p, h in anchor.items() if p in parent and parent[p] != h}
    _verify_completion_proof(root, task, initial_drift, chain[0][0], read_ref, read_external, check_live=False)
    seen_hashes = {p: {h} | ({anchor[p]} if p in anchor else set()) for p, h in parent.items()}
    for position, (child_ref, child) in enumerate(chain[1:], 1):
        current = child.get("current_sources")
        if not isinstance(current, dict) or set(current) != set(parent):
            raise ValueError("COMPLETION_SUCCESSOR_HOP_SOURCE_COVERAGE")
        changed = {p: h for p, h in parent.items() if current[p] != h}
        if not changed:
            raise ValueError("COMPLETION_SUCCESSOR_EMPTY_HOP")
        if any(current[p] in seen_hashes[p] for p in changed):
            raise ValueError("COMPLETION_SUCCESSOR_SOURCE_ROLLBACK")
        _verify_completion_proof(root, task, changed, child_ref, read_ref, read_external,
                                 check_live=check_live and position == len(chain)-1, inherited_sources=parent)
        for p in changed:
            seen_hashes[p].add(current[p])
        parent = current
    expected_drift = {p: h for p, h in anchor.items()
                      if p in parent and parent[p] != h}
    if drift != expected_drift:
        raise ValueError("COMPLETION_SUCCESSOR_ANCHOR_DRIFT_OUTSIDE_CLOSURE")


# One explicitly authorized replacement for the current source008 review.
# The pin authenticates scope/identity; the enclosing proof binds final source
# hashes, so no source-hash/authorization-hash cycle is introduced.
SOURCE_REVIEW_REPLACEMENT = {"path": "reports/reuse/full_convergence/generation10/independent_review_replacement_authorization_001.json", "sha256": "305557d66d35574564680d1d16bca179544b1a81eba8c1ec63eb650c2bfc543d"}


def current_source_reviewer_authorized(root, proof_ref, proof, review, read_ref):
    if review.get("full_code_start_authorization") is not None:
        authorization = review["full_code_start_authorization"]
        if authorization in (FULL_CODE_SOURCE016_CURRENT_AUTH, FULL_CODE_SOURCE016_BRIDGE_AUTH):
            return False  # Retained predecessor grants; auth011 is the final grant.
        if authorization not in (FULL_CODE_START_AUTH, FULL_CODE_NEGATIVE_LAYER_AUTH, FULL_CODE_ROOT_METADATA_AUTH, FULL_CODE_FOUR_CREATIONS_AUTH, FULL_CODE_SOURCE013_BRIDGE_AUTH, FULL_CODE_SOURCE014_PREFLIGHT_AUTH, FULL_CODE_SOURCE015_MARKER_AUTH, FULL_CODE_SOURCE016_CURRENT_AUTH, FULL_CODE_SOURCE016_BRIDGE_AUTH, FULL_CODE_SOURCE016_FINAL_AUTH, FULL_CODE_SOURCE017_AUTH, FULL_CODE_SOURCE018_AUTH, FULL_CODE_SOURCE019_AUTH, FULL_CODE_SOURCE020_AUTH):
            return False
        auth = full_code_start_authorization(root, read_ref, authorization)
        if authorization == FULL_CODE_SOURCE016_FINAL_AUTH and not isinstance(review.get("reviewer_thread_id"), str):
            return False
        return (proof.get("full_code_start_authorization", authorization if authorization == FULL_CODE_START_AUTH else None) == authorization
                and proof_ref["path"] == auth["source_successor_path"]
                and proof.get("predecessor") == auth["source_predecessor"]
                and sorted(proof.get("current_sources", {})) == auth["source_paths"]
                and review.get("reviewer") == auth["reviewer"]
                and review.get("reviewer_thread_id") == auth["reviewer_thread_id"])
    if review.get("continuity_admission") is not None:
        auth = codex_authorization(root)
        return (review["continuity_admission"] == CODEX_ADMISSION_AUTH
                and proof_ref["path"] == auth["source_successor_path"]
                and proof.get("predecessor") == auth["source_predecessor"]
                and sorted(proof.get("current_sources", {})) == auth["source_paths"]
                and review.get("reviewer") == auth["reviewer"]
                and review.get("reviewer_thread_id") == auth["reviewer_thread_id"])
    if review.get("reviewer") == "/root/governance_history_audit":
        # These six frozen proof bytes alone used the old reviewer identity.
        # The enclosing consumer first hash-checks proof_ref and review_ref.
        legacy_pins = {
            2: "bbbb1a3df2deca60e3c021adc824e98a0a41a67e25c9bbfcbd540b85e752e24f",
            3: "e0676974221498c241af6cc835de9e86de66ac2520e823e9099c1c0770e2bf40",
            4: "be2e4b7f9454795f3066c2182c6210a8ecf41f44dbf3d6aa1199df3d9dac9df0",
            5: "bccd578b9f5beb34b40fbf34a0acfbd372c7e4e61efd1ea1c3078679ba25b26e",
            6: "9722f1df2173ff1fa3fd7135af67c95f751ad3919ab93998c5f3905035bbd570",
            7: "808a10fb2cb85ff7401425833dc954a8d4e679c64e91ea69cfa46cf2152e6a35",
        }
        for number, digest in legacy_pins.items():
            path = (f"reports/reuse/full_convergence/generation10/"
                    f"continuity_source_successor_revalidation_{number:03}.json")
            predecessor = None if number == 2 else {
                "path": (f"reports/reuse/full_convergence/generation10/"
                         f"continuity_source_successor_revalidation_{number - 1:03}.json"),
                "sha256": legacy_pins[number - 1],
            }
            if (proof_ref == {"path": path, "sha256": digest}
                    and proof.get("predecessor") == predecessor
                    and review.get("reviewer_thread_id") is None
                    and review.get("replacement_authorization") is None):
                return True
        return False
    if review.get("replacement_authorization") != SOURCE_REVIEW_REPLACEMENT:
        return False
    raw = read_ref(root, SOURCE_REVIEW_REPLACEMENT)
    if provenance.sha(raw) != SOURCE_REVIEW_REPLACEMENT["sha256"]:
        raise ValueError("SOURCE_REVIEW_REPLACEMENT_AUTHORIZATION_DRIFT")
    authorization = provenance.strict_json(raw)
    identity = authorization["replacement"]
    return (authorization["kind"] == "USER_AUTHORIZED_FINITE_INDEPENDENT_REVIEW_REPLACEMENT"
            and authorization["review_kind"] == "CURRENT_SOURCE_SUCCESSOR"
            and authorization["task_id"] == "V076_CURRENT_NEXT_CONTINUATION_VALIDATION_REPAIR"
            and proof_ref["path"] == authorization["successor_path"]
            and proof.get("predecessor") == authorization["predecessor"]
            and sorted(proof.get("current_sources", {})) == authorization["source_paths"]
            and review.get("reviewer") == identity["reviewer"]
            and review.get("reviewer_thread_id") == identity["thread_id"])


def verify_source016_document_scope(auth, drift, refs):
    """Keep the source016 admission on its two reviewed paths and first raw chain."""
    if (sorted(drift) != auth.get("changed_source_paths") or len(refs) != 2
            or refs[0] != auth.get("source_document") or ref_key(refs[0]) == ref_key(refs[1])):
        raise ValueError("FULL_CODE_SOURCE016_FINITE_DOCUMENT_SCOPE")


def verify_source016_final_scope(auth, drift, refs):
    """Only the pinned two hops and one fresh-pre-read final hop can complete source016."""
    if (sorted(drift) != auth.get("changed_source_paths")
            or len(refs) != 3 or refs[0] != auth.get("source_document")
            or refs[1] != auth.get("bridge_document")
            or len({ref_key(ref) for ref in refs}) != 3
            or auth.get("predecessor_authorization") != FULL_CODE_SOURCE016_BRIDGE_AUTH):
        raise ValueError("FULL_CODE_SOURCE016_FINAL_DOCUMENT_SCOPE")


SOURCE016_INHERITED_PREIMAGE_PROFILE = "FINITE_SOURCE016_INHERITED_PREIMAGE_V1"


def source016_utc(value):
    if not isinstance(value, str) or not re.fullmatch(
            r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z", value):
        raise ValueError("SOURCE016_BRIDGE_TIME_FORMAT")
    try:
        return datetime.fromisoformat(value.replace("Z", "+00:00"))
    except ValueError as exc:
        raise ValueError("SOURCE016_BRIDGE_TIME_FORMAT") from exc


def verify_source016_inherited_preimage(root, document, read_external, check_live=True):
    """Join two recorded current-content hops through exact inherited MCP reads.

    This does not invent a read before operation 9403 or loosen ordinary
    verify_current_body_chain: the complete reads at 9317/9319 are retained
    operations in the first independently bound document.
    """
    keys = {"format", "authorization", "parent_document", "index", "first_id",
            "last_id", "sources", "new_read_before_first_write",
            "historical_full_code_mcp_status"}
    if (set(document) != keys or document["format"] != SOURCE016_INHERITED_PREIMAGE_PROFILE
            or document["authorization"] != FULL_CODE_SOURCE016_BRIDGE_AUTH
            or document["first_id"] != 9400 or document["last_id"] != 9412
            or document["new_read_before_first_write"] is not False
            or document["historical_full_code_mcp_status"] != "FAIL_UNPROVEN"):
        raise ValueError("SOURCE016_BRIDGE_FINITE_SCHEMA")
    auth_raw = (root / FULL_CODE_SOURCE016_BRIDGE_AUTH["path"]).read_bytes()
    if provenance.sha(auth_raw) != FULL_CODE_SOURCE016_BRIDGE_AUTH["sha256"]:
        raise ValueError("SOURCE016_BRIDGE_AUTHORIZATION_DRIFT")
    auth = provenance.strict_json(auth_raw)
    contract = auth.get("bridge_contract", {})
    paths = auth.get("changed_source_paths")
    auxiliaries = contract.get("auxiliary_paths")
    expected_auxiliaries = [FULL_CODE_SOURCE016_CURRENT_AUTH["path"],
                            FULL_CODE_SOURCE016_BRIDGE_AUTH["path"]]
    if (auth.get("kind") != "USER_AUTHORIZED_FINITE_FULL_CODE_START_REVALIDATION"
            or auth.get("task_id") != "V076_FULL_CODE_MCP_PROVENANCE_CLOSURE"
            or auth.get("predecessor_authorization") != FULL_CODE_SOURCE016_CURRENT_AUTH
            or contract.get("format") != SOURCE016_INHERITED_PREIMAGE_PROFILE
            or contract.get("parent_terminal_read_ids") != [9317, 9319]
            or contract.get("new_read_before_first_write") is not False
            or contract.get("parent_document") != auth.get("source_document")
            or contract.get("interval_first_id") != 9400
            or contract.get("interval_last_id") != 9412
            or contract.get("auxiliary_operation_ids") != [9401, 9402, 9407, 9408]
            or contract.get("changed_operation_ids") != [9403, 9404, 9405, 9406, 9409, 9410, 9411, 9412]
            or auxiliaries != expected_auxiliaries
            or paths != ["tools/product_continuity/current_work_baseline_successor.py",
                         "tools/product_continuity/current_work_baseline_successor_selftest.py"]
            or document["parent_document"] != auth.get("source_document")):
        raise ValueError("SOURCE016_BRIDGE_AUTHORIZED_SCOPE")
    old_auth = (root / FULL_CODE_SOURCE016_CURRENT_AUTH["path"]).read_bytes()
    if provenance.sha(old_auth) != FULL_CODE_SOURCE016_CURRENT_AUTH["sha256"]:
        raise ValueError("SOURCE016_BRIDGE_PREDECESSOR_AUTH_DRIFT")
    specs = document["sources"]
    if (not isinstance(specs, list) or len(specs) != 2
            or [spec.get("path") for spec in specs] != paths
            or any(set(spec) != {"path", "before_sha256", "sha256"} for spec in specs)):
        raise ValueError("SOURCE016_BRIDGE_SOURCE_SCOPE")
    parent = provenance.strict_json(read_external(document["parent_document"]))
    verify_source_document(root, parent, read_external, check_live_sources=False)
    parent_specs = {spec["path"]: spec for spec in parent["sources"]}
    if (set(parent_specs) != set(paths)
            or any(spec["before_sha256"] != parent_specs[spec["path"]]["sha256"]
                   for spec in specs)):
        raise ValueError("SOURCE016_BRIDGE_PARENT_HASH")
    parent_index = provenance.strict_json(read_external(parent["index"]))
    parent_rows = {row["id"]: row for row in parent_index["records"]}
    operations = {path: [] for path in paths}
    terminal_finished = {}
    for path, oid in zip(paths, (9317, 9319)):
        row = parent_rows.get(oid)
        if not isinstance(row, dict) or row.get("tool") != "read_file":
            raise ValueError("SOURCE016_BRIDGE_TERMINAL_READ")
        request = provenance.strict_json(read_external(row["request"]))
        response = provenance.strict_json(read_external(row["response"]))
        metadata = provenance.strict_json(read_external(row["metadata"]))
        data = provenance.rpc_pair(request, response, row.get("transport_http_observed"))
        content = provenance.complete_read_content(request["params"]["arguments"], data)
        if (request.get("id") != oid or request["params"].get("name") != "read_file"
                or request["params"]["arguments"].get("path") != "res://" + path
                or data.get("path") != "res://" + path
                or provenance.sha(content.encode("utf-8")) != parent_specs[path]["sha256"]):
            raise ValueError("SOURCE016_BRIDGE_TERMINAL_IDENTITY")
        terminal_finished[path] = source016_utc(metadata["finished_utc"])
        operations[path].append({"request": request, "response": response})
    index = provenance.strict_json(read_external(document["index"]))
    rows = index.get("records", [])
    if ([row.get("id") for row in rows] != list(range(9400, 9413))
            or any(type(row.get("id")) is not int for row in rows)):
        raise ValueError("SOURCE016_BRIDGE_COMPLETE_INDEX")
    expected = {
        9400: ("get_project_info", None),
        9401: ("write_file", expected_auxiliaries[0]),
        9402: ("read_file", expected_auxiliaries[0]),
        9403: ("write_file", paths[0]),
        9404: ("read_file", paths[0]),
        9405: ("write_file", paths[1]),
        9406: ("read_file", paths[1]),
        9407: ("write_file", expected_auxiliaries[1]),
        9408: ("read_file", expected_auxiliaries[1]),
        9409: ("write_file", paths[0]),
        9410: ("read_file", paths[0]),
        9411: ("write_file", paths[1]),
        9412: ("read_file", paths[1]),
    }
    auxiliary_operations = {path: [] for path in expected_auxiliaries}
    previous_finished = None
    for row in rows:
        oid = row["id"]
        name, path = expected[oid]
        if (set(row) != {"id", "tool", "transport_http_observed", "request", "response", "metadata"}
                or row["tool"] != name or row["transport_http_observed"] != 200):
            raise ValueError("SOURCE016_BRIDGE_OPERATION_SCOPE")
        request_raw = read_external(row["request"])
        response_raw = read_external(row["response"])
        request = provenance.strict_json(request_raw)
        response = provenance.strict_json(response_raw)
        metadata = provenance.strict_json(read_external(row["metadata"]))
        metadata_keys = {"id", "method", "tool", "http_status", "started_utc",
                         "finished_utc", "endpoint", "request_sha256",
                         "response_sha256", "response_bytes", "project_root"}
        if (set(metadata) != metadata_keys
                or type(metadata.get("id")) is not int or metadata["id"] != oid
                or metadata.get("method") != "tools/call" or metadata.get("tool") != name
                or type(metadata.get("http_status")) is not int or metadata["http_status"] != 200
                or metadata.get("request_sha256") != row["request"]["sha256"]
                or metadata.get("response_sha256") != row["response"]["sha256"]
                or type(metadata.get("response_bytes")) is not int
                or metadata["response_bytes"] != len(response_raw)
                or metadata.get("endpoint") != "http://127.0.0.1:23207/mcp"
                or Path(metadata.get("project_root", "")).resolve() != root.resolve()
                or source016_utc(metadata.get("started_utc"))
                   > source016_utc(metadata.get("finished_utc"))
                or (previous_finished is not None
                    and source016_utc(metadata["started_utc"]) < previous_finished)):
            raise ValueError("SOURCE016_BRIDGE_TRANSPORT_METADATA")
        previous_finished = source016_utc(metadata["finished_utc"])
        if oid in (9403, 9405) and source016_utc(metadata["started_utc"]) < terminal_finished[path]:
            raise ValueError("SOURCE016_BRIDGE_CROSS_DOCUMENT_TIME")
        if (request != {"jsonrpc": "2.0", "id": oid, "method": "tools/call",
                        "params": {"name": name, "arguments": request.get("params", {}).get("arguments")}}
                or response.get("id") != oid):
            raise ValueError("SOURCE016_BRIDGE_RAW_IDENTITY")
        data = provenance.rpc_pair(request, response, 200)
        arguments = request["params"]["arguments"]
        if oid == 9400:
            if (arguments != {} or data.get("project_identity") != PROJECT_IDENTITY
                    or Path(data.get("project_root", "")).resolve() != root.resolve()):
                raise ValueError("SOURCE016_BRIDGE_PROJECT_IDENTITY")
            continue
        allowed_argument_sets = ({"path", "content"},) if name == "write_file" else (
            {"path"}, {"path", "max_chars"})
        if (arguments.get("path") != "res://" + path or data.get("path") != "res://" + path
                or set(arguments) not in allowed_argument_sets):
            raise ValueError("SOURCE016_BRIDGE_TARGET_OR_ARGUMENTS")
        (auxiliary_operations if path in auxiliary_operations else operations)[path].append(
            {"request": request, "response": response})
    for path, pinned in zip(expected_auxiliaries,
                            (FULL_CODE_SOURCE016_CURRENT_AUTH, FULL_CODE_SOURCE016_BRIDGE_AUTH)):
        result = provenance.verify_current_body_chain(path, None, auxiliary_operations[path])
        if result["sha256"] != pinned["sha256"]:
            raise ValueError("SOURCE016_BRIDGE_AUXILIARY_CONTENT")
        if check_live and provenance.sha((root / path).read_bytes()) != pinned["sha256"]:
            raise ValueError("SOURCE016_BRIDGE_AUXILIARY_LIVE_DRIFT")
    results = {}
    for spec in specs:
        path = spec["path"]
        result = provenance.verify_current_body_chain(path, spec["before_sha256"], operations[path])
        if (result["sha256"] != spec["sha256"] or len(result["transitions"]) != 2
                or result["transitions"][0]["after_sha256"]
                   != contract["first_current_readback_sha256"][path]):
            raise ValueError("SOURCE016_BRIDGE_CONTENT")
        if check_live and provenance.sha((root / path).read_bytes()) != spec["sha256"]:
            raise ValueError("SOURCE016_BRIDGE_LIVE_DRIFT")
        results[path] = result
    return {"sources": results, "unknown_transport_ids": [],
            "status": "FINITE_SOURCE016_CURRENT_CONTENT_NOT_HISTORICAL_PROVENANCE"}


def verify_ordered_tool_documents(root, proof_ref, proof, drift, inherited, read_ref, read_external, check_live):
    authorization = proof.get("full_code_start_authorization")
    if authorization in (FULL_CODE_SOURCE016_CURRENT_AUTH, FULL_CODE_SOURCE016_BRIDGE_AUTH):
        raise ValueError("FULL_CODE_SOURCE016_AUTH_SUPERSEDED")
    if authorization not in (FULL_CODE_START_AUTH, FULL_CODE_NEGATIVE_LAYER_AUTH, FULL_CODE_ROOT_METADATA_AUTH, FULL_CODE_FOUR_CREATIONS_AUTH, FULL_CODE_SOURCE013_BRIDGE_AUTH, FULL_CODE_SOURCE014_PREFLIGHT_AUTH, FULL_CODE_SOURCE015_MARKER_AUTH, FULL_CODE_SOURCE016_CURRENT_AUTH, FULL_CODE_SOURCE016_BRIDGE_AUTH, FULL_CODE_SOURCE016_FINAL_AUTH, FULL_CODE_SOURCE017_AUTH, FULL_CODE_SOURCE018_AUTH, FULL_CODE_SOURCE019_AUTH, FULL_CODE_SOURCE020_AUTH):
        raise ValueError("FULL_CODE_START_ORDERED_DOCUMENT_SCOPE")
    auth = full_code_start_authorization(root, read_ref, authorization)
    if (proof_ref["path"] != auth["source_successor_path"] or proof.get("predecessor") != auth["source_predecessor"]
            or inherited is None):
        raise ValueError("FULL_CODE_START_ORDERED_DOCUMENT_SCOPE")
    if authorization == FULL_CODE_SOURCE018_AUTH:
        verify_source018_authorization_contract(root, auth, read_ref)
    if authorization == FULL_CODE_SOURCE019_AUTH:
        verify_source019_authorization_contract(root, auth, read_ref)
    if authorization == FULL_CODE_SOURCE020_AUTH:
        verify_source020_authorization_contract(root, auth, read_ref)
    refs = proof.get("source_documents")
    if not isinstance(refs, list) or not refs or len({ref_key(r) for r in refs}) != len(refs):
        raise ValueError("FULL_CODE_START_ORDERED_DOCUMENT_IDENTITY")
    if authorization in (FULL_CODE_SOURCE016_CURRENT_AUTH, FULL_CODE_SOURCE016_BRIDGE_AUTH):
        verify_source016_document_scope(auth, drift, refs)
    if authorization == FULL_CODE_SOURCE016_FINAL_AUTH:
        verify_source016_final_scope(auth, drift, refs)
        auth_document_ref = proof.get("authorization_source_document")
        if not isinstance(auth_document_ref, dict):
            raise ValueError("FULL_CODE_SOURCE016_FINAL_AUTH_WRITE_SCOPE")
        auth_document = provenance.strict_json(read_external(auth_document_ref))
        if (set(auth_document) != {"index", "first_id", "last_id", "sources",
                                  "historical_full_code_mcp_status"}
                or auth_document["first_id"] != 9413 or auth_document["last_id"] != 9414
                or auth_document["sources"] != [{
                    "path": FULL_CODE_SOURCE016_FINAL_AUTH["path"],
                    "before_sha256": None,
                    "sha256": FULL_CODE_SOURCE016_FINAL_AUTH["sha256"]}]):
            raise ValueError("FULL_CODE_SOURCE016_FINAL_AUTH_WRITE_SCOPE")
        verify_source_document(root, auth_document, read_external, check_live_sources=check_live)
    if authorization in (FULL_CODE_SOURCE017_AUTH, FULL_CODE_SOURCE018_AUTH, FULL_CODE_SOURCE019_AUTH, FULL_CODE_SOURCE020_AUTH):
        current_preflight = {
            FULL_CODE_SOURCE017_AUTH["path"]: PREFLIGHT017_CURRENT_AUDIT,
            FULL_CODE_SOURCE018_AUTH["path"]: PREFLIGHT018_CURRENT_PLAYABLE_STAGE,
            FULL_CODE_SOURCE019_AUTH["path"]: PREFLIGHT019_CURRENT_DECK_FEEDBACK,
            FULL_CODE_SOURCE020_AUTH["path"]: PREFLIGHT019_CURRENT_DECK_FEEDBACK,
        }[authorization["path"]]
        previous_authorization = {
            FULL_CODE_SOURCE017_AUTH["path"]: FULL_CODE_SOURCE016_FINAL_AUTH,
            FULL_CODE_SOURCE018_AUTH["path"]: FULL_CODE_SOURCE017_AUTH,
            FULL_CODE_SOURCE019_AUTH["path"]: FULL_CODE_SOURCE018_AUTH,
            FULL_CODE_SOURCE020_AUTH["path"]: FULL_CODE_SOURCE019_AUTH,
        }[authorization["path"]]
        auth_source_document = {
            FULL_CODE_SOURCE017_AUTH["path"]: FULL_CODE_SOURCE017_AUTH_SOURCE_DOCUMENT,
            FULL_CODE_SOURCE018_AUTH["path"]: FULL_CODE_SOURCE018_AUTH_SOURCE_DOCUMENT,
            FULL_CODE_SOURCE019_AUTH["path"]: FULL_CODE_SOURCE019_AUTH_SOURCE_DOCUMENT,
            FULL_CODE_SOURCE020_AUTH["path"]: FULL_CODE_SOURCE020_AUTH_SOURCE_DOCUMENT,
        }[authorization["path"]]
        error_prefix = {
            FULL_CODE_SOURCE017_AUTH["path"]: "FULL_CODE_SOURCE017",
            FULL_CODE_SOURCE018_AUTH["path"]: "FULL_CODE_SOURCE018",
            FULL_CODE_SOURCE019_AUTH["path"]: "FULL_CODE_SOURCE019",
            FULL_CODE_SOURCE020_AUTH["path"]: "FULL_CODE_SOURCE020",
        }[authorization["path"]]
        if (auth.get("preflight") != current_preflight
                or auth.get("predecessor_authorization") != previous_authorization
                or (authorization == FULL_CODE_SOURCE018_AUTH
                    and auth.get("source_predecessor") != SOURCE017_CURRENT_CONTENT)
                or (authorization == FULL_CODE_SOURCE019_AUTH
                    and auth.get("source_predecessor") != SOURCE018_CURRENT_CONTENT)
                or (authorization == FULL_CODE_SOURCE020_AUTH
                    and auth.get("source_predecessor") != SOURCE019_CURRENT_CONTENT)
                or sorted(drift) != auth.get("changed_source_paths")):
            raise ValueError(error_prefix + "_FINITE_SCOPE")
        auth_document_ref = proof.get("authorization_source_document")
        if auth_document_ref != auth_source_document:
            raise ValueError(error_prefix + "_AUTH_WRITE_SCOPE")
        auth_document = provenance.strict_json(read_external(auth_document_ref))
        auth_spec = {"path": authorization["path"], "before_sha256": None,
                     "sha256": authorization["sha256"]}
        if (set(auth_document) != {"index", "first_id", "last_id", "sources",
                                   "historical_full_code_mcp_status"}
                or auth_document["sources"] != [auth_spec]
                or auth_document["historical_full_code_mcp_status"] != "FAIL_UNPROVEN"):
            raise ValueError(error_prefix + "_AUTH_WRITE_SCOPE")
        auth_index = provenance.strict_json(read_external(auth_document["index"]))
        rows = auth_index.get("records", [])
        if (not isinstance(rows, list) or len(rows) != 3
                or any(not isinstance(row, dict) for row in rows)
                or [row.get("tool") for row in rows] != ["get_project_info", "write_file", "read_file"]
                or type(auth_document["first_id"]) is not int
                or type(auth_document["last_id"]) is not int
                or [row.get("id") for row in rows[1:]]
                   != [auth_document["first_id"], auth_document["last_id"]]
                or type(rows[0].get("id")) is not int
                or rows[0]["id"] >= auth_document["first_id"]
                 or auth_document["last_id"] != auth_document["first_id"] + 1):
            raise ValueError(error_prefix + "_AUTH_WRITE_INTERVAL")
        verify_source_document(root, auth_document, read_external, check_live_sources=check_live)
    state, touched = dict(inherited), set()
    for ref in refs:
        doc = provenance.strict_json(read_external(ref))
        if authorization == FULL_CODE_SOURCE016_BRIDGE_AUTH and ref == refs[1]:
            if (doc.get("format") != SOURCE016_INHERITED_PREIMAGE_PROFILE
                    or doc.get("authorization") != FULL_CODE_SOURCE016_BRIDGE_AUTH
                    or doc.get("parent_document") != refs[0]
                    or doc.get("first_id") != 9400 or doc.get("last_id") != 9412):
                raise ValueError("FULL_CODE_SOURCE016_BRIDGE_DOCUMENT_REQUIRED")
        if authorization == FULL_CODE_SOURCE016_FINAL_AUTH:
            if ref == refs[1] and (doc.get("format") != SOURCE016_INHERITED_PREIMAGE_PROFILE
                                   or doc.get("authorization") != FULL_CODE_SOURCE016_BRIDGE_AUTH
                                   or doc.get("parent_document") != refs[0]):
                raise ValueError("FULL_CODE_SOURCE016_FINAL_BRIDGE_REQUIRED")
            if ref == refs[2]:
                contract = auth.get("final_document_contract", {})
                if (doc.get("format") is not None
                        or doc.get("first_id") != contract.get("first_id")
                        or doc.get("last_id") != contract.get("last_id")
                        or contract.get("project_info_id") != 9415
                        or contract.get("new_read_before_first_write") is not True
                        or [s.get("path") for s in doc.get("sources", [])]
                           != contract.get("source_paths")
                        or {s["path"]: s["before_sha256"] for s in doc["sources"]}
                           != contract.get("before_sha256")):
                    raise ValueError("FULL_CODE_SOURCE016_FINAL_ORDINARY_SCOPE")
                index = provenance.strict_json(read_external(doc["index"]))
                rows = index.get("records", [])
                if ([row.get("id") for row in rows] != list(range(9415, 9422))
                        or [row.get("tool") for row in rows]
                           != ["get_project_info", *contract.get("exact_tools", [])]):
                    raise ValueError("FULL_CODE_SOURCE016_FINAL_ORDINARY_INDEX")
        verify_source_document(root, doc, read_external,
                               check_live_sources=check_live and
                               (authorization != FULL_CODE_SOURCE016_FINAL_AUTH or ref == refs[-1]))
        for spec in doc["sources"]:
            path = spec["path"]
            if path not in drift or spec["before_sha256"] != state.get(path):
                raise ValueError("FULL_CODE_START_ORDERED_SOURCE_GAP")
            state[path] = spec["sha256"]
            touched.add(path)
    if touched != set(drift) or state != proof["current_sources"]:
        raise ValueError("FULL_CODE_START_ORDERED_SOURCE_COVERAGE")
    transitions = proof["source_transitions"]
    expected = [{"path":p,"documents":refs} for p in sorted(drift)]
    if transitions != expected:
        raise ValueError("FULL_CODE_START_ORDERED_TRANSITION_COVERAGE")
    return ({p:{"path":p,"before_sha256":drift[p],"sha256":state[p]} for p in drift},
            {p:state[p] for p in drift})


def _verify_completion_proof(root, task, drift, ref, read_ref, read_external,
                             check_live=True, inherited_sources=None):
    if task["task_id"] != "V076_CURRENT_NEXT_CONTINUATION_VALIDATION_REPAIR" or task["completion"] != COMPLETION_ANCHOR:
        raise ValueError("COMPLETION_SUCCESSOR_FIXED_TASK_ANCHOR")
    if ref is None:
        raise ValueError("COMPLETION_CURRENT_SOURCE_SUCCESSOR_REQUIRED")
    proof = provenance.strict_json(read_ref(root, ref))
    if (proof.get("kind") != "CURRENT_IMPLEMENTATION_SUCCESSOR_NOT_TASK_RECOMPLETION"
            or proof.get("completion_anchor") != COMPLETION_ANCHOR
            or proof.get("historical_full_code_mcp_status") != "FAIL_UNPROVEN"
            or any(proof.get(k) is not False for k in ("required_gate_complete", "human_green", "production_green"))):
        raise ValueError("COMPLETION_SUCCESSOR_IDENTITY")
    authorization = {"path": "reports/reuse/full_convergence/generation10/commercial_slice_layered_authorization_001.json", "sha256": "73add2b32c712381bde1b0f9fa267c65c08ed413a26274bdd71547d306cdc2b2"}
    if proof.get("authorization") != authorization:
        raise ValueError("COMPLETION_SUCCESSOR_AUTHORIZATION")
    read_ref(root, authorization)
    transitions = proof.get("source_transitions")
    if not isinstance(transitions, list) or len(transitions) != len(drift):
        raise ValueError("COMPLETION_SUCCESSOR_DRIFT_COVERAGE")
    expected = {path: {"path": path, "before_sha256": sha,
                      "sha256": proof["current_sources"][path]}
                for path, sha in drift.items()}
    observed, proven_dependencies = {}, {}
    if (ref["path"] in ("reports/reuse/full_convergence/generation10/continuity_source_successor_revalidation_017.json",
                         "reports/reuse/full_convergence/generation10/continuity_source_successor_revalidation_018.json",
                         "reports/reuse/full_convergence/generation10/continuity_source_successor_revalidation_019.json",
                         "reports/reuse/full_convergence/generation10/continuity_source_successor_revalidation_020.json")
            or proof.get("full_code_start_authorization") in (FULL_CODE_SOURCE017_AUTH, FULL_CODE_SOURCE018_AUTH, FULL_CODE_SOURCE019_AUTH, FULL_CODE_SOURCE020_AUTH)):
        if not isinstance(proof.get("source_documents"), list) or not proof["source_documents"]:
            prefix = ("FULL_CODE_SOURCE017" if proof.get("full_code_start_authorization") == FULL_CODE_SOURCE017_AUTH
                      else "FULL_CODE_SOURCE020" if proof.get("full_code_start_authorization") == FULL_CODE_SOURCE020_AUTH
                      else "FULL_CODE_SOURCE019" if proof.get("full_code_start_authorization") == FULL_CODE_SOURCE019_AUTH
                      else "FULL_CODE_SOURCE018")
            raise ValueError(prefix + "_ORDERED_DOCUMENTS_REQUIRED")
    if proof.get("source_documents") is not None:
        observed, proven_dependencies = verify_ordered_tool_documents(root, ref, proof, drift, inherited_sources,
            read_ref, read_external, check_live)
    else:
        for transition in transitions:
            if set(transition) != {"path", "chain"} or transition["path"] not in drift or transition["path"] in observed:
                raise ValueError("COMPLETION_SUCCESSOR_DUPLICATE_TRANSITION")
            document = provenance.strict_json(read_external(transition["chain"]))
            verify_source_document(root, document, read_external, check_live_sources=check_live)
            for spec in document["sources"]:
                if inherited_sources is not None and spec != expected.get(spec["path"]):
                    raise ValueError("COMPLETION_SUCCESSOR_INTERLEAVED_PREIMAGE_CONFLICT")
                if spec["sha256"] != proof["current_sources"].get(spec["path"]):
                    raise ValueError("COMPLETION_SUCCESSOR_UNREVIEWED_INTERLEAVED_SOURCE")
                proven_dependencies[spec["path"]] = spec["sha256"]
                if spec["path"] == transition["path"]:
                    observed[spec["path"]] = spec
    if observed != expected:
        raise ValueError("COMPLETION_SUCCESSOR_EXACT_DRIFT_REQUIRED")
    required = {"tools/product_continuity/current_work_continuation.py", "tools/product_continuity/current_work_baseline_successor.py",
                "tools/product_continuity/current_work_baseline_successor_selftest.py", "tools/v076/v076_full_code_mcp_provenance.py",
                "tools/v076/v076_full_code_mcp_provenance_selftest.py", "tools/product_continuity/current_work_development_lane_selftest.py"}
    expected_proven = proof["current_sources"] if inherited_sources is None else {p: proof["current_sources"][p] for p in drift}
    if set(proof["current_sources"]) != required or proven_dependencies != expected_proven:
        raise ValueError("COMPLETION_SUCCESSOR_REVIEW_SOURCE_COVERAGE")
    for path, sha in proof["current_sources"].items():
        ref_key({"path": path, "sha256": sha})
        if check_live:
            read_ref(root, {"path": path, "sha256": sha})
    review = provenance.strict_json(read_external(proof["independent_direct_review"]))
    if (review.get("source_sha256") != proof["current_sources"]
            or review.get("status") != "PASS_SCOPED_CURRENT_SOURCE_REVIEW"
            or not current_source_reviewer_authorized(root, ref, proof, review, read_ref)
            or not review.get("findings_checked") or review.get("unresolved_blockers") != []):
        raise ValueError("COMPLETION_SUCCESSOR_INDEPENDENT_REVIEW_REQUIRED")
    checked = set()
    for ref in proof.get("direct_checks", []):
        check = provenance.strict_json(read_external(ref))
        path = Path(check["source"]["path"]).resolve().relative_to(root.resolve()).as_posix()
        if (path in checked or check["source"]["sha256"] != proof["current_sources"].get(path)
                or type(check.get("exit_code")) is not int or check["exit_code"] != 0 or check.get("stderr") != ""):
            raise ValueError("COMPLETION_SUCCESSOR_DIRECT_CHECK_IDENTITY")
        report = provenance.strict_json(check["stdout"].encode())
        if (report.get("status") != "PASS" or type(report.get("failure_count")) is not int or report["failure_count"] != 0
                or report.get("failures") != [] or type(report.get("case_count")) is not int
                or report["case_count"] < (156 if "provenance" in path else 50)
                or len(report.get("cases", [])) != report["case_count"]
                or any(row.get("pass") is not True for row in report["cases"])):
            raise ValueError("COMPLETION_SUCCESSOR_DIRECT_CHECK_FAILED")
        checked.add(path)
    if checked != {"tools/v076/v076_full_code_mcp_provenance_selftest.py", "tools/product_continuity/current_work_baseline_successor_selftest.py"}:
        raise ValueError("COMPLETION_SUCCESSOR_DIRECT_CHECK_COVERAGE")


LEGACY_RAW_INDEX = {"path": "D:/ss-v076-commercial-slice-goal-001-20260905/mcp-raw-index-through-0304-001.json", "sha256": "318d0007a27e8f6ee8db92fa23fae8798550a8dd95da735a169e327f2b555cbf"}
LEGACY_TRACE = {"path": "D:/ss-v076-commercial-slice-goal-001-20260905/commodity-real-tool-trace-completion-001.json", "sha256": "7019cea371c696d626e0b1666efc5f6c89b2a8154c6f4f8698e586d7525c2fa6"}


def legacy_trace_validator(document, index, read_external):
    """One recovered bounded transcript, not a policy to accept unknown HTTP."""
    if document["index"] != LEGACY_RAW_INDEX or document["legacy_trace"] != LEGACY_TRACE:
        raise ValueError("SOURCE_CHAIN_LEGACY_TRACE_NOT_REVIEWED")
    trace = provenance.strict_json(read_external(LEGACY_TRACE))
    ids = [180, *range(186, 257)]
    if (trace.get("scope", {}).get("rpc_ids") != ids or trace.get("failures") != []
            or trace.get("global_mcp_gate") != "FAIL_UNPROVEN"
            or trace.get("transport_http_status") != "UNKNOWN_NOT_INFERRED"):
        raise ValueError("SOURCE_CHAIN_LEGACY_TRACE_SCOPE")
    records, groups, operations = {}, {}, {}
    for record in trace["original_records"]:
        raw = provenance.strict_json(read_external(narrow_ref(record["raw"])))
        if (raw.get("type") != "response_item" or raw["payload"].get("type") != record["type"]
                or raw["payload"].get("call_id") != record["call_id"]
                or raw.get("timestamp") != record["recorded_timestamp"] or record["line"] in records):
            raise ValueError("SOURCE_CHAIN_ACTUAL_TOOL_RECORD_MISMATCH")
        records[record["line"]] = (record, raw)
    if len(records) != 28:
        raise ValueError("SOURCE_CHAIN_ACTUAL_TOOL_RECORD_COVERAGE")
    for group in trace["tool_call_groups"]:
        cid = group["actual_tool_call_id"]
        if cid in groups:
            raise ValueError("SOURCE_CHAIN_DUPLICATE_REAL_CALL")
        inp, out = records[group["input_line"]], records[group["output_line"]]
        if (inp[0]["type"] != "custom_tool_call" or out[0]["type"] != "custom_tool_call_output"
                or inp[0]["call_id"] != cid or out[0]["call_id"] != cid
                or inp[0]["raw"] != group["input"] or out[0]["raw"] != group["output"]
                or inp[0]["recorded_timestamp"] > out[0]["recorded_timestamp"]):
            raise ValueError("SOURCE_CHAIN_REAL_CALL_PAIR_MISMATCH")
        groups[cid] = group
    helper_ref = narrow_ref(trace["references"]["commodity-real-client-definition-association-001.json"])
    helper = provenance.strict_json(read_external(helper_ref))
    for record in helper["actual_source_records"]:
        raw = provenance.strict_json(read_external(narrow_ref(record["raw"])))
        if (raw["payload"].get("type") != "custom_tool_call" or raw["payload"].get("call_id") != record["call_id"]
                or raw.get("timestamp") != record["recorded_timestamp"]):
            raise ValueError("SOURCE_CHAIN_ACTUAL_HELPER_RECORD_MISMATCH")
    indexed = {row["id"]: row for row in index["records"]}
    for op in trace["operations"]:
        oid = op["id"]
        if oid in operations or oid not in ids:
            raise ValueError("SOURCE_CHAIN_LEGACY_OPERATION_COVERAGE")
        group = groups[op["actual_tool_call_id"]]
        if (oid not in group["rpc_ids"] or op["http_status"] is not None
                or op["request"] != indexed[oid]["request"] or op["response"] != indexed[oid]["response"]
                or op["tool"] != indexed[oid]["tool"] or op["actual_input"] != group["input"]
                or op["actual_output"] != group["output"]):
            raise ValueError("SOURCE_CHAIN_LEGACY_OPERATION_BINDING")
        read_external(narrow_ref(op["request"]))
        read_external(narrow_ref(op["response"]))
        operations[oid] = op
    if sorted(operations) != ids:
        raise ValueError("SOURCE_CHAIN_LEGACY_OPERATION_COVERAGE")
    def verified(row, request, response):
        op = operations.get(row["id"])
        return bool(op and row["transport_http_observed"] is None
                    and narrow_ref(row["request"]) == narrow_ref(op["request"])
                    and narrow_ref(row["response"]) == narrow_ref(op["response"]))
    return verified


def responsive_rows_complete(rows):
    expected = {"width_480", "width_640", "width_660", "width_900", "1366x768", "1600x960", "1920x1080"}
    return (all(isinstance(row, dict) for row in rows) and {row.get("label") for row in rows} == expected
            and len(rows) == len(expected) and all(row.get("green") is True and row.get("population_green") is True
                and row.get("transition_green") is True and row.get("runtime_size") == row.get("requested_size")
                and isinstance(row.get("runtime_size"), str) for row in rows))


def affected_rows_complete(target, rows):
    if not isinstance(rows, list) or not rows or not all(isinstance(row, dict) for row in rows):
        return False
    if "commodity" in target:
        sizes = {"(1366, 768)": (1366, 768), "(1600, 960)": (1600, 960), "(1920, 1080)": (1920, 1080)}
        expected = {(size, phase) for size in sizes for phase in ("empty", "loaded", "commodity_tab", "returned_hand")}
        if len(rows) != 12 or {(row.get("viewport"), row.get("phase")) for row in rows} != expected:
            return False
        controls = {"CommandRow", "CommercialMenuButton", "CurrentActionConfirmButton", "DockPanel", "FinishMaintenanceButton", "Header", "LockButton"}
        for row in rows:
            geometry = row.get("geometry")
            if not isinstance(geometry, dict) or not controls <= set(geometry) or not isinstance(row.get("minimums"), dict) or not row["minimums"]:
                return False
            for name in controls:
                rect = geometry[name]
                if (not isinstance(rect, dict) or set(rect) != {"x", "y", "width", "height"}
                        or any(type(value) not in (int, float) or not math.isfinite(value) for value in rect.values())
                        or rect["x"] < -1 or rect["y"] < -1 or rect["width"] <= 0 or rect["height"] <= 0
                        or rect["x"] + rect["width"] > sizes[row["viewport"]][0] + 1
                        or rect["y"] + rect["height"] > sizes[row["viewport"]][1] + 1):
                    return False
        return True
    states = {row.get("state") for row in rows}
    required = {"drawer_explicit_collapse", "drawer_handle", "expanded_outside_map", "target_card", "track_card"}
    if not required <= states or not {"collapsed_map_%02d" % i for i in range(20)} <= states:
        return False
    cards = [row for row in rows if row.get("state") == "track_card"]
    return bool(cards) and all(type(row.get("activated_count")) is int and row["activated_count"] == 1
                              and row.get("dispatch_route") == "viewport.push_input" for row in cards)


# One reviewed, retained role-wrapper transcript. No generic wrapper or unknown
# HTTP admission: the old exact status code was not recorded by that wrapper.
FINITE_WRAPPER_PROFILE = "FINITE_ROLE_WRAPPER_CURRENT_CONTENT_V1"
FINITE_WRAPPER_AUTH = {"path": "reports/reuse/full_convergence/generation10/finite_wrapper_current_content_authorization_002.json", "sha256": "43fa82b1fb3b323f126e0d043f24c97a869bf190074c25b3653ae5f3eea2eb4d"}
FINITE_WRAPPER_LINES = (
    ("project", "get_project_info", (15351, 15353, 15354)),
    ("menu_before", "read_file", (15358, 15360, 15361)),
    ("menu_patch", "patch_script", (15379, 15381, 15382)),
    ("menu_after", "read_file", (15386, 15388, 15389)),
    ("test_before", "read_file", (15423, 15425, 15426)),
    ("test_patch", "patch_script", (15438, 15440, 15441)),
    ("test_middle", "read_file", (15528, 15530, 15531)),
    ("test_write", "write_file", (15699, 15701, 15703, 15704, 15706)),
    ("test_after", "read_file", (15710, 15712, 15713)),
)


def verify_finite_wrapper_source_document(root, document, read_external, check_live=True):
    """Accept current bytes for exactly two files, not historical authorship."""
    if set(document) != {"format", "authorization", "sources", "historical_full_code_mcp_status"}:
        raise ValueError("FINITE_WRAPPER_DOCUMENT_SCHEMA")
    if document["format"] != FINITE_WRAPPER_PROFILE or document["authorization"] != FINITE_WRAPPER_AUTH:
        raise ValueError("FINITE_WRAPPER_AUTHORIZATION_REFERENCE")
    auth_raw = (root / FINITE_WRAPPER_AUTH["path"]).read_bytes()
    if provenance.sha(auth_raw) != FINITE_WRAPPER_AUTH["sha256"]:
        raise ValueError("FINITE_WRAPPER_AUTHORIZATION_DRIFT")
    auth = provenance.strict_json(auth_raw)
    if (auth.get("kind") != "USER_AUTHORIZED_FINITE_WRAPPER_CURRENT_CONTENT_ADMISSION"
            or auth.get("status") != "CURRENT_CONTENT_ONLY_NOT_HISTORICAL_PROVENANCE"
            or auth.get("historical_full_code_mcp_status") != "FAIL_UNPROVEN"
            or auth.get("http_status_exact") != "UNKNOWN_NOT_RECORDED"
            or auth.get("future_files_authorized") is not False
            or document["historical_full_code_mcp_status"] != "FAIL_UNPROVEN"
            or document["sources"] != auth.get("sources")):
        raise ValueError("FINITE_WRAPPER_SCOPE")
    if (auth.get("reviewer") != "/root/finite_profile_independent_review"
            or auth.get("reviewer_thread_id") != "01a0e0f0-f0c2-7202-9a7f-ff4cbef838ba"
            or auth.get("independent_review_required") is not True):
        raise ValueError("FINITE_WRAPPER_REVIEW_IDENTITY")
    identity_path = Path(auth.get("reviewer_identity_session_path", ""))
    if not identity_path.is_file():
        raise ValueError("FINITE_WRAPPER_REVIEW_SESSION_MISSING")
    with identity_path.open("rb") as identity_stream:
        reviewer_meta = provenance.strict_json(identity_stream.readline())
    reviewer_payload = reviewer_meta.get("payload", {})
    if (reviewer_meta.get("type") != "session_meta"
            or reviewer_payload.get("id") != auth["reviewer_thread_id"]
            or reviewer_payload.get("agent_path") != auth["reviewer"]
            or reviewer_payload.get("thread_source") != "subagent"
            or reviewer_payload.get("parent_thread_id") != auth["session_id"]):
        raise ValueError("FINITE_WRAPPER_REVIEW_SESSION_IDENTITY")
    wrapper = auth["wrapper"]
    if wrapper != {"path": "tools/invoke_role_godot_mcp.ps1", "sha256": "251ad82d40984b71359dfc7c1725727554d5cf7e8bc14ed421d43c3f74ee33a8"}:
        raise ValueError("FINITE_WRAPPER_WRAPPER_IDENTITY")
    if provenance.sha((root / wrapper["path"]).read_bytes()) != wrapper["sha256"]:
        raise ValueError("FINITE_WRAPPER_WRAPPER_DRIFT")
    trace = provenance.strict_json(read_external(auth["trace"]))
    if (trace.get("format") != "FINITE_ROLE_WRAPPER_SESSION_CONTENT_TRACE_V1"
            or trace.get("wrapper") != wrapper
            or trace.get("project_identity") != PROJECT_IDENTITY
            or Path(trace.get("project_root", "")).resolve() != root.resolve()
            or trace.get("http_status_exact") != "UNKNOWN_NOT_RECORDED"
            or trace.get("successful_http_range") != "INFERRED_2XX_FROM_EXIT0_AND_WRAPPER_CODE"
            or len(trace.get("groups", [])) != len(FINITE_WRAPPER_LINES)):
        raise ValueError("FINITE_WRAPPER_TRACE_SCOPE")
    index = provenance.strict_json(read_external(trace["session_index"]))
    session_path = Path(index["session_path"])
    if (index.get("session_id") != auth.get("session_id") or not session_path.is_file()):
        raise ValueError("FINITE_WRAPPER_SESSION_IDENTITY")
    originals = session_path.read_bytes().splitlines()
    indexed = {}
    for item in index["records"]:
        line = item["line"]
        if (type(line) is not int or line in indexed or line < 1 or line > len(originals)):
            raise ValueError("FINITE_WRAPPER_SESSION_LINE_IDENTITY")
        raw = read_external({k: item[k] for k in ("path", "sha256")})
        if raw != originals[line - 1] or len(raw) != item["size_bytes"]:
            raise ValueError("FINITE_WRAPPER_SESSION_LINE_DRIFT")
        indexed[line] = provenance.strict_json(raw)
    expected_lines = {line for _, _, lines in FINITE_WRAPPER_LINES for line in lines}
    expected_lines.update({15365, 15367, 15368})  # Retain the failed pre-request attempt.
    if set(indexed) != expected_lines or len(indexed) != 32:
        raise ValueError("FINITE_WRAPPER_SESSION_COVERAGE")
    groups = {}
    for observed, (name, tool, lines) in zip(trace["groups"], FINITE_WRAPPER_LINES):
        if (observed.get("name") != name or observed.get("tool") != tool
                or observed.get("session_lines") != list(lines)):
            raise ValueError("FINITE_WRAPPER_GROUP_ORDER")
        call = indexed[lines[0]]
        if call.get("payload", {}).get("type") != "custom_tool_call":
            raise ValueError("FINITE_WRAPPER_REAL_CALL_MISSING")
        command = call["payload"].get("input", "")
        if ("invoke_role_godot_mcp.ps1" not in command or "-ToolName" not in command
                or tool not in command or Path(observed["response"]["path"]).name not in command):
            raise ValueError("FINITE_WRAPPER_REAL_CALL_SCOPE")
        if name == "test_write":
            if (indexed[15701].get("payload", {}).get("call_id") != call["payload"]["call_id"]
                    or indexed[15701]["payload"].get("type") != "custom_tool_call_output"
                    or indexed[15703]["payload"].get("item", {}).get("exit_code") != 0
                    or indexed[15704]["payload"].get("type") != "function_call"
                    or indexed[15706]["payload"].get("type") != "function_call_output"
                    or indexed[15704]["payload"].get("call_id") != indexed[15706]["payload"].get("call_id")):
                raise ValueError("FINITE_WRAPPER_ASYNC_COMPLETION")
        else:
            execution = indexed[lines[1]].get("payload", {}).get("item", {})
            output = indexed[lines[2]].get("payload", {})
            if (execution.get("type") != "CommandExecution" or execution.get("exit_code") != 0
                    or output.get("type") != "custom_tool_call_output"
                    or output.get("call_id") != call["payload"]["call_id"]):
                raise ValueError("FINITE_WRAPPER_EXECUTION_FAILED")
        response = provenance.strict_json(read_external(observed["response"]))
        request = {"jsonrpc": "2.0", "id": 1, "method": "tools/call",
                   "params": {"name": tool, "arguments": {}}}
        data = provenance.rpc_body(request, response)
        groups[name] = (observed, data)
    if (groups["project"][1].get("project_identity") != PROJECT_IDENTITY
            or Path(groups["project"][1].get("project_root", "")).resolve() != root.resolve()):
        raise ValueError("FINITE_WRAPPER_PROJECT_IDENTITY")
    specs = {entry["path"]: entry for entry in document["sources"]}
    if set(specs) != {"scripts/runtime/menu_lifecycle_application_flow_controller.gd",
                      "tests/v076_commercial_shell_reachability_test.gd"}:
        raise ValueError("FINITE_WRAPPER_SOURCE_SET")
    sequence = (("menu_before", "menu_patch", "menu_after", "derived-menu-patch-arguments-001.json"),
                ("test_before", "test_patch", "test_middle", "derived-test-patch-arguments-001.json"))
    for before, patch, after, args_name in sequence:
        path = groups[before][0]["source_path"]
        if any(groups[name][0].get("source_path") != path for name in (before, patch, after)):
            raise ValueError("FINITE_WRAPPER_TARGET_IDENTITY")
        before_data, patch_data, after_data = (groups[name][1] for name in (before, patch, after))
        if any(data.get("path") != "res://" + path for data in (before_data, patch_data, after_data)):
            raise ValueError("FINITE_WRAPPER_RESPONSE_PATH")
        args_path = Path(auth["trace"]["path"]).with_name(args_name)
        args_raw = args_path.read_bytes()
        expected_args_hash = {"derived-menu-patch-arguments-001.json": "cbff4a9b7fcfec76ea5dab61192ba927e9ad8a8b566573d5ece1be766d3eb5c0",
                              "derived-test-patch-arguments-001.json": "ad721b15fba5427322681f70b18faafcd35d46925a6c2d35e684c4ed6284121f"}[args_name]
        if provenance.sha(args_raw) != expected_args_hash:
            raise ValueError("FINITE_WRAPPER_DERIVED_ARGUMENT_DRIFT")
        args = provenance.strict_json(args_raw)
        if args.get("path") != "res://" + path or set(args) != {"path", "find", "replace"}:
            raise ValueError("FINITE_WRAPPER_DERIVED_ARGUMENTS")
        original = provenance.complete_read_content({"max_chars": 500000}, before_data)
        next_content = provenance.complete_read_content({"max_chars": 500000}, after_data)
        if original.count(args["find"]) != 1 or original.replace(args["find"], args["replace"], 1) != next_content:
            raise ValueError("FINITE_WRAPPER_PATCH_SEMANTICS")
        if patch_data.get("bytes_written") != len(next_content.encode("utf-8")):
            raise ValueError("FINITE_WRAPPER_PATCH_BYTE_COUNT")
    menu_path = "scripts/runtime/menu_lifecycle_application_flow_controller.gd"
    test_path = "tests/v076_commercial_shell_reachability_test.gd"
    if provenance.sha(groups["menu_before"][1]["content"].encode()) != specs[menu_path]["before_sha256"]:
        raise ValueError("FINITE_WRAPPER_MENU_PREIMAGE")
    middle = provenance.complete_read_content({"max_chars": 500000}, groups["test_middle"][1])
    before = provenance.complete_read_content({"max_chars": 500000}, groups["test_before"][1])
    if provenance.sha(before.encode()) != specs[test_path]["before_sha256"]:
        raise ValueError("FINITE_WRAPPER_TEST_PREIMAGE")
    write = groups["test_write"][1]
    final = provenance.complete_read_content({"max_chars": 500000}, groups["test_after"][1])
    needle = "var settlement_deadline := Time.get_ticks_msec() + 20000"
    if (middle.count(needle) != 1 or middle.replace(needle, needle.replace("20000", "120000"), 1) != final
            or write.get("path") != "res://" + test_path or write.get("bytes_written") != len(final.encode())):
        raise ValueError("FINITE_WRAPPER_FINAL_WRITE")
    result = {menu_path: groups["menu_after"][1]["content"], test_path: final}
    for path, content in result.items():
        if provenance.sha(content.encode()) != specs[path]["sha256"]:
            raise ValueError("FINITE_WRAPPER_CURRENT_CONTENT")
        if check_live and (root / path).read_bytes() != content.encode():
            raise ValueError("FINITE_WRAPPER_LIVE_DRIFT:" + path)
    return {"sources": {path: {"sha256": spec["sha256"]} for path, spec in specs.items()},
            "unknown_exact_http_status": True,
            "status": "FINITE_CURRENT_CONTENT_ONLY_NOT_HISTORICAL_PROVENANCE"}


SOURCE013_BRIDGE_PROFILE = "FINITE_SOURCE013_TERMINAL_BRIDGE_V1"


def verify_source013_terminal_bridge(root, document, read_external, check_live=True):
    """One inherited terminal read plus new writes/reads per changed tool.

    The new run did not perform a fresh MCP read before its first writes.
    This finite composition proves current transitions only, never authorship.
    """
    if (set(document) != {"format", "authorization", "predecessor", "parent_document",
                          "index", "first_id", "last_id", "sources", "new_read_before_first_write",
                          "historical_full_code_mcp_status"}
            or document.get("format") != SOURCE013_BRIDGE_PROFILE
            or document.get("authorization") not in (FULL_CODE_SOURCE013_BRIDGE_AUTH, FULL_CODE_SOURCE014_PREFLIGHT_AUTH)
            or document.get("historical_full_code_mcp_status") != "FAIL_UNPROVEN"
            or document.get("new_read_before_first_write") is not False
            or document.get("first_id") != 8101
            or type(document.get("last_id")) is not int or document["last_id"] < 8115):
        raise ValueError("SOURCE013_BRIDGE_FINITE_SCHEMA")
    def local_ref(base, ref):
        path, digest = ref_key(ref)
        raw = (base / path).read_bytes()
        if provenance.sha(raw) != digest:
            raise ValueError("SOURCE013_BRIDGE_LOCAL_HASH")
        return raw
    bridge_auth = document["authorization"]
    auth = full_code_start_authorization(root, local_ref, bridge_auth)
    bridge = auth.get("bridge_contract", {})
    is_preflight016 = bridge_auth == FULL_CODE_SOURCE014_PREFLIGHT_AUTH
    expected_aux = [
        "reports/reuse/full_convergence/generation10/commercial_slice_menu_terminal_continuation_scope_001.json",
        "reports/reuse/full_convergence/generation10/commercial_slice_development_preflight_016.json",
        "reports/reuse/full_convergence/generation10/full_code_start_revalidation_authorization_007.json"]
    aux_paths = bridge.get("auxiliary_record_paths", [])
    extra_project_info_ids = bridge.get("additional_project_info_ids", [])
    if (aux_paths != (expected_aux if is_preflight016 else [])
            or extra_project_info_ids != ([8122] if is_preflight016 else [])):
        raise ValueError("SOURCE013_BRIDGE_AUTHORIZED_AUXILIARY_SCOPE")
    if (auth.get("source_predecessor") != document["predecessor"]
            or auth.get("source_successor_path") != "reports/reuse/full_convergence/generation10/continuity_source_successor_revalidation_014.json"
            or bridge.get("format") != SOURCE013_BRIDGE_PROFILE
            or bridge.get("new_read_before_first_write") is not False
            or bridge.get("source013_terminal_read_ids") != [8, 11]
            or document["parent_document"] != bridge.get("source013_document")
            or sorted(bridge.get("changed_source_paths", [])) != sorted(s["path"] for s in document["sources"])):
        raise ValueError("SOURCE013_BRIDGE_AUTHORIZED_SCOPE")
    # Check the actual accepted predecessor, including its independent review.
    old = provenance.strict_json(local_ref(root, document["predecessor"]))
    anchor = provenance.strict_json(local_ref(root, COMPLETION_ANCHOR))["source_sha256"]
    drift = {p: h for p, h in anchor.items() if p in old["current_sources"] and old["current_sources"][p] != h}
    verify_completion_successor(root,
        {"task_id": "V076_CURRENT_NEXT_CONTINUATION_VALIDATION_REPAIR", "completion": COMPLETION_ANCHOR},
        drift, document["predecessor"], local_ref, read_external, check_live=False)
    parent = provenance.strict_json(read_external(document["parent_document"]))
    if (parent.get("index") is None or parent.get("historical_full_code_mcp_status") != "FAIL_UNPROVEN"
            or not isinstance(parent.get("sources"), list)
            or {s["path"]: s["sha256"] for s in parent["sources"]}
               != {p: old["current_sources"][p] for p in bridge["changed_source_paths"]}):
        raise ValueError("SOURCE013_BRIDGE_PARENT_DOCUMENT")
    verify_source_document(root, parent, read_external, check_live_sources=False)
    parent_index = provenance.strict_json(read_external(parent["index"]))
    parent_by_id = {row["id"]: row for row in parent_index["records"]}
    terminal = {}
    expected_paths = bridge["changed_source_paths"]
    for oid, path in zip((8, 11), expected_paths):
        row = parent_by_id.get(oid)
        if not isinstance(row, dict) or row.get("tool") != "read_file":
            raise ValueError("SOURCE013_BRIDGE_TERMINAL_READ")
        req = provenance.strict_json(read_external(row["request"]))
        res = provenance.strict_json(read_external(row["response"]))
        metadata = provenance.strict_json(read_external(row["metadata"]))
        data = provenance.rpc_pair(req, res, row.get("transport_http_observed"))
        content = provenance.complete_read_content(req["params"]["arguments"], data)
        if (req.get("id") != oid or req["params"].get("name") != "read_file"
                or req["params"]["arguments"].get("path") != "res://" + path
                or data.get("path") != "res://" + path
                or provenance.sha(content.encode()) != old["current_sources"][path]
                or metadata.get("http_status") != 200):
            raise ValueError("SOURCE013_BRIDGE_TERMINAL_IDENTITY")
        terminal[path] = {"request": req, "response": res}
    index = provenance.strict_json(read_external(document["index"]))
    rows = index.get("records", [])
    if ([r.get("id") for r in rows] != list(range(document["first_id"], document["last_id"] + 1))
            or rows[0].get("tool") != "get_project_info"):
        raise ValueError("SOURCE013_BRIDGE_CURRENT_INDEX")
    verify_current_metadata(index, document["first_id"], document["last_id"], read_external)
    auth_paths = {
        "reports/reuse/full_convergence/generation10/finite_wrapper_current_content_authorization_001.json",
        "reports/reuse/full_convergence/generation10/finite_wrapper_current_content_authorization_002.json",
        "reports/reuse/full_convergence/generation10/full_code_start_revalidation_authorization_005.json",
        "reports/reuse/full_convergence/generation10/full_code_start_revalidation_authorization_006.json"}
    auxiliary_paths = auth_paths | set(aux_paths)
    approved = set(expected_paths) | auxiliary_paths
    operations = {path: [terminal[path]] for path in expected_paths}
    auxiliary_operations = {path: [] for path in auxiliary_paths}
    first_current_write = {path: None for path in expected_paths}
    last_current_read = {path: None for path in expected_paths}
    previous_finished = None
    for row in rows:
        oid = row["id"]
        request = provenance.strict_json(read_external(row["request"]))
        response = provenance.strict_json(read_external(row["response"]))
        name = request.get("params", {}).get("name")
        if (request.get("id") != oid or response.get("id") != oid
                or request.get("method") != "tools/call" or row.get("tool") != name):
            raise ValueError("SOURCE013_BRIDGE_RAW_IDENTITY")
        data = provenance.rpc_pair(request, response, row.get("transport_http_observed"))
        metadata_raw = read_external(row["metadata"])
        metadata = provenance.strict_json(metadata_raw)
        metadata_keys = {"id", "method", "tool", "http_status", "started_utc", "finished_utc",
                         "endpoint", "request_sha256", "response_sha256", "response_bytes", "project_root"}
        if (set(metadata) != metadata_keys or type(metadata.get("id")) is not int
                or metadata["id"] != oid or metadata.get("method") != "tools/call"
                or metadata.get("tool") != name or metadata.get("http_status") != 200
                or metadata.get("request_sha256") != row["request"]["sha256"]
                or metadata.get("response_sha256") != row["response"]["sha256"]
                or type(metadata.get("response_bytes")) is not int
                or metadata["response_bytes"] != len(read_external(row["response"]))
                or metadata.get("endpoint") != "http://127.0.0.1:23207/mcp"
                or Path(metadata.get("project_root", "")).resolve() != root.resolve()):
            raise ValueError("SOURCE013_BRIDGE_METADATA_IDENTITY")
        from datetime import datetime
        times = [metadata.get(key) for key in ("started_utc", "finished_utc")]
        if any(not isinstance(value, str) or not re.fullmatch(
                r"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}Z", value)
                for value in times):
            raise ValueError("SOURCE013_BRIDGE_METADATA_TIME")
        try:
            started, finished = [datetime.fromisoformat(value.replace("Z", "+00:00")) for value in times]
        except ValueError as exc:
            raise ValueError("SOURCE013_BRIDGE_METADATA_TIME") from exc
        if started > finished or (previous_finished is not None and started < previous_finished):
            raise ValueError("SOURCE013_BRIDGE_METADATA_TIME")
        previous_finished = finished
        if oid == document["first_id"] or oid in extra_project_info_ids:
            if (name != "get_project_info" or request.get("params", {}).get("arguments") != {}
                    or data.get("project_identity") != PROJECT_IDENTITY
                    or Path(data.get("project_root", "")).resolve() != root.resolve()):
                raise ValueError("SOURCE013_BRIDGE_PROJECT_IDENTITY")
            continue
        args = request["params"]["arguments"]
        path = args.get("path", "").removeprefix("res://")
        if (name not in {"read_file", "write_file"} or path not in approved
                or args.get("path") != "res://" + path or data.get("path") != "res://" + path):
            raise ValueError("SOURCE013_BRIDGE_UNREVIEWED_OPERATION")
        if path in auxiliary_operations:
            auxiliary_operations[path].append({"request": request, "response": response})
        if path in operations:
            operations[path].append({"request": request, "response": response})
            if name == "write_file" and first_current_write[path] is None:
                first_current_write[path] = oid
            if name == "read_file":
                last_current_read[path] = oid
    specs = {s["path"]: s for s in document["sources"]}
    if (set(specs) != set(expected_paths) or len(document["sources"]) != 2
            or any(specs[p]["before_sha256"] != old["current_sources"][p] for p in expected_paths)
            or any(first_current_write[p] is None or last_current_read[p] is None
                   or first_current_write[p] >= last_current_read[p] for p in expected_paths)):
        raise ValueError("SOURCE013_BRIDGE_SOURCE_SCOPE")
    for path, calls in auxiliary_operations.items():
        verified_auxiliary = provenance.verify_current_body_chain(path, None, calls)
        if check_live and provenance.sha((root / path).read_bytes()) != verified_auxiliary["sha256"]:
            raise ValueError("SOURCE013_BRIDGE_INTERLEAVED_AUXILIARY_DRIFT:" + path)
    result = {}
    for path in expected_paths:
        verified = provenance.verify_current_body_chain(path, specs[path]["before_sha256"], operations[path])
        if verified["sha256"] != specs[path]["sha256"]:
            raise ValueError("SOURCE013_BRIDGE_CURRENT_CONTENT")
        if check_live and provenance.sha((root / path).read_bytes()) != specs[path]["sha256"]:
            raise ValueError("SOURCE013_BRIDGE_LIVE_DRIFT:" + path)
        result[path] = verified
    return {"sources": result, "inherited_terminal_read_ids": [8, 11],
            "new_read_before_first_write": False,
            "status": "FINITE_INHERITED_TERMINAL_TO_CURRENT_CONTENT_NOT_HISTORICAL_PROVENANCE"}


# Candidate only: finite replay of two original product patch batches.
# The ordinary provenance.verify_current_body_chain still rejects missing
# intermediate MCP reads. Inferred intermediate hashes are never observations.
FINITE_PRODUCT_PATCH_BATCH_PROFILE = "FINITE_PRODUCT_PATCH_BATCH_V1"
FINITE_PRODUCT_PATCH_BATCH_AUTH = {"path":
    "reports/reuse/full_convergence/generation10/finite_product_patch_batch_authorization_001.json",
    "sha256": "89f229681b3712109c92f22ba7b3e08510ebd0a4ad612d91f5eff165827604ac"}
FINITE_PRODUCT_PATCH_BATCH_LAYOUT = {
    "tests/v076_commercial_shell_reachability_test.gd": {
        "index_ids": [9030] + list(range(9050, 9069)),
        "project_info_id": 9030, "before_read_id": 9054,
        "patch_ids": [9063, 9064, 9065, 9066, 9067], "final_read_id": 9068},
    "scripts/v075_runtime/v075_runtime_owner.gd": {
        "index_ids": [9030, 9079, 9080, 9081, 9082],
        "project_info_id": 9030, "before_read_id": 9079,
        "patch_ids": [9080, 9081], "final_read_id": 9082},
}


def verify_finite_product_patch_batch(root, document, read_external, check_live=True):
    """Exact two-path batch replay; only pre/final reads are observed content."""
    if (set(document) != {"format", "authorization", "index", "first_id", "last_id",
                          "sources", "historical_full_code_mcp_status"}
            or document.get("format") != FINITE_PRODUCT_PATCH_BATCH_PROFILE
            or document.get("authorization") != FINITE_PRODUCT_PATCH_BATCH_AUTH
            or document.get("historical_full_code_mcp_status") != "FAIL_UNPROVEN"
            or not isinstance(document.get("sources"), list)
            or len(document["sources"]) != 1):
        raise ValueError("FINITE_PRODUCT_BATCH_SCHEMA")
    auth_raw = (root / FINITE_PRODUCT_PATCH_BATCH_AUTH["path"]).read_bytes()
    if provenance.sha(auth_raw) != FINITE_PRODUCT_PATCH_BATCH_AUTH["sha256"]:
        raise ValueError("FINITE_PRODUCT_BATCH_AUTH_DRIFT")
    auth = provenance.strict_json(auth_raw)
    if (auth.get("kind") != "USER_AUTHORIZED_FINITE_PRODUCT_PATCH_BATCH_CURRENT_CONTENT"
            or auth.get("task_id") != "V076_FULL_CODE_MCP_PROVENANCE_CLOSURE"
            or auth.get("format") != FINITE_PRODUCT_PATCH_BATCH_PROFILE
            or auth.get("historical_full_code_mcp_status") != "FAIL_UNPROVEN"
            or any(auth.get(key) is not False for key in
                   ("required_gate_complete", "asset_release_complete",
                    "production_green", "human_green"))
            or not isinstance(auth.get("source_specs"), list)
            or len(auth["source_specs"]) != 2):
        raise ValueError("FINITE_PRODUCT_BATCH_AUTH_SCOPE")
    grants = {item.get("path"): item for item in auth["source_specs"]
              if isinstance(item, dict)}
    if set(grants) != set(FINITE_PRODUCT_PATCH_BATCH_LAYOUT):
        raise ValueError("FINITE_PRODUCT_BATCH_AUTH_PATHS")
    for path, layout in FINITE_PRODUCT_PATCH_BATCH_LAYOUT.items():
        grant = grants[path]
        if (set(grant) != {"path", "before_sha256", "sha256", "index",
                           "project_info_id", "before_read_id", "patch_ids",
                           "final_read_id", "index_ids"}
                or any(grant.get(key) != value for key, value in layout.items())
                or not re.fullmatch(r"[0-9a-f]{64}", str(grant.get("before_sha256")))
                or not re.fullmatch(r"[0-9a-f]{64}", str(grant.get("sha256")))):
            raise ValueError("FINITE_PRODUCT_BATCH_AUTH_LAYOUT")
        ref_key(grant["index"])
    source = document["sources"][0]
    if not isinstance(source, dict) or set(source) != {"path", "before_sha256", "sha256"}:
        raise ValueError("FINITE_PRODUCT_BATCH_SOURCE_SCHEMA")
    path = source["path"]
    if path not in grants:
        raise ValueError("FINITE_PRODUCT_BATCH_FOREIGN_SOURCE")
    grant, layout = grants[path], FINITE_PRODUCT_PATCH_BATCH_LAYOUT[path]
    if (source != {key: grant[key] for key in ("path", "before_sha256", "sha256")}
            or document["index"] != grant["index"]
            or document["first_id"] != layout["before_read_id"]
            or document["last_id"] != layout["final_read_id"]):
        raise ValueError("FINITE_PRODUCT_BATCH_SOURCE_BINDING")
    index = provenance.strict_json(read_external(document["index"]))
    rows = index.get("records") if isinstance(index, dict) else None
    if (not isinstance(rows, list)
            or [row.get("id") for row in rows if isinstance(row, dict)]
               != layout["index_ids"]
            or len(rows) != len(layout["index_ids"])):
        raise ValueError("FINITE_PRODUCT_BATCH_COMPLETE_INDEX")
    pairs = {}
    previous_finished = None
    for row in rows:
        oid = row["id"]
        if set(row) != {"id", "request", "response", "metadata", "tool",
                        "transport_http_observed"} or row["transport_http_observed"] != 200:
            raise ValueError("FINITE_PRODUCT_BATCH_ROW_SCHEMA")
        request_raw = read_external(row["request"])
        response_raw = read_external(row["response"])
        request = provenance.strict_json(request_raw)
        response = provenance.strict_json(response_raw)
        metadata = provenance.strict_json(read_external(row["metadata"]))
        name = request.get("params", {}).get("name")
        if (request.get("jsonrpc") != "2.0" or request.get("method") != "tools/call"
                or request.get("id") != oid or response.get("id") != oid
                or row["tool"] != name):
            raise ValueError("FINITE_PRODUCT_BATCH_RAW_IDENTITY")
        data = provenance.rpc_pair(request, response, 200)
        if (set(metadata) != {"id", "method", "tool", "http_status", "started_utc",
                              "finished_utc", "endpoint", "request_sha256",
                              "response_sha256", "response_bytes", "project_root"}
                or type(metadata["id"]) is not int or metadata["id"] != oid
                or metadata["method"] != "tools/call" or metadata["tool"] != name
                or metadata["http_status"] != 200
                or metadata["request_sha256"] != row["request"]["sha256"]
                or metadata["response_sha256"] != row["response"]["sha256"]
                or type(metadata["response_bytes"]) is not int
                or metadata["response_bytes"] != len(response_raw)
                or metadata["endpoint"] != "http://127.0.0.1:23207/mcp"
                or Path(metadata["project_root"]).resolve() != root.resolve()):
            raise ValueError("FINITE_PRODUCT_BATCH_TRANSPORT")
        try:
            started = datetime.fromisoformat(metadata["started_utc"].replace("Z", "+00:00"))
            finished = datetime.fromisoformat(metadata["finished_utc"].replace("Z", "+00:00"))
        except (ValueError, TypeError, KeyError) as exc:
            raise ValueError("FINITE_PRODUCT_BATCH_TIME") from exc
        if started > finished or (previous_finished is not None and started < previous_finished):
            raise ValueError("FINITE_PRODUCT_BATCH_TIME")
        previous_finished = finished
        args = request["params"]["arguments"]
        if oid == layout["project_info_id"]:
            if (name != "get_project_info" or args != {}
                    or data.get("project_identity") != PROJECT_IDENTITY
                    or Path(data.get("project_root", "")).resolve() != root.resolve()):
                raise ValueError("FINITE_PRODUCT_BATCH_PROJECT_IDENTITY")
        elif oid in (layout["before_read_id"], layout["final_read_id"]):
            if (name != "read_file" or args.get("path") != "res://" + path
                    or data.get("path") != "res://" + path):
                raise ValueError("FINITE_PRODUCT_BATCH_READ_TARGET")
        elif oid in layout["patch_ids"]:
            if (name != "patch_script" or args.get("path") != "res://" + path
                    or data.get("path") != "res://" + path):
                raise ValueError("FINITE_PRODUCT_BATCH_PATCH_TARGET")
        else:
            # Interleaved stage3 calls are bound but do not gain source admission.
            if (name not in {"read_file", "write_file", "patch_script"}
                    or args.get("path") == "res://" + path):
                raise ValueError("FINITE_PRODUCT_BATCH_INTERLEAVED_TARGET")
        pairs[oid] = (request, response, data)
    pre_id, final_id = layout["before_read_id"], layout["final_read_id"]
    pre_args = pairs[pre_id][0]["params"]["arguments"]
    content = provenance.complete_read_content(pre_args, pairs[pre_id][2])
    if provenance.sha(content.encode("utf-8")) != source["before_sha256"]:
        raise ValueError("FINITE_PRODUCT_BATCH_PREIMAGE")
    inferred = []
    for oid in layout["patch_ids"]:
        request, _, data = pairs[oid]
        args = request["params"]["arguments"]
        if (set(args) != {"path", "find", "replace"}
                or not isinstance(args["find"], str) or not args["find"]
                or not isinstance(args["replace"], str)
                or content.count(args["find"]) != 1):
            raise ValueError("FINITE_PRODUCT_BATCH_PATCH_UNIQUE_PREIMAGE")
        before = provenance.sha(content.encode("utf-8"))
        next_content = content.replace(args["find"], args["replace"])
        payload = next_content.encode("utf-8")
        if (next_content == content or not provenance.wire_integer(data.get("bytes_written"))
                or data["bytes_written"] != len(payload)
                or not isinstance(data.get("editor_sync"), dict)
                or data["editor_sync"].get("failure_reason") != ""):
            raise ValueError("FINITE_PRODUCT_BATCH_PATCH_RECEIPT")
        content = next_content
        inferred.append({"write_id": oid, "before_sha256_inferred": before,
                         "after_sha256_inferred": provenance.sha(payload),
                         "size_bytes_inferred": len(payload),
                         "intermediate_readback": False})
    final_args = pairs[final_id][0]["params"]["arguments"]
    final_content = provenance.complete_read_content(final_args, pairs[final_id][2])
    digest = provenance.sha(content.encode("utf-8"))
    if final_content != content or digest != source["sha256"]:
        raise ValueError("FINITE_PRODUCT_BATCH_FINAL_READBACK")
    if check_live and provenance.sha((root / path).read_bytes()) != digest:
        raise ValueError("FINITE_PRODUCT_BATCH_LIVE_DRIFT")
    return {"sources": {path: {
        "path": path, "before_sha256": source["before_sha256"],
        "sha256": digest, "size_bytes": len(content.encode("utf-8")),
        "read_ids": [pre_id, final_id],
        "transitions": [{"before_read_id": pre_id,
                         "write_id": layout["patch_ids"][-1],
                         "after_read_id": final_id,
                         "before_sha256": source["before_sha256"],
                         "after_sha256": digest,
                         "size_bytes": len(content.encode("utf-8")),
                         "tool": "FINITE_PATCH_BATCH_REPLAY"}],
        "inferred_intermediate_hashes": inferred,
        "intermediate_content_status": "DETERMINISTIC_REPLAY_NOT_MCP_READBACK",
        "status": "FINAL_CURRENT_CONTENT_OBSERVED_INTERMEDIATES_INFERRED"}},
        "unknown_transport_ids": [],
        "status": "FINITE_PRODUCT_PATCH_BATCH_FINAL_CONTENT_ONLY_NOT_HISTORICAL_PROVENANCE"}
