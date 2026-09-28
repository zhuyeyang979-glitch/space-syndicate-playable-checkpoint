"""Current-worktree MCP evidence consumer. Frozen formal receipts are not changed.

A caller-pinned catalog identifies reviewed local RPC recordings, NOT signatures.
No proof is inferred from Git, an operation label, a read alone, or a no-op rewrite.
"""
from __future__ import annotations
import hashlib
import json
import re
import subprocess
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "product_continuity"))
from product_surface_reachability_audit import _git_source_paths, _regular_source, collect_graph

SCHEMA = "space_syndicate.full_code_mcp_worktree.v1"
CODE = {".gd", ".py", ".ps1", ".psm1", ".cmd", ".bat", ".sh", ".js", ".mjs", ".cjs", ".ts", ".tsx", ".jsx", ".cs", ".cpp", ".c", ".h", ".gdshader", ".gdshaderinc", ".shader"}
CONFIG = {".json", ".yml", ".yaml", ".cfg", ".godot", ".tscn", ".tres", ".res", ".scn", ".gltf", ".toml", ".ini", ".import"}
MEDIA = {".png", ".jpg", ".jpeg", ".ico", ".ogg", ".mp3", ".wav", ".otf", ".ttf", ".exr"}
METADATA = {".uid", ".import", ".sha256", ".gitkeep", ".gdignore"}
PROVEN = "CURRENT_WRITE_AND_EXACT_READBACK"
READ_ONLY = "CURRENT_MCP_READ_ONLY_WRITE_UNPROVEN"
STALE = "OLD_OR_MISMATCHED_EVIDENCE"
NONE = "NO_USABLE_EVIDENCE"


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def canonical(value):
    return json.dumps(value, sort_keys=True, ensure_ascii=False, separators=(",", ":")).encode("utf-8")


def strict_json(raw):
    def pairs(items):
        out = {}
        for key, value in items:
            if key in out:
                raise ValueError("DUPLICATE_JSON_KEY:" + key)
            out[key] = value
        return out
    return json.loads(raw, object_pairs_hook=pairs, parse_constant=lambda x: (_ for _ in ()).throw(ValueError("NONFINITE_JSON")))


def classify(path, raw):
    suffix = Path(path).suffix.lower()
    # Carrier-level hashes bind ALL embedded code, not just a regex-selected slice.
    text = raw.decode("utf-8-sig", errors="replace") if suffix not in MEDIA else ""
    locations = [{"line": n, "kind": "EMBEDDED_OR_TEMPLATE_CODE"} for n, line in enumerate(text.splitlines(), 1)
                 if re.search(r"(?:\x60{3}|~{3})|<script\b|script/source|script_source|source_code\s*[=:]", line, re.I)]
    if suffix in CODE:
        return True, "EXECUTABLE_SOURCE_INCLUDING_TEST_TOOL_VENDOR_GENERATED", locations
    if suffix in CONFIG:
        return True, "STRUCTURED_BEHAVIOR_OR_UNRESOLVED_CARRIER_NO_BLANKET_EXEMPTION", locations
    if locations:
        return True, "EMBEDDED_CODE_ENTIRE_CARRIER_BOUND", locations
    if suffix in MEDIA:
        signatures = {".png": (b"\x89PNG\r\n\x1a\n",), ".jpg": (b"\xff\xd8\xff",), ".jpeg": (b"\xff\xd8\xff",),
                      ".ico": (b"\0\0\1\0",), ".ogg": (b"OggS",), ".mp3": (b"ID3", b"\xff\xfb", b"\xff\xf3", b"\xff\xf2"),
                      ".wav": (b"RIFF",), ".otf": (b"OTTO",), ".ttf": (b"\0\1\0\0", b"ttcf"), ".exr": (b"\x76\x2f\x31\x01",)}
        try:
            decoded = raw.decode("utf-8")
            text_disguise = "\0" not in decoded
        except UnicodeError:
            text_disguise = False
        minimum = {".png":24,".jpg":12,".jpeg":12,".ico":22,".ogg":27,".mp3":10,".wav":12,".otf":12,".ttf":12,".exr":8}
        header_ok = len(raw) >= minimum[suffix]
        if suffix == ".wav":
            header_ok = header_ok and raw[8:12] == b"WAVE" and int.from_bytes(raw[4:8],"little") + 8 == len(raw)
        elif suffix == ".ogg":
            header_ok = header_ok and raw[4:5] == b"\0" and len(raw) >= 27 + raw[26]
        if not text_disguise and header_ok and raw.startswith(signatures[suffix]):
            return False, "BINARY_MEDIA_HEADER_NOT_CODE_ASSET_VALIDITY_IS_SEPARATE", []
        return True, "MEDIA_EXTENSION_CONTENT_MISMATCH", []
    if (suffix == ".uid" and re.fullmatch(r"uid://[a-z0-9]+\s*", text)
            or suffix == ".sha256" and re.fullmatch(r"[0-9a-fA-F]{64}\s*", text)
            or suffix in {".gitkeep", ".gdignore"} and not text.strip()):
        return False, "STRICT_NONEXECUTABLE_UID_DIGEST_OR_EMPTY_MARKER", []
    if suffix == ".md":
        return True, "MARKDOWN_WHOLE_CARRIER_NO_EXECUTABLE_PROSE_EXEMPTION", locations
    if suffix == ".svg":
        return True, "SVG_XML_EMBEDDED_BEHAVIOR_NOT_EXEMPTED", locations
    # Unknown text/binary carriers are not silently dropped. Exemptions require review.
    return True, "UNRESOLVED_CARRIER_CONSERVATIVELY_INCLUDED", locations


