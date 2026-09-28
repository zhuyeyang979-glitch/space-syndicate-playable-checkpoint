"""In-memory adversarial fixtures for the actual worktree MCP consumer.
Synthetic fixtures stay in memory and are never accepted as project provenance.
"""
from __future__ import annotations
import copy
import json
from pathlib import Path
from unittest.mock import patch
import v076_full_code_mcp_provenance as m


def main():
    cases = []
    def check(name, value):
        cases.append({"case": name, "pass": bool(value)})
    def rejected(name, fn, reason):
        try:
            fn()
            check(name, False)
        except (ValueError, KeyError, TypeError) as exc:
            check(name, reason in str(exc))
    for path in ("scripts/main.gd", "tools/check.py", "scripts/tools/bench.gd", "tests/f.gd", "docs/generate.py",
                 "reports/capture.gd", "assets/third_party/a.gdshader", "addons/p.gd", ".github/workflows/gate.yml",
                 ".mcp.json", "project.godot", "plugin.cfg", "scenes/a.tscn", "resources/a.tres", "reports/evidence.json",
                 "unknown.carrier", "assets/a.bin", "generated/code.js", "x.import"):
        check("include:"+path, m.classify(path, b"test")[0])
    check("executable_markdown", m.classify("docs/runbook.md", b"~~~powershell\nWrite-Output 'x'\n~~~")[0])
    check("embedded_scene_entire_bytes", m.classify("a.tscn", b'[sub_resource type="GDScript"]\nscript/source = "extends Node"')[2][0]["line"] == 2)
    check("svg_script_included", m.classify("a.svg", b"<svg><script>go()</script></svg>")[0])
    check("svg_handler_included", m.classify("a.svg", b'<svg onload="go()"/>')[0])
    check("fake_uid_included", m.classify("a.uid", b"extends Node")[0])
    check("proper_uid_excluded", not m.classify("a.uid", b"uid://abc123\n")[0])
    check("proper_digest_excluded", not m.classify("a.sha256", b"a"*64)[0])
    check("fake_digest_included", m.classify("a.sha256", b"print(1)")[0])
    check("markdown_conservatively_included", m.classify("x.md", b"ordinary historical prose")[0])
    rejected("duplicate_keys", lambda: m.strict_json(b'{"x":1,"x":2}'), "DUPLICATE")
    rejected("nan", lambda: m.strict_json(b'{"x":NaN}'), "NONFINITE")
    for value in (True, "1", 1.5, None):
        check("wire_number_reject:"+repr(value), not m.wire_integer(value))
    check("godot_integral_float_valid", m.wire_integer(1.0))

    root = Path(__file__).resolve().parents[2]
    target = "tools/v076/v076_full_code_mcp_provenance.py"
    payload = b"fixture only\n"
    digest = m.sha(payload)
    def fixture():
        records = []
        def op(oid, method, params, result):
            records.append({"request":{"jsonrpc":"2.0","id":oid,"method":method,"params":params},
                            "response":{"jsonrpc":"2.0","id":float(oid),"result":result},"status":200})
        def result(data):
            return {"isError":False,"structuredContent":data,"content":[{"type":"text","text":json.dumps(data)}]}
        op(1,"initialize",{"protocolVersion":"2025-11-25"},{"protocolVersion":"2025-11-25","serverInfo":{"projectIdentity":"fixture-project","name":"Funplay MCP Server - Godot","version":"0.9.6"}})
        op(2,"tools/call",{"name":"get_project_info","arguments":{}},result({"project_root":str(root),"project_identity":"fixture-project"}))
        op(3,"tools/call",{"name":"write_file","arguments":{"path":"res://"+target,"content":payload.decode()}},result({"path":"res://"+target,"bytes_written":float(len(payload))}))
        op(4,"tools/call",{"name":"read_file","arguments":{"path":"res://"+target,"max_chars":10000}},result({"path":"res://"+target,"content":payload.decode()}))
        return records
    def sync(record):
        r = record["response"]["result"]
        r["content"][0]["text"] = json.dumps(r["structuredContent"])
    def session_test(records, index_mutate=None, raw_mutate=None):
        files, ops, landings = {}, [], []
        for rec in records:
            oid = rec["request"]["id"]
            prefix = f"{oid:03d}-fixture"
            rq, rs = prefix+".request.json", prefix+".response.json"
            files[rq], files[rs] = m.canonical(rec["request"]), m.canonical(rec["response"])
            op = {"id":oid,"label":"fixture","status":rec["status"],"request_sha256":m.sha(files[rq]),"response_sha256":m.sha(files[rs])}
            ops.append(op)
            if rec["request"].get("params",{}).get("name") == "write_file":
                landings.append({"path":target,"before_sha256":"b"*64,"after_sha256":digest,"operation":op})
        index = {"operation_records":ops,"landings":landings}
        if index_mutate:
            index_mutate(index)
        files["index.json"] = m.canonical(index)
        seal = {"files":[{"path":p,"sha256":m.sha(b)} for p,b in files.items()]}
        files["seal.json"] = m.canonical(seal)
        session = {"root":str(root),"seal":{"path":"seal.json","sha256":m.sha(files["seal.json"])},"index":{"path":"index.json","sha256":m.sha(files["index.json"])}}
        if raw_mutate:
            raw_mutate(files)
        class File:
            def __init__(self,path): self.path=path
            def read_bytes(self): return files[self.path]
        def regular(_, resource):
            name=resource.removeprefix("res://")
            if ".." in name.split("/"):
                raise ValueError("NONCANONICAL_RESOURCE_PATH")
            if name == target:
                return File(name)
            if name not in files:
                raise ValueError("SOURCE_FILE_MISSING:"+name)
            return File(name)
        with patch.object(m,"_regular_source",side_effect=regular):
            return m.verify_session(session,root,"fixture-project")
    row = {"path":target,"sha256":digest,"size_bytes":len(payload)}
    events, errors = session_test(fixture())
    check("valid_complete_session", not errors and m.assess(row,events)[0] == m.PROVEN)
    for name, mutate, expected in (
        ("failed_write", lambda r:r[2]["response"]["result"].__setitem__("isError",True), "RPC_TOOL_FAILED"),
        ("string_error_flag", lambda r:r[2]["response"]["result"].__setitem__("isError","false"), "RPC_TOOL_FAILED"),
        ("transport_failure", lambda r:r[2].__setitem__("status",500), "RPC_TRANSPORT_FAILED"),
        ("wrong_response_id", lambda r:r[2]["response"].__setitem__("id",9), "RPC_ID_OR_RESULT_INVALID"),
        ("boolean_id", lambda r:r[2]["response"].__setitem__("id",True), "RPC_ID_OR_RESULT_INVALID"),
        ("incomplete_write", lambda r:r[2]["response"]["result"]["structuredContent"].__setitem__("bytes_written",1), "WRITE_INCOMPLETE"),
        ("wrong_path", lambda r:r[2]["response"]["result"]["structuredContent"].__setitem__("path","res://wrong.gd"), "MCP_TARGET_MISMATCH"),
        ("truncated_read", lambda r:r[3]["response"]["result"]["structuredContent"].__setitem__("truncated",True), "READBACK_INCOMPLETE"),
        ("missing_content", lambda r:r[3]["response"]["result"]["structuredContent"].pop("content"), "READBACK_INCOMPLETE"),
        ("read_version_mismatch", lambda r:r[3]["response"]["result"]["structuredContent"].__setitem__("content","old"), None),
    ):
        r = fixture(); mutate(r); sync(r[2]); sync(r[3])
        ev, er = session_test(r)
        check(name, m.assess(row,ev)[0] != m.PROVEN and (expected is None or any(expected in e["reason"] for e in er)))
    r=fixture();r[3]["response"]["result"]["content"][0]["text"]="{}"
    ev,er=session_test(r)
    check("text_structured_disagree", m.assess(row,ev)[0]!=m.PROVEN and any("CONFLICT" in e["reason"] for e in er))
    r=fixture();r[1]["response"]["result"]["structuredContent"]["project_identity"]="another";sync(r[1])
    rejected("wrong_project",lambda:session_test(r),"SESSION_IDENTITY_FAILED")
    r=fixture();r[0]["response"]["result"]["serverInfo"]["projectIdentity"]="another"
    rejected("wrong_server",lambda:session_test(r),"SESSION_IDENTITY_FAILED")
    rejected("missing_indexed_call",lambda:session_test(fixture(),lambda i:i["operation_records"].pop()),"RAW_OPERATION_COVERAGE")
    rejected("tampered_raw",lambda:session_test(fixture(),raw_mutate=lambda f:f.__setitem__("003-fixture.request.json",b"{}")),"SEALED_ARTIFACT_DRIFT")
    rejected("missing_raw",lambda:session_test(fixture(),raw_mutate=lambda f:f.pop("003-fixture.request.json")),"SOURCE_FILE_MISSING")
    ev,er=session_test(fixture(),lambda i:i["landings"].clear())
    check("missing_landing",m.assess(row,ev)[0]!=m.PROVEN and any("LANDING" in e["reason"] for e in er))
    ev,er=session_test(fixture(),lambda i:i["landings"][0].__setitem__("before_sha256",digest))
    check("mechanical_noop_rejected",m.assess(row,ev)[0]!=m.PROVEN and any("NOOP" in e["reason"] for e in er))
    check("read_only_is_not_write",m.assess(row,[events[1]])[0]==m.READ_ONLY)
    check("write_without_read_is_not_pass",m.assess(row,[events[0]])[0]!=m.PROVEN)
    check("missing_records_not_pass",m.assess(row,[])[0]==m.NONE)
    changed={**row,"sha256":"c"*64}
    check("current_content_change_invalidates_old",m.assess(changed,events)[0]==m.STALE)
    cross=copy.deepcopy(events);cross[1]["session"]="other"
    check("cross_session_no_splicing",m.assess(row,cross)[0]!=m.PROVEN)
    backwards=copy.deepcopy(events);backwards[1]["operation_id"]=2
    check("read_before_write_not_pass",m.assess(row,backwards)[0]!=m.PROVEN)
    later={**events[0],"operation_id":5,"sha256":"c"*64}
    check("later_different_write_blocks_old_green",m.assess(row,events+[later])[0]!=m.PROVEN)
    check("later_failed_write_blocks_old_green",m.assess(row,events+[{**later,"kind":"unverified_write"}])[0]!=m.PROVEN)
    class Catalog:
        def read_bytes(self):return b'{}'
    rejected("forged_catalog_without_trusted_pin",lambda:m.validate(root,Catalog(),"0"*64),"CATALOG_TRUST_PIN_MISMATCH")
    check("markdown_indented_code",m.classify("a.md",b"    print(1)\n")[0])
    check("markdown_html_handler",m.classify("a.md",b'<img onerror="go()">')[0])
    check("svg_foreign_object",m.classify("a.svg",b'<svg><foreignObject><iframe srcdoc="&lt;script&gt;go()"/></foreignObject></svg>')[0])
    check("text_disguised_as_png",m.classify("a.png",b"extends Node")[0])
    check("png_signature_media",not m.classify("a.png",b"\x89PNG\r\n\x1a\n"+b"\0"*16)[0])
    barriers=[]
    m.mutation_barrier(barriers,{"method":"tools/call","params":{"name":"write_file","arguments":{"path":"res://"+target}}},root,"late",5)
    check("unpaired_write_blocks_prior",m.assess(row,events+barriers)[0]!=m.PROVEN)
    check("unpaired_write_order_independent",m.assess(row,barriers+events)[0]!=m.PROVEN)
    barriers=[]
    m.mutation_barrier(barriers,{"method":"tools/call","params":{"name":"execute_code","arguments":{"code":"FileAccess.open('res://x',FileAccess.WRITE)"}}},root,"late",5)
    check("execute_code_unknown_blocks_prior",m.assess(row,events+barriers)[0]!=m.PROVEN)
    check("execute_code_order_independent",m.assess(row,barriers+events)[0]!=m.PROVEN)
    r=fixture()
    pre=copy.deepcopy(r[3]);pre["request"]["id"]=3;pre["response"]["id"]=3.0
    r[2]["request"]["id"]=4;r[2]["response"]["id"]=4.0
    r[3]["request"]["id"]=5;r[3]["response"]["id"]=5.0
    r.insert(2,pre)
    ev,er=session_test(r,lambda i:i["landings"][0].__setitem__("before_sha256",None))
    check("noop_cannot_claim_new_after_pre_read",m.assess(row,ev)[0]!=m.PROVEN and any("PREWRITE_OBSERVATION_CONFLICT" in e["reason"] for e in er))
    newwrite={**events[0],"session":"new","before_sha256":"f"*64}
    newread={**events[1],"session":"new"}
    check("unlinked_sessions_no_false_green",m.assess(row,events+[newwrite,newread])[0]!=m.PROVEN)
    check("unlinked_sessions_reorder_no_green",m.assess(row,[newwrite,newread]+events)[0]!=m.PROVEN)
    with patch.object(m,"collect_graph",side_effect=ValueError("REFERENCED_RESOURCE_NOT_IN_INVENTORY")):
        rejected("ignored_production_reference_rejected",lambda:m.inventory(root),"REFERENCED_RESOURCE_NOT_IN_INVENTORY")
    with patch.object(m,"collect_graph",side_effect=ValueError("RESOURCE_PATH_OUTSIDE_PROJECT")):
        rejected("out_of_root_reference_rejected",lambda:m.inventory(root),"RESOURCE_PATH_OUTSIDE_PROJECT")
    with patch.object(m,"collect_graph",side_effect=ValueError("SOURCE_FILE_MISSING")):
        rejected("missing_asset_reference_rejected",lambda:m.inventory(root),"SOURCE_FILE_MISSING")
    for payload_md in (b"     print(1)",b"        print(1)",b"\t\tprint(1)",b"\t    print(1)",b"> ~~~python\n> print(1)\n> ~~~"):
        check("markdown_nested:"+repr(payload_md),m.classify("a.md",payload_md)[0])
    for extension, fake in (("wav",b"RIFF = 1\nprint(1)\n"),("ogg",b"OggS = 1\nprint(1)\n"),("mp3",b"ID3=1\nprint(1)\n"),("otf",b"OTTO=1\nprint(1)\n")):
        check("media_text_spoof:"+extension,m.classify("a."+extension,fake)[0])
    for alias in ("res://tools/../tools/check.py","res://TOOLS/CHECK.PY","res://tools\\check.py"):
        barriers=[]
        m.mutation_barrier(barriers,{"method":"tools/call","params":{"name":"write_file","arguments":{"path":alias}}},root,"late",5)
        check("ambiguous_write_barrier:"+alias,m.assess(row,events+barriers)[0]!=m.PROVEN)
    for md in (b">     print(1)",b"   \tprint(1)"):
        check("complex_markdown_code:"+repr(md),m.classify("a.md",md)[0])
    for ext,payload_text in (("mp3",b'ID3=1\n\fprint("fixture")\n'),("otf",b'OTTO=1\n\fprint("fixture")\n')):
        check("formfeed_text_source:"+ext,m.classify("a."+ext,payload_text)[0])

    # These synthetic transitions exercise the real adapter, not provenance of repo files.
    def transition_fixture(kind="patch_script"):
        before = "old old\n"
        after = "prefix new new\nend"
        rows = []
        def append(oid, tool, args, data):
            rows.append({"http_status": 200, "request": {"jsonrpc": "2.0", "id": oid,
                "method": "tools/call", "params": {"name": tool, "arguments": {"path": "res://" + target, **args}}},
                "response": {"jsonrpc": "2.0", "id": float(oid), "result": {"isError": False,
                "structuredContent": {"path": "res://" + target, **data}, "content": [{"type": "text", "text": ""}]}}})
            sync(rows[-1])
        append(10, "read_file", {"max_chars": 10000}, {"content": before})
        arguments = ({"find": "old", "replace": "new", "prepend": "prefix ", "append": "end"}
                     if kind == "patch_script" else {"content": after})
        append(11, kind, arguments, {"bytes_written": len(after.encode()), "editor_sync": {"failure_reason": ""}})
        append(12, "read_file", {"max_chars": 10000}, {"content": after})
        return rows
    for kind in ("write_file", "patch_script"):
        verified = m.verify_current_write_triplet(target, transition_fixture(kind))
        check("current_transition_" + kind, verified["sha256"] == m.sha(b"prefix new new\nend")
              and verified["kind"] == kind and verified["status"] != m.PROVEN)
    for name, mutate, reason in (
        ("missing_before", lambda x:x.pop(0), "THREE_OPERATIONS"),
        ("missing_after", lambda x:x.pop(), "THREE_OPERATIONS"),
        ("out_of_order", lambda x:x.reverse(), "NOT_CONTIGUOUS"),
        ("not_full_read", lambda x:x[0]["request"]["params"].__setitem__("name", "query_runtime_node"), "FULL_READS"),
        ("failed_transport", lambda x:x[1].__setitem__("http_status", 500), "TRANSPORT_FAILED"),
        ("failed_tool", lambda x:x[1]["response"]["result"].__setitem__("isError", True), "TOOL_FAILED"),
        ("response_id", lambda x:x[1]["response"].__setitem__("id", 55), "ID_OR_RESULT"),
        ("wrong_target", lambda x:x[1]["request"]["params"]["arguments"].__setitem__("path", "res://other.gd"), "TARGET_MISMATCH"),
        ("partial_before", lambda x:x[0]["response"]["result"]["structuredContent"].__setitem__("truncated", True), "INCOMPLETE_READ"),
        ("partial_after", lambda x:x[2]["response"]["result"]["structuredContent"].__setitem__("truncated", True), "INCOMPLETE_READ"),
        ("missing_before_content", lambda x:x[0]["response"]["result"]["structuredContent"].pop("content"), "INCOMPLETE_READ"),
        ("only_replace_first", lambda x:x[2]["response"]["result"]["structuredContent"].__setitem__("content", "prefix new old\nend"), "READBACK_MISMATCH"),
        ("missing_find", lambda x:x[1]["request"]["params"]["arguments"].__setitem__("find", "absent"), "PATCH_PREIMAGE"),
        ("wrong_arg_type", lambda x:x[1]["request"]["params"]["arguments"].__setitem__("append", 1), "ARGUMENT_TYPE"),
        ("extra_argument", lambda x:x[1]["request"]["params"]["arguments"].__setitem__("unknown", True), "PATCH_ARGUMENTS"),
        ("short_write", lambda x:x[1]["response"]["result"]["structuredContent"].__setitem__("bytes_written", 1), "WRITE_INCOMPLETE"),
        ("boolean_write_bytes", lambda x:x[1]["response"]["result"]["structuredContent"].__setitem__("bytes_written", True), "WRITE_INCOMPLETE"),
        ("failed_editor_sync", lambda x:x[1]["response"]["result"]["structuredContent"]["editor_sync"].__setitem__("failure_reason", "failed"), "WRITE_INCOMPLETE"),
        ("read_only_not_write", lambda x:x[1]["request"]["params"].__setitem__("name", "read_file"), "WRITE_REQUIRED"),
        ("mechanical_noop", lambda x:x[1]["request"]["params"].__setitem__("arguments", {"path": "res://" + target}), "NOOP_NOT_PROOF"),
    ):
        fixture_rows = transition_fixture()
        mutate(fixture_rows)
        for rec in fixture_rows:
            sync(rec)
        rejected("current_transition_" + name, lambda:m.verify_current_write_triplet(target, fixture_rows), reason)
    # Adding this scoped adapter must not weaken historical provenance barriers.
    check("current_transition_does_not_clear_historical_barrier", m.assess(row, events + [
        {"path": "*", "kind": "unverified_write", "sha256": None, "size_bytes": None,
         "session": "unknown", "operation_id": 100}])[0] != m.PROVEN)


    for name, args, data in (
        ("marker_without_flag", {"max_chars": 200}, {"content": "prefix\n...[truncated]"}),
        ("exceeds_requested_limit", {"max_chars": 200}, {"content": "a" * 201}),
        ("exceeds_server_clamp", {"max_chars": 2000000}, {"content": "a" * 500001}),
        ("boolean_limit", {"max_chars": True}, {"content": "a"}),
        ("string_limit", {"max_chars": "1000"}, {"content": "a"}),
        ("missing_content", {}, {}),
    ):
        rejected("actual_read_protocol_" + name, lambda:m.complete_read_content(args, data), "INCOMPLETE")
    check("read_protocol_clamp_exact_valid", len(m.complete_read_content({"max_chars": 2000000}, {"content": "a" * 500000})) == 500000)
    check("read_protocol_unicode_char_not_bytes", m.complete_read_content({"max_chars": 200}, {"content": "\u592a" * 200}) == "\u592a" * 200)
    r = fixture()
    r[3]["response"]["result"]["structuredContent"]["content"] = "prefix\n...[truncated]"
    sync(r[3])
    ev, er = session_test(r)
    check("full_verifier_rejects_real_server_truncation", m.assess(row, ev)[0] != m.PROVEN and any("READBACK_INCOMPLETE" in e["reason"] for e in er))
    r = transition_fixture("write_file")
    r[0]["response"]["result"]["structuredContent"]["content"] = "prefix\n...[truncated]"
    sync(r[0])
    rejected("current_transition_rejects_truncated_before_even_full_write", lambda:m.verify_current_write_triplet(target, r), "INCOMPLETE_READ")


    # Full chains, not just the final triplet; synthetic data is never project proof.
    def body_chain_fixture():
        rows = transition_fixture("write_file")
        write, read = copy.deepcopy(rows[1]), copy.deepcopy(rows[2])
        write["request"]["id"], write["response"]["id"] = 13, 13.0
        read["request"]["id"], read["response"]["id"] = 14, 14.0
        write["request"]["params"]["arguments"]["content"] = "final version\n"
        write["response"]["result"]["structuredContent"]["bytes_written"] = len(b"final version\n")
        read["response"]["result"]["structuredContent"]["content"] = "final version\n"
        sync(write); sync(read)
        return rows + [write, read]
    parent_hash = m.sha(b"old old\n")
    body = m.verify_current_body_chain(target, parent_hash, body_chain_fixture())
    check("body_chain_two_transitions", len(body["transitions"]) == 2 and body["sha256"] == m.sha(b"final version\n"))
    check("body_chain_no_historical_promotion", body["status"] == "BODY_CHAIN_VERIFIED_NOT_ACTUAL_CALL_OR_TRANSPORT_PROOF")
    creation = m.verify_current_body_chain(target, None, body_chain_fixture()[1:])
    check("body_chain_added_to_scope_not_physical_creation", creation["transitions"][0]["before_read_id"] is None)
    unknown_http = body_chain_fixture()
    for record in unknown_http:
        record["http_status"] = None
    check("body_chain_unknown_http_not_fabricated", m.verify_current_body_chain(target, parent_hash, unknown_http)["sha256"] == body["sha256"]
          and all(r["http_status"] is None for r in unknown_http))
    rejected("global_transport_still_required", lambda:m.rpc_pair(unknown_http[0]["request"], unknown_http[0]["response"], None), "TRANSPORT_FAILED")
    for name, mutate, reason in (
        ("missing_initial_read", lambda r:r.pop(0), "PREIMAGE_REQUIRED"),
        ("missing_intermediate_read", lambda r:r.pop(2), "MISSING_INTERMEDIATE_READ"),
        ("missing_final_read", lambda r:r.pop(), "COMPLETE_WRITE_READ_REQUIRED"),
        ("tail_only", lambda r:r.__setitem__(slice(None), r[2:]), "PREIMAGE_NOT_PARENT"),
        ("duplicate_id", lambda r:r[3]["request"].__setitem__("id", 12), "ID_OR_RESULT"),
        ("wrong_path", lambda r:r[1]["request"]["params"]["arguments"].__setitem__("path", "res://other.gd"), "TARGET_MISMATCH"),
        ("failed_middle_write", lambda r:r[1]["response"]["result"].__setitem__("isError", True), "TOOL_FAILED"),
        ("incomplete_middle_read", lambda r:r[2]["response"]["result"]["structuredContent"].__setitem__("truncated", True), "READBACK_INCOMPLETE"),
        ("changed_readback", lambda r:r[2]["response"]["result"]["structuredContent"].__setitem__("content", "other"), "READBACK_MISMATCH"),
        ("unknown_operation", lambda r:r[1]["request"]["params"].__setitem__("name", "execute_code"), "UNREVIEWED_OPERATION"),
        ("short_write", lambda r:r[1]["response"]["result"]["structuredContent"].__setitem__("bytes_written", 1), "WRITE_INCOMPLETE"),
        ("failed_sync", lambda r:r[1]["response"]["result"]["structuredContent"]["editor_sync"].__setitem__("failure_reason", "failed"), "WRITE_INCOMPLETE"),
        ("write_extra_args", lambda r:r[1]["request"]["params"]["arguments"].__setitem__("other", True), "WRITE_ARGUMENTS"),
        ("no_write", lambda r:r.__setitem__(slice(None), r[:1]), "COMPLETE_WRITE_READ_REQUIRED"),
        ("noop_write", lambda r:r[1]["request"]["params"]["arguments"].__setitem__("content", "old old\n"), "NOOP_NOT_PROOF"),
    ):
        records = body_chain_fixture(); mutate(records)
        for record in records:
            sync(record)
        rejected("body_chain_" + name, lambda:m.verify_current_body_chain(target, parent_hash, records), reason)
    for name, find, extra, reason in (
        ("nonunique_find", "old", {}, "PATCH_NOT_UNIQUE"),
        ("empty_find", "", {}, "PATCH_ARGUMENTS"),
        ("append_not_modeled", "old old", {"append": "x"}, "PATCH_ARGUMENTS"),
        ("prepend_not_modeled", "old old", {"prepend": "x"}, "PATCH_ARGUMENTS"),
    ):
        records = body_chain_fixture()
        records[1]["request"]["params"] = {"name":"patch_script", "arguments":{"path":"res://"+target,"find":find,"replace":"new",**extra}}
        rejected("body_chain_" + name, lambda:m.verify_current_body_chain(target, parent_hash, records), reason)
    for bad_path in ("../x.py", "a//x.py", "res://x.py", "a\\x.py"):
        rejected("body_chain_target_"+bad_path, lambda:m.verify_current_body_chain(bad_path,parent_hash,body_chain_fixture()), "NONCANONICAL_TARGET")
    rejected("body_chain_bad_parent", lambda:m.verify_current_body_chain(target,"old",body_chain_fixture()), "BAD_PARENT_HASH")

    bad = [c["case"] for c in cases if not c["pass"]]
    print(json.dumps({"status":"FAIL" if bad else "PASS","case_count":len(cases),"failure_count":len(bad),"failures":bad,"cases":cases,"scope":"IN_MEMORY_NEGATIVES_NOT_MCP_PROVENANCE"},indent=2))
    return bool(bad)


if __name__=="__main__":
    raise SystemExit(main())