def git(root, *args):
    r = subprocess.run(["git", "-C", str(root), *args], capture_output=True)
    if r.returncode:
        raise ValueError("GIT_FAILED:" + args[0])
    return r.stdout


def ignored_policy(root, entries, all_paths):
    if not entries:
        return {"rules": {}, "entry_rules": []}
    p = subprocess.run(["git", "-C", str(root), "check-ignore", "-v", "-z", "--stdin"],
                       input=b"\0".join(x.encode() for x in entries)+b"\0", capture_output=True)
    if p.returncode not in {0, 1}:
        raise ValueError("IGNORE_POLICY_UNAVAILABLE")
    parts = p.stdout.decode().split("\0")
    if parts[-1] != "" or (len(parts)-1) % 4:
        raise ValueError("IGNORE_POLICY_MALFORMED")
    rules, observations = {}, []
    for source, line, pattern, target in zip(parts[0::4],parts[1::4],parts[2::4],parts[3::4]):
        source = source.replace("\\", "/")
        if source not in all_paths or Path(source).name != ".gitignore":
            raise ValueError("UNREVIEWED_EXTERNAL_IGNORE_RULE:"+source)
        raw = _regular_source(root,"res://"+source).read_bytes()
        if raw != git(root,"show","HEAD:"+source):
            raise ValueError("UNREVIEWED_IGNORE_POLICY_DELTA:"+source)
        rules[source] = sha(raw)
        observations.append({"entry":target,"source":source,"line":line,"pattern":pattern})
    if set(x["entry"] for x in observations) != set(entries):
        raise ValueError("IGNORE_RULE_COVERAGE_MISMATCH")
    return {"rules":rules,"entry_rules":observations}


def inventory(root):
    # Reuse the repaired production-reference closure; no new ignored-source exception.
    collect_graph(root)
    all_paths = _git_source_paths(root)
    untracked = set(git(root, "ls-files", "--others", "--exclude-standard", "-z").decode().split("\0"))
    rows = []
    for path in all_paths:
        raw = _regular_source(root, "res://" + path).read_bytes()
        include, reason, locations = classify(path, raw)
        rows.append({"path": path, "sha256": sha(raw), "size_bytes": len(raw), "included": include,
                     "basis": reason, "embedded_locations": locations,
                     "tracking": "UNTRACKED" if path in untracked else "TRACKED"})
    ignored = git(root, "ls-files", "--others", "--ignored", "--exclude-standard", "--directory", "-z").decode().split("\0")
    ignored = [p for p in ignored if p]
    return rows, {"entries": ignored, **ignored_policy(root, ignored, all_paths)}


def read_bound(root, ref):
    if not isinstance(ref, dict) or set(ref) != {"path", "sha256"}:
        raise ValueError("BAD_RECORD_REFERENCE")
    if not re.fullmatch(r"[0-9a-f]{64}", str(ref["sha256"])):
        raise ValueError("BAD_RECORD_HASH")
    raw = _regular_source(root, "res://" + ref["path"]).read_bytes()
    if sha(raw) != ref["sha256"]:
        raise ValueError("RECORD_HASH_MISMATCH:" + ref["path"])
    return strict_json(raw)


def wire_integer(value):
    # Godot serializes JSON numbers such as RPC id as 1.0. Bool/string/fractions remain invalid.
    return type(value) in {int, float} and abs(value) <= 9007199254740991 and value == int(value)


def rpc_pair(request, response, transport_status):
    if type(transport_status) is not int or transport_status != 200:
        raise ValueError("RPC_TRANSPORT_FAILED")
    return rpc_body(request, response)


def rpc_body(request, response):
    """Validate RPC body parity only; no transport or actual-call assertion."""
    if (request.get("jsonrpc") != "2.0" or response.get("jsonrpc") != "2.0"
            or type(request.get("id")) is not int or request["id"] <= 0
            or not wire_integer(response.get("id")) or request["id"] != response["id"]
            or "error" in response or not isinstance(response.get("result"), dict)):
        raise ValueError("RPC_ID_OR_RESULT_INVALID")
    result = response["result"]
    if result.get("isError", False) is not False:
        raise ValueError("RPC_TOOL_FAILED")
    if request.get("method") == "tools/call":
        data = result.get("structuredContent")
        if not isinstance(data, dict):
            raise ValueError("RPC_STRUCTURED_RESULT_MISSING")
        texts = [c.get("text") for c in result.get("content", []) if c.get("type") == "text"]
        if len(texts) != 1 or strict_json(texts[0]) != data:
            raise ValueError("RPC_TEXT_STRUCTURED_CONFLICT")
        return data
    return result




def complete_read_content(args, data):
    """Funplay 0.9.6 read_file clamps characters and embeds its truncation marker."""
    limit = args.get("max_chars", 12000)
    content = data.get("content")
    if (type(limit) is not int or not isinstance(content, str)
            or data.get("truncated", False) is not False):
        raise ValueError("READBACK_INCOMPLETE")
    effective_limit = min(500000, max(200, limit))
    if len(content) > effective_limit or content.endswith("\n...[truncated]"):
        raise ValueError("READBACK_INCOMPLETE")
    return content


def read_only_call(name, args, root):
    if name in {"get_project_info", "read_file", "get_console_logs"}:
        return True
    if name != "execute_code" or not isinstance(args.get("code"), str):
        return False
    # Only the reviewed editor shutdown template is exempt from a mutation barrier.
    code = args["code"].replace("    ", "\t")
    first = re.fullmatch(r'if OS.get_process_id\(\) != ([0-9]+) or ctx\["project_root"\] != "([^"]+)":', code.split("\n")[0])
    if not first or Path(first[2]).resolve() != root.resolve():
        return False
    expected = (f'if OS.get_process_id() != {first[1]} or ctx["project_root"] != "{first[2]}":\n'
                '\treturn {"ok": false, "reason": "IDENTITY_MISMATCH"}\n'
                'if ctx["is_playing_scene"]:\n'
                '\treturn {"ok": false, "reason": "UNEXPECTED_GAME_RUNNING"}\n'
                'var tree = ctx["plugin"].get_tree()\n'
                'tree.create_timer(2.0).timeout.connect(Callable(tree, "quit").bind(0))\n'
                'return {"ok": true, "normal_editor_quit_scheduled": true, "pid": OS.get_process_id(), "game_started": false}')
    return code == expected and args.get("safety_checks") is True


def mutation_barrier(events, request, root, session, oid):
    params = request.get("params", {})
    name, args = params.get("name"), params.get("arguments", {})
    if request.get("method") == "tools/call" and not read_only_call(name, args, root):
        target = args.get("path")
        # Ambiguous, aliased or failed writes may have affected ANY file. Do not trust their target spelling.
        path = "*"
        events.append({"path": path, "operation_id": oid, "session": str(session), "kind": "unverified_write", "sha256": None, "size_bytes": None})


def verify_session(session, expected_root, identity):
    root = Path(session["root"]).resolve(strict=True)
    manifest = read_bound(root, session["seal"])
    refs = {f["path"]: f["sha256"] for f in manifest["files"]}
    if len(refs) != len(manifest["files"]):
        raise ValueError("DUPLICATE_SEALED_PATH")
    index_ref = session["index"]
    if refs.get(index_ref["path"]) != index_ref["sha256"]:
        raise ValueError("INDEX_NOT_IN_SEAL")
    index = read_bound(root, index_ref)
    # Rehash ALL sealed artifacts, not only successful operations selected by an index.
    for path, expected in refs.items():
        if sha(_regular_source(root, "res://" + path).read_bytes()) != expected:
            raise ValueError("SEALED_ARTIFACT_DRIFT:" + path)
    ops = index.get("operation_records", index.get("records"))
    landing_rows = index.get("landings", index.get("code_landings", index.get("successful_code_writes", [])))
    if not isinstance(ops, list) or not ops:
        raise ValueError("NO_OPERATIONS")
    actual_requests = {p for p in refs if re.search(r"[.-]request\.json$", p)}
    actual_responses = {p for p in refs if re.search(r"[.-]response\.json$", p)}
    named_requests, named_responses = set(), set()
    events, errors = [], []
    init_seen = False
    project_seen = False
    previous = 0
    for op in ops:
        oid = op["id"]
        if type(oid) is not int or oid <= previous:
            raise ValueError("OPERATION_ORDER_OR_DUPLICATE")
        previous = oid
        prefix = f"{oid:03d}-" + op["label"]
        req_names = [p for p in refs if p in {prefix + ".request.json", prefix + "-request.json"}]
        res_names = [p for p in refs if p in {prefix + ".response.json", prefix + "-response.json"}]
        if len(req_names) != 1 or len(res_names) != 1:
            raise ValueError("RAW_PAIR_MISSING:" + prefix)
        rq, rs = req_names[0], res_names[0]
        named_requests.add(rq)
        named_responses.add(rs)
        if refs[rq] != op["request_sha256"] or refs[rs] != op["response_sha256"]:
            raise ValueError("INDEX_RAW_HASH_CONFLICT")
        request = read_bound(root, {"path": rq, "sha256": refs[rq]})
        response = read_bound(root, {"path": rs, "sha256": refs[rs]})
        try:
            data = rpc_pair(request, response, op["status"])
            if request["id"] != oid:
                raise ValueError("INDEX_RPC_ID_CONFLICT")
            if request.get("method") == "initialize":
                if (request["params"]["protocolVersion"] != "2025-11-25"
                        or data.get("protocolVersion") != "2025-11-25"
                        or data.get("serverInfo", {}).get("projectIdentity") != identity
                        or data["serverInfo"].get("name") != "Funplay MCP Server - Godot"
                        or data["serverInfo"].get("version") != "0.9.6"):
                    raise ValueError("MCP_SERVER_IDENTITY_MISMATCH")
                init_seen = True
                continue
            if request.get("method") != "tools/call":
                continue
            tool = request["params"]["name"]
            args = request["params"]["arguments"]
            if tool == "get_project_info":
                if (not init_seen or data.get("project_identity") != identity
                        or Path(data.get("project_root", "")).resolve() != expected_root.resolve()):
                    raise ValueError("MCP_PROJECT_MISMATCH")
                project_seen = True
                continue
            if tool not in {"write_file", "read_file"}:
                if not read_only_call(tool, args, expected_root):
                    raise ValueError("UNREVIEWED_POTENTIAL_MUTATION_TOOL:" + str(tool))
                continue
            if not init_seen or not project_seen:
                raise ValueError("MCP_IDENTITY_NOT_ESTABLISHED")
            path = args["path"]
            if not isinstance(path, str) or not path.startswith("res://"):
                raise ValueError("MCP_PATH_INVALID")
            # Canonical paths and no aliases; target must exist in the current project.
            _regular_source(expected_root, path)
            if data.get("path") != path:
                raise ValueError("MCP_TARGET_MISMATCH")
            event = {"path": path[6:], "operation_id": oid, "session": str(root),
                     "request": {"path": rq, "sha256": refs[rq]}, "response": {"path": rs, "sha256": refs[rs]}, "kind": tool}
            if tool == "write_file":
                content = args.get("content")
                if not isinstance(content, str):
                    raise ValueError("WRITE_CONTENT_MISSING")
                payload = content.encode("utf-8")
                if not wire_integer(data.get("bytes_written")) or data["bytes_written"] != len(payload):
                    raise ValueError("WRITE_INCOMPLETE")
                if data.get("editor_sync", {}).get("failure_reason"):
                    raise ValueError("EDITOR_WRITE_SYNC_FAILED")
                landings = [x for x in landing_rows if x["operation"]["id"] == oid]
                if (len(landings) != 1 or landings[0]["path"] != event["path"]
                        or any(landings[0]["operation"].get(k) != op.get(k) for k in ("id", "status", "request_sha256", "response_sha256"))
                        or landings[0]["after_sha256"] != sha(payload)):
                    raise ValueError("WRITE_LANDING_MISMATCH")
                before = landings[0]["before_sha256"]
                if before is not None and not re.fullmatch(r"[0-9a-f]{64}", str(before)):
                    raise ValueError("BEFORE_HASH_INVALID")
                preceding = [e for e in events if e["path"] == event["path"] and e["kind"] in {"read_file", "write_file"}]
                if preceding and before != preceding[-1]["sha256"]:
                    raise ValueError("PREWRITE_OBSERVATION_CONFLICT")
                if before == sha(payload):
                    raise ValueError("NOOP_REWRITE_NOT_PROVENANCE")
                prior = [e for e in events if e["path"] == event["path"] and e["kind"] == "write_file"]
                if prior and prior[-1]["sha256"] != before:
                    raise ValueError("BEFORE_AFTER_CHAIN_MISMATCH")
                event["before_sha256"] = before
                event["before_hash_assurance"] = "LOCAL_RECORDED_PREWRITE_NOT_SERVER_ATTESTED"
            else:
                content = complete_read_content(args, data)
                payload = content.encode("utf-8")
            event.update(sha256=sha(payload), size_bytes=len(payload))
            events.append(event)
        except (ValueError, KeyError, TypeError) as exc:
            params = request.get("params", {})
            target = params.get("arguments", {}).get("path")
            errors.append({"session": str(root), "operation_id": oid, "path": target, "reason": str(exc)})
            mutation_barrier(events, request, expected_root, root, oid)
            if request.get("method") == "initialize" or params.get("name") == "get_project_info":
                raise ValueError("SESSION_IDENTITY_FAILED:" + str(exc)) from exc
    # Unindexed raw calls cannot disappear from the evidence chain.
    declared_unpaired = set(index.get("unpaired_request_paths", []))
    if (named_requests | declared_unpaired != actual_requests or named_responses != actual_responses
            or declared_unpaired & named_requests):
        raise ValueError("RAW_OPERATION_COVERAGE_MISMATCH")
    for path in sorted(declared_unpaired):
        request = read_bound(root, {"path": path, "sha256": refs[path]})
        mutation_barrier(events, request, expected_root, root, request.get("id"))
        errors.append({"session": str(root), "operation_id": None, "path": path, "reason": "TRANSPORT_NO_RESPONSE_NOT_PROOF"})
    if not init_seen or not project_seen:
        raise ValueError("SESSION_IDENTITY_MISSING")
    return events, errors


def assess(row, events):
    matching = [e for e in events if e["path"] in {row["path"], "*"}]
    current = [e for e in matching if e["sha256"] == row["sha256"] and e["size_bytes"] == row["size_bytes"]]
    reads = [e for e in current if e["kind"] == "read_file"]
    if any(e["kind"] == "unverified_write" for e in matching):
        return (READ_ONLY, reads[-1:]) if reads else (STALE, matching[-2:])
    # Session-list order is not chronology. Link sessions by recorded content transitions.
    writes = [e for e in matching if e["kind"] == "write_file"]
    sessions = {e["session"] for e in writes}
    if len(sessions) > 1:
        blocks = [sorted([e for e in writes if e["session"] == sess], key=lambda e:e["operation_id"]) for sess in sessions]
        heads = [b for b in blocks if not any(a is not b and a[-1]["sha256"] == b[0].get("before_sha256") for a in blocks)]
        chain = []
        if len(heads) == 1:
            block = heads[0]
            while block not in chain:
                chain.append(block)
                successors = [b for b in blocks if b is not block and b[0].get("before_sha256") == block[-1]["sha256"]]
                if len(successors) != 1:
                    break
                block = successors[0]
        if len(chain) != len(blocks):
            return (READ_ONLY, reads[-1:]) if reads else (STALE, matching[-2:])
        writes = [e for block in chain for e in block]
    for w in writes[-1:]:
        if w not in current or w["kind"] != "write_file":
            continue
        valid_reads = [r for r in reads if r["session"] == w["session"] and r["operation_id"] > w["operation_id"]
                       and not any(e["kind"] == "write_file" and e["session"] == w["session"]
                                   and w["operation_id"] < e["operation_id"] < r["operation_id"] for e in matching)]
        if valid_reads:
            return PROVEN, [w, valid_reads[-1]]
    if reads:
        return READ_ONLY, reads[-1:]
    if matching:
        return STALE, matching[-2:]
    return NONE, []


def validate(root, catalog_path, expected_catalog_sha256):
    root = root.resolve(strict=True)
    raw = catalog_path.read_bytes()
    if sha(raw) != expected_catalog_sha256:
        raise ValueError("CATALOG_TRUST_PIN_MISMATCH")
    catalog = strict_json(raw)
    if (catalog.get("schema") != SCHEMA or Path(catalog["project_root"]).resolve() != root
            or catalog.get("record_trust") != "REVIEWED_LOCAL_RPC_RECORDINGS_NOT_SERVER_SIGNATURES"):
        raise ValueError("CATALOG_IDENTITY_OR_TRUST_MISMATCH")
    rows, ignored = inventory(root)
    events, errors, session_failures = [], [], []
    if not catalog["sessions"]:
        raise ValueError("EMPTY_EVIDENCE_CATALOG")
    session_roots = [str(Path(s["root"]).resolve()).casefold() for s in catalog["sessions"]]
    if len(set(session_roots)) != len(session_roots):
        raise ValueError("DUPLICATE_EVIDENCE_SESSION")
    for session in catalog["sessions"]:
        try:
            ev, er = verify_session(session, root, catalog["project_identity"])
            events.extend(ev)
            errors.extend(er)
        except (OSError, ValueError, KeyError, TypeError) as exc:
            session_failures.append({"session": session.get("root"), "reason": str(exc)})
    for row in rows:
        if row["included"]:
            row["evidence_status"], row["evidence"] = assess(row, events)
        else:
            row["evidence_status"], row["evidence"] = "EXCLUDED_NOT_A_CODE_PROOF", []
    included = [r for r in rows if r["included"]]
    counts = dict(Counter(r["evidence_status"] for r in included))
    proven = counts.get(PROVEN, 0)
    # A fresh end snapshot detects files added/removed/modified during validation.
    end_rows, end_ignored = inventory(root)
    inventory_hash = sha(canonical([{k:v for k,v in r.items() if k not in {"evidence_status", "evidence"}} for r in rows]))
    if inventory_hash != sha(canonical(end_rows)) or ignored != end_ignored:
        raise ValueError("WORKSPACE_CHANGED_DURING_VALIDATION")
    return {"schema": SCHEMA, "validator_status": "PASS" if included and proven == len(included) and not session_failures else "FAIL",
            "scope": "FULL_CURRENT_WORKTREE_CARRIERS_NOT_ONLY_CHANGED_SCRIPTS", "inventory_sha256": inventory_hash,
            "catalog_sha256": expected_catalog_sha256, "head": git(root, "rev-parse", "HEAD").decode().strip(),
            "tracked_and_untracked_count": len(rows), "included_count": len(included), "satisfied_count": proven,
            "unsatisfied_count": len(included)-proven, "excluded_count": len(rows)-len(included), "evidence_status_counts": counts,
            "exclusion_counts": dict(Counter(r["basis"] for r in rows if not r["included"])),
            "ignored_source_boundary": {"policy": "EXISTING_GIT_SOURCE_BOUNDARY_AND_GITIGNORE", **ignored,
                                        "gitignore_sha256": sha((root/".gitignore").read_bytes())},
            "rows": rows, "invalid_operations": errors, "session_failures": session_failures,
            "trust_limit": "Caller pin must come from reviewed retained real calls. Local records are not server-signed and cannot prove unrecovered historical authorship.",
            "required_gate_integrated": False, "asset_gate_green": False, "commercial_acceptance": False}


def verify_current_write_triplet(path, operations):
    """Verify a real current content transition, NOT unrecovered historical authorship.

    The caller must bind the recordings and project identity. This helper never
    upgrades assess(), clears a session mutation barrier, or fabricates a write.
    """
    if not isinstance(operations, list) or len(operations) != 3:
        raise ValueError("CURRENT_DELTA_THREE_OPERATIONS_REQUIRED")
    decoded = []
    ids = []
    for operation in operations:
        request, response = operation["request"], operation["response"]
        data = rpc_pair(request, response, operation["http_status"])
        if request.get("method") != "tools/call":
            raise ValueError("CURRENT_DELTA_CALL_REQUIRED")
        args = request["params"]["arguments"]
        if args.get("path") != "res://" + path or data.get("path") != "res://" + path:
            raise ValueError("CURRENT_DELTA_TARGET_MISMATCH")
        decoded.append((request["params"]["name"], args, data))
        ids.append(request["id"])
    if ids != list(range(ids[0], ids[0] + 3)):
        raise ValueError("CURRENT_DELTA_NOT_CONTIGUOUS")
    if decoded[0][0] != "read_file" or decoded[2][0] != "read_file":
        raise ValueError("CURRENT_DELTA_FULL_READS_REQUIRED")
    for _, args, data in (decoded[0], decoded[2]):
        try:
            complete_read_content(args, data)
        except ValueError as exc:
            raise ValueError("CURRENT_DELTA_INCOMPLETE_READ") from exc
    before = decoded[0][2]["content"]
    kind, args, data = decoded[1]
    if kind == "patch_script":
        if set(args) - {"path", "find", "replace", "prepend", "append"}:
            raise ValueError("CURRENT_DELTA_PATCH_ARGUMENTS")
        if any(not isinstance(args.get(key, ""), str) for key in ("find", "replace", "prepend", "append")):
            raise ValueError("CURRENT_DELTA_PATCH_ARGUMENT_TYPE")
        find = args.get("find", "")
        if find and find not in before:
            raise ValueError("CURRENT_DELTA_PATCH_PREIMAGE")
        expected = before.replace(find, args.get("replace", "")) if find else before
        expected = args.get("prepend", "") + expected + args.get("append", "")
    elif kind == "write_file":
        expected = args.get("content")
        if not isinstance(expected, str):
            raise ValueError("CURRENT_DELTA_WRITE_CONTENT")
    else:
        raise ValueError("CURRENT_DELTA_WRITE_REQUIRED")
    if expected == before:
        raise ValueError("CURRENT_DELTA_NOOP_NOT_PROOF")
    payload = expected.encode("utf-8")
    if (not wire_integer(data.get("bytes_written")) or data["bytes_written"] != len(payload)
            or not isinstance(data.get("editor_sync"), dict)
            or data["editor_sync"].get("failure_reason") != ""):
        raise ValueError("CURRENT_DELTA_WRITE_INCOMPLETE")
    if decoded[2][2]["content"] != expected:
        raise ValueError("CURRENT_DELTA_READBACK_MISMATCH")
    return {"path": path, "before_sha256": sha(before.encode("utf-8")),
            "sha256": sha(payload), "size_bytes": len(payload), "operation_ids": ids,
            "kind": kind, "status": "CURRENT_TRANSITION_VERIFIED_NOT_HISTORICAL_AUTHORSHIP"}


def verify_current_body_chain(path, before_sha256, operations):
    """Replay complete current content transitions; caller must prove real calls.

    Unknown HTTP is not changed to 200. Creation means added to the reviewed
    input set, never proof of physical absence before the first write. This
    helper cannot clear assess() barriers or grant historical provenance.
    """
    if (not isinstance(path, str) or not path or path.startswith("/")
            or ":" in path or "\\" in path or any(p in {"", ".", ".."} for p in path.split("/"))):
        raise ValueError("BODY_CHAIN_NONCANONICAL_TARGET")
    if before_sha256 is not None and not re.fullmatch(r"[0-9a-f]{64}", str(before_sha256)):
        raise ValueError("BODY_CHAIN_BAD_PARENT_HASH")
    if not isinstance(operations, list) or not operations:
        raise ValueError("BODY_CHAIN_OPERATIONS_MISSING")
    content, last_id, pending, previous_read = None, 0, False, None
    transitions, read_ids = [], []
    for operation in operations:
        request, response = operation["request"], operation["response"]
        data = rpc_body(request, response)
        if request.get("method") != "tools/call" or request["id"] <= last_id:
            raise ValueError("BODY_CHAIN_ORDER_OR_METHOD")
        last_id = request["id"]
        name = request["params"]["name"]
        args = request["params"]["arguments"]
        if args.get("path") != "res://" + path or data.get("path") != "res://" + path:
            raise ValueError("BODY_CHAIN_TARGET_MISMATCH")
        if name == "read_file":
            observed = complete_read_content(args, data)
            if content is None:
                if before_sha256 is None or sha(observed.encode("utf-8")) != before_sha256:
                    raise ValueError("BODY_CHAIN_PREIMAGE_NOT_PARENT")
            elif observed != content:
                raise ValueError("BODY_CHAIN_READBACK_MISMATCH")
            content = observed
            read_ids.append(last_id)
            previous_read = last_id
            if pending:
                transitions[-1]["after_read_id"] = last_id
                pending = False
            continue
        if name not in {"write_file", "patch_script"}:
            raise ValueError("BODY_CHAIN_UNREVIEWED_OPERATION")
        if pending:
            raise ValueError("BODY_CHAIN_MISSING_INTERMEDIATE_READ")
        if content is None and (before_sha256 is not None or name != "write_file"):
            raise ValueError("BODY_CHAIN_PREIMAGE_REQUIRED")
        prior = None if content is None else sha(content.encode("utf-8"))
        if name == "write_file":
            if set(args) != {"path", "content"} or not isinstance(args["content"], str):
                raise ValueError("BODY_CHAIN_WRITE_ARGUMENTS")
            expected = args["content"]
        else:
            if (set(args) != {"path", "find", "replace"}
                    or not isinstance(args["find"], str) or not args["find"]
                    or not isinstance(args["replace"], str)):
                raise ValueError("BODY_CHAIN_PATCH_ARGUMENTS")
            if content.count(args["find"]) != 1:
                raise ValueError("BODY_CHAIN_PATCH_NOT_UNIQUE")
            expected = content.replace(args["find"], args["replace"])
        if content == expected:
            raise ValueError("BODY_CHAIN_NOOP_NOT_PROOF")
        payload = expected.encode("utf-8")
        if (not wire_integer(data.get("bytes_written")) or data["bytes_written"] != len(payload)
                or not isinstance(data.get("editor_sync"), dict)
                or data["editor_sync"].get("failure_reason") != ""):
            raise ValueError("BODY_CHAIN_WRITE_INCOMPLETE")
        transitions.append({"before_read_id": previous_read, "write_id": last_id,
                            "before_sha256": prior, "after_sha256": sha(payload),
                            "size_bytes": len(payload), "tool": name})
        content, pending = expected, True
    if pending or not transitions:
        raise ValueError("BODY_CHAIN_COMPLETE_WRITE_READ_REQUIRED")
    return {"path": path, "before_sha256": before_sha256,
            "sha256": sha(content.encode("utf-8")), "size_bytes": len(content.encode("utf-8")),
            "transitions": transitions, "read_ids": read_ids,
            "status": "BODY_CHAIN_VERIFIED_NOT_ACTUAL_CALL_OR_TRANSPORT_PROOF"}
