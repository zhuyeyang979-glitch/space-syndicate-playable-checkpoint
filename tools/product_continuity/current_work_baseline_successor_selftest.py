"""Focused finite-successor negatives; fixtures cannot authorize project work."""
from __future__ import annotations
import copy
import json
from unittest import mock
from pathlib import Path
import current_work_baseline_successor as s


def main():
    cases = []
    def check(name, condition):
        cases.append({"case": name, "pass": bool(condition)})
    def reject(name, action, token):
        try:
            action()
            check(name, False)
        except (ValueError, KeyError, TypeError) as exc:
            check(name, token in str(exc))
    def ref(n):
        return {"path": f"preflight{n:03}.json", "sha256": str(n) * 64}
    a,b,c,d = [ref(n) for n in (1,2,3,4)]
    A,B,C = (a,{}),(b,{"predecessor":a}),(c,{"predecessor":b})
    check("graph_order_not_authority", s.validate_linear_preflight_chain([C,A,B],c,a) == (a,b,c))
    check("graph_legal_following_leaf", s.validate_linear_preflight_chain([C,A,(d,{"predecessor":c}),B],d,a) == (a,b,c,d))
    for name,nodes,selected,token in (
        ("duplicate_path",[A,B,B],b,"DUPLICATE_PATH"),
        ("duplicate_path_other_hash",[A,B,(dict(b,sha256="f"*64),{"predecessor":b})],b,"DUPLICATE_PATH"),
        ("missing_parent",[A,(b,{"predecessor":d})],b,"PREDECESSOR_REFERENCE_MISSING"),
        ("parent_hash_mismatch",[A,(b,{"predecessor":dict(a,sha256="f"*64)})],b,"PREDECESSOR_REFERENCE_MISSING"),
        ("root_parent",[(a,{"predecessor":d}),B,C],c,"FIXED_ROOT_HAS_PARENT"),
        ("second_root",[A,(b,{}),C],c,"ADDITIONAL_ROOT"),
        ("disconnected_cycle",[A,(b,{"predecessor":c}),C],c,"CYCLE_OR_DISCONNECTED"),
        ("fork",[A,B,(c,{"predecessor":a})],c,"FORK"),
        ("rollback_to_ancestor",[A,B,C],b,"SELECTED_NOT_UNIQUE_LEAF"),
        ("unknown_selected",[A,B,C],d,"ROOT_OR_SELECTED_REFERENCE_MISSING"),
        ("missing_root",[B,C],c,"ROOT_OR_SELECTED_REFERENCE_MISSING"),
        ("empty_nodes",[],a,"NODES_MISSING"),
    ):
        reject("graph_"+name,lambda:s.validate_linear_preflight_chain(nodes,selected,a),token)
    reject("graph_bad_reference",lambda:s.validate_linear_preflight_chain([A],{"path":"x","sha256":"bad"},a),"REFERENCE_IDENTITY")
    reject("graph_bad_payload",lambda:s.validate_linear_preflight_chain([(a,[])],a,a),"PAYLOAD_SCHEMA")
    def snapshot(rows):
        return {"files":rows,"files_sha256":s.provenance.sha(s.provenance.canonical(rows))}
    def source(path,content):
        return {"path":path,"sha256":s.provenance.sha(content.encode()),"size_bytes":len(content.encode())}
    before = snapshot([source("a.gd","old"),source("b.gd","same"),source("old.gd","rename")])
    after = snapshot([source("a.gd","new"),source("b.gd","same"),source("new.gd","rename")])
    delta = s.actual_input_delta(before,after)
    check("delta_full_add_modify_delete",[(r["path"],r["change"]) for r in delta] == [("a.gd","M"),("new.gd","A"),("old.gd","D")])
    check("delta_noop_empty",s.actual_input_delta(before,before) == [])
    for name,mutate,token in (
        ("missing_files",lambda x:x.pop("files"),"INPUTS_MISSING"),
        ("duplicate",lambda x:x["files"].append(x["files"][0]),"DUPLICATE_OR_SIZE"),
        ("wrong_hash",lambda x:x.__setitem__("files_sha256","0"*64),"INPUT_SET_HASH"),
        ("unsorted",lambda x:x["files"].reverse(),"INPUT_ORDER"),
        ("boolean_size",lambda x:x["files"][0].__setitem__("size_bytes",True),"DUPLICATE_OR_SIZE"),
        ("path_escape",lambda x:x["files"][0].__setitem__("path","../a.gd"),"NONCANONICAL_PATH"),
        ("missing_row_hash",lambda x:x["files"][0].pop("sha256"),"ROW_SCHEMA"),
    ):
        changed = copy.deepcopy(before);mutate(changed)
        reject("delta_"+name,lambda:s.input_rows(changed),token)

    root = Path(__file__).resolve().parents[2]
    p,q = "tools/a.py","tests/b.gd"
    specs = [{"path":p,"before_sha256":s.provenance.sha(b"a0"),"sha256":s.provenance.sha(b"a2")},
             {"path":q,"before_sha256":s.provenance.sha(b"b0"),"sha256":s.provenance.sha(b"b1")}]
    def fixtures():
        records = []
        def op(name,args,data):
            oid=len(records)+1
            records.append({"id":oid,"tool":name,"transport_http_observed":200,
                "request":{"jsonrpc":"2.0","id":oid,"method":"tools/call","params":{"name":name,"arguments":args}},
                "response":{"jsonrpc":"2.0","id":float(oid),"result":{"isError":False,"structuredContent":data,"content":[]}}})
        def read(path,value):op("read_file",{"path":"res://"+path,"max_chars":500000},{"path":"res://"+path,"content":value})
        def write(path,value):op("write_file",{"path":"res://"+path,"content":value},{"path":"res://"+path,"bytes_written":len(value.encode()),"editor_sync":{"failure_reason":""}})
        op("get_project_info",{},{"project_root":str(root),"project_identity":s.PROJECT_IDENTITY})
        read(p,"a0");read(q,"b0");write(p,"a1");read(p,"a1");write(q,"b1");read(q,"b1");write(p,"a2");read(p,"a2")
        return records
    def packed(records):
        files,rows = {},[]
        for record in records:
            row = {k:v for k,v in record.items() if k not in {"request","response"}}
            result = record["response"]["result"]
            if "structuredContent" in result and not result.get("content"):
                result["content"]=[{"type":"text","text":json.dumps(result["structuredContent"])}]
            for kind in ("request","response"):
                path=f"{record['id']:04}-fixture.{kind}.json"
                raw=s.provenance.canonical(record[kind]);files[path]=raw
                row[kind]={"path":path,"sha256":s.provenance.sha(raw)}
            rows.append(row)
        def read(ref):
            raw=files[ref["path"]]
            if s.provenance.sha(raw)!=ref["sha256"]:raise ValueError("FIXTURE_RAW_DRIFT")
            return raw
        return {"records":rows},read
    index,reader=packed(fixtures())
    result=s.verify_indexed_source_chains(root,specs,index,2,9,reader)
    check("index_interleaved_sources_complete",len(result["sources"][p]["transitions"])==2 and len(result["sources"][q]["transitions"])==1)
    check("index_no_historical_promotion",result["status"]!="CURRENT_WRITE_AND_EXACT_READBACK")
    for name,mutate,token in (
        ("missing_middle_record",lambda r:r.pop(4),"UNINDEXED_OPERATION"),
        ("duplicate_record",lambda r:r.append(r[4]),"RECORD_IDENTITY"),
        ("wrong_project",lambda r:r[0]["response"]["result"]["structuredContent"].__setitem__("project_identity","other"),"PROJECT_IDENTITY"),
        ("wrong_response_id",lambda r:r[3]["response"].__setitem__("id",77),"ID_OR_RESULT"),
        ("failed_write",lambda r:r[3]["response"]["result"].__setitem__("isError",True),"TOOL_FAILED"),
        ("failed_http",lambda r:r[3].__setitem__("transport_http_observed",500),"TRANSPORT_FAILED"),
        ("boolean_http",lambda r:r[3].__setitem__("transport_http_observed",True),"TRANSPORT_FAILED"),
        ("unknown_http_needs_trace",lambda r:r[3].__setitem__("transport_http_observed",None),"REAL_TRACE_REQUIRED"),
        ("unknown_execute",lambda r:(r[3].__setitem__("tool","execute_code"),r[3]["request"]["params"].__setitem__("name","execute_code")),"UNREVIEWED_EXECUTION"),
        ("foreign_write",lambda r:r[3]["request"]["params"]["arguments"].__setitem__("path","res://tools/c.py"),"UNREVIEWED_MUTATION"),
        ("row_tool_mismatch",lambda r:r[3].__setitem__("tool","read_file"),"TOOL_IDENTITY"),
        ("missing_project_observation",lambda r:r.pop(0),"PROJECT_NOT_OBSERVED"),
    ):
        records=fixtures();mutate(records);idx,read=packed(records)
        reject("index_"+name,lambda:s.verify_indexed_source_chains(root,specs,idx,2,9,read),token)
    records=fixtures();records[3]["transport_http_observed"]=None;idx,read=packed(records)
    reject("index_failed_real_trace",lambda:s.verify_indexed_source_chains(root,specs,idx,2,9,read,lambda *a:False),"REAL_TRACE_FAILED")
    result=s.verify_indexed_source_chains(root,specs,idx,2,9,read,lambda *a:True)
    check("index_trace_does_not_fabricate_http",result["unknown_transport_ids"]==[4] and records[3]["transport_http_observed"] is None)
    reject("index_omitted_reviewed_source",lambda:s.verify_indexed_source_chains(root,specs[:1],index,2,9,reader),"UNREVIEWED_MUTATION")
    bad=copy.deepcopy(specs);bad[0]["sha256"]="0"*64
    reject("index_final_content_mismatch",lambda:s.verify_indexed_source_chains(root,bad,index,2,9,reader),"CURRENT_CONTENT_MISMATCH")
    reject("index_duplicate_scope",lambda:s.verify_indexed_source_chains(root,specs+specs[:1],index,2,9,reader),"SCOPE_IDENTITY")
    reject("index_boolean_interval",lambda:s.verify_indexed_source_chains(root,specs,index,True,9,reader),"INTERVAL")
    # Independent review regressions: identity cannot be supplied after mutation.
    records=fixtures();identity=records.pop(0);records.append(identity)
    for number,row in enumerate(records,1):
        row["id"]=number;row["request"]["id"]=number;row["response"]["id"]=number
    idx,read=packed(records)
    reject("identity_after_writes_rejected",lambda:s.verify_indexed_source_chains(root,specs,idx,1,9,read),"PROJECT_NOT_OBSERVED_BEFORE_OPERATION")
    for name,args in (
        ("csharp_build",{"path":"res://a.cs","language":"csharp","run_build":True,"target":"WriteGeneratedSource"}),
        ("gd_run_build",{"path":"res://tests/b.gd","run_build":True}),
        ("custom_target",{"path":"res://tests/b.gd","target":"WriteGeneratedSource"}),
        ("unknown_validation_key",{"path":"res://tests/b.gd","extra":False}),
    ):
        records=fixtures();row=copy.deepcopy(records[0]);row["id"]=10;row["tool"]="validate_script"
        row["request"]["id"]=10;row["request"]["params"]={"name":"validate_script","arguments":args}
        row["response"]["id"]=10;row["response"]["result"]["structuredContent"]={"ok":True};records.append(row)
        idx,read=packed(records)
        reject("validation_"+name,lambda:s.verify_indexed_source_chains(root,specs,idx,2,10,read),"UNREVIEWED_VALIDATION_EXECUTION")
    row["request"]["params"]["arguments"]={"path":"res://tests/b.gd"};idx,read=packed(records)
    check("exact_gd_validation_observation_allowed",len(s.verify_indexed_source_chains(root,specs,idx,2,10,read)["sources"])==2)
    for target,minimum in s.AFFECTED_TESTS.items():
        name=Path(target).stem.upper()
        if "responsive" in target:
            marker=name+"|"+json.dumps({"status":"PASS","checks":144,"cases":7,"green_cases":7,"rows":[{}]*7,"failures":[]})
        elif "readiness" in target:
            marker=name.removesuffix("_TEST")+"|status=PASS|passed=266|total=266|production_main_scene_used=true|fixture_state_injection_count=0|human_green_claimed=false|direct_method_call_false_green_count=0|real_pointer_trace=[{}]|details=[]"
        else:
            marker=name+"|status=PASS|passed=279|total=279|human_green=false|rows=[{}]|failures=[]"
        check("affected_placeholder_rejected_"+name,not s.affected_marker(target,marker))
        check("affected_failed_"+name,not s.affected_marker(target,marker.replace("PASS","FAIL")))
        check("affected_empty_evidence_"+name,not s.affected_marker(target,marker.replace("[{}]","[]").replace(json.dumps([{}]*7),"[]")))
        check("affected_small_count_"+name,not s.affected_marker(target,marker.replace(str(minimum),"1")))
    check("affected_responsive_wrong_name",not s.affected_marker("res://tests/v075_responsive_viewport_matrix_test.gd",'WRONG_TEST|{"status":"PASS","checks":144,"cases":7,"green_cases":7,"rows":[{},{},{},{},{},{},{}],"failures":[]}'))
    # Actual frozen raw source chains with isolated modified envelopes. No Gate bootstrap.
    import current_work_continuation as c
    # Real retained raw operations are not silently dropped from source scope.
    current_index_ref = {"path":str(c.SLICE_EVIDENCE_ROOT / "mcp-world-time-operation-index-through-1193-001.json").replace(chr(92), "/"),
                         "sha256":"ef9cf5d807a8fd56847729db926b1721121c62a61494698b9174506d8a315dfa"}
    current_index = json.loads(c.external_evidence(current_index_ref))
    s.verify_current_metadata(current_index, 441, 1193, c.external_evidence)
    special = [r for r in current_index["records"] if s.is_reviewed_profile_operation(r)]
    scenes = {"res://scenes/main.tscn", "res://scenes/bench/V076KernelWorldTimeBench.tscn"}
    outcomes = {}
    for row in special:
        request = s.provenance.strict_json(c.external_evidence(row["request"]))
        response = s.provenance.strict_json(c.external_evidence(row["response"]))
        outcomes[row["id"]] = s.classify_profile_operation(row,request,response,scenes)
    check("actual_complete_special_operation_classification", len(outcomes) == len(special) and len(special) > 100)
    check("actual_four_failures_retained_not_promoted", {r["id"] for r in special if r["is_error"]} == {470,814,859,862}
          and all(outcomes[i].startswith("REJECTED_") for i in (470,814,859,862)))
    check("actual_tools_list_not_tools_call", outcomes[961] == "TOOL_CATALOG_OBSERVED")
    def shape_case(oid, mutate, token, label):
        original = next(r for r in special if r["id"] == oid)
        row = copy.deepcopy(original)
        request = s.provenance.strict_json(c.external_evidence(row["request"]))
        response = s.provenance.strict_json(c.external_evidence(row["response"]))
        mutate(row,request,response)
        # Raw packet mutation must be reflected in the raw reference identity.
        row["request"]["sha256"] = s.provenance.sha(s.provenance.canonical(request))
        row["response"]["sha256"] = s.provenance.sha(s.provenance.canonical(response))
        reject("operation_"+label,lambda:s.classify_profile_operation(row,request,response,scenes),token)
    shape_case(855,lambda r,q,p:r.__setitem__("transport_http_observed",500),"TRANSPORT","http_failure")
    shape_case(855,lambda r,q,p:r.__setitem__("method","tools/list"),"METHOD_CONFLICT","method_conflict")
    shape_case(855,lambda r,q,p:r.__setitem__("is_error",True),"ERROR_CONFLICT","error_flag_conflict")
    shape_case(855,lambda r,q,p:p.__setitem__("id",999),"ENVELOPE","response_id")
    shape_case(855,lambda r,q,p:p["result"].__setitem__("structuredContent",{}),"TEXT_RESULT_CONFLICT","text_structured_conflict")
    shape_case(855,lambda r,q,p:p["result"]["content"][0].__setitem__("text","other"),"PLAY_STOP_TEXT","false_play_text")
    shape_case(961,lambda r,q,p:r.__setitem__("tool","execute_code"),"CATALOG","catalog_cannot_authorize_execute")
    shape_case(961,lambda r,q,p:q.__setitem__("params",{"cursor":"unknown"}),"CATALOG","catalog_params")
    shape_case(961,lambda r,q,p:p["result"]["tools"].append(p["result"]["tools"][0]),"CATALOG","catalog_duplicate")
    for oid in (470,814,859,862):
        shape_case(oid,lambda r,q,p:q["params"]["arguments"].__setitem__("unreviewed",True),"UNREVIEWED_FAILURE","frozen_failure_changed_"+str(oid))
    input_id = next(i for i in outcomes if outcomes[i] == "RUNTIME_SINGLE_POINTER_INPUT_SENT")
    def bridge_change(row,request,response):
        data=response["result"]["structuredContent"]
        data["response"]["id"]="send_input_wrong"
        response["result"]["content"]=[{"type":"text","text":json.dumps(data)}]
    shape_case(input_id,bridge_change,"BRIDGE_CONFLICT","bridge_inner_id_conflict")
    capture_id = next(i for i in outcomes if outcomes[i] == "RUNTIME_IMAGE_WRITTEN_USERDATA")
    shape_case(capture_id,lambda r,q,p:q["params"]["arguments"].__setitem__("save_path","res://new_asset.png"),"CAPTURE_SCOPE","capture_cannot_write_project")
    shape_case(input_id,lambda r,q,p:q["params"]["arguments"].__setitem__("events",[{},{}]),"INPUT_SCOPE","mixed_inputs_not_single_pointer")
    # Tightened structured operation arguments and result parity.
    log_id = next(i for i in outcomes if outcomes[i] == "GET_CONSOLE_LOGS_OBSERVED")
    scene_id = next(i for i in outcomes if outcomes[i] == "GET_SCENE_TREE_OBSERVED")
    query_id = next(i for i in outcomes if outcomes[i] == "RUNTIME_NODE_QUERIED_GETTERS_AND_BRIDGE_IO")
    shape_case(log_id,lambda r,q,p:q["params"]["arguments"].__setitem__("max_lines",True),"LOG_ARGUMENTS","boolean_log_limit")
    shape_case(scene_id,lambda r,q,p:q["params"]["arguments"].__setitem__("max_depth",-1),"SCENE_ARGUMENTS","negative_scene_depth")
    shape_case(query_id,lambda r,q,p:q["params"]["arguments"].__setitem__("timeout_msec",True),"TIMEOUT","boolean_timeout")
    def change_structured(response, change):
        data=response["result"]["structuredContent"]
        change(data)
        response["result"]["content"]=[{"type":"text","text":json.dumps(data)}]
    shape_case(capture_id,lambda r,q,p:change_structured(p,lambda d:(d["result"].pop("size",None),d["response"]["result"].pop("size",None))),"CAPTURE_SIZE","capture_size_missing")
    shape_case(input_id,lambda r,q,p:change_structured(p,lambda d:(d["result"]["results"][0].__setitem__("button_index",True),d["response"]["result"]["results"][0].__setitem__("button_index",True))),"INPUT_RESULT","boolean_button_result")
    # Isolated fixture review references cannot authorize the real workspace.
    fixture_packets=fixtures()
    fixture_packets.append({"id":10,"tool":"play_main_scene","method":"tools/call","is_error":False,"transport_http_observed":200,
        "request":{"jsonrpc":"2.0","id":10,"method":"tools/call","params":{"name":"play_main_scene","arguments":{}}},
        "response":{"jsonrpc":"2.0","id":10,"result":{"isError":False,"content":[{"type":"text","text":"Started the main scene."}]}}})
    idx,raw_reader=packed(fixture_packets)
    fixtures_store={}
    def keep(name,payload):
        raw=s.provenance.canonical(payload);fixtures_store[name]=raw
        return {"path":name,"sha256":s.provenance.sha(raw)}
    def fixture_reader(ref):
        if ref["path"] in fixtures_store:
            raw=fixtures_store[ref["path"]]
            if s.provenance.sha(raw)!=ref["sha256"]:raise ValueError("FIXTURE_REFERENCE_DRIFT")
            return raw
        return raw_reader(ref)
    index_ref=keep("fixture-index",idx)
    bindings={"index":index_ref,"first_id":2,"last_id":10,"project_root":root.resolve().as_posix(),"project_identity":s.PROJECT_IDENTITY}
    profile={**bindings,"historical_full_code_mcp_status":"FAIL_UNPROVEN","required_gate_complete":False,"human_green":False,"production_green":False,
        "bound_sources":{path:s.provenance.sha((root/path).read_bytes()) for path in s.OP_SOURCE_PATHS},
        "entry_scenes":sorted(scenes),"runtime_evidence":[keep("fixture-runtime",{"fixture_only":True})],
        "entries":[{"id":10,"request":idx["records"][-1]["request"],"response":idx["records"][-1]["response"],"outcome":"RUNTIME_STARTED"}]}
    def check_profile(changed, review_change=None):
        pref=keep("fixture-profile",changed)
        review={**bindings,"profile":copy.deepcopy(pref),"bound_sources":changed["bound_sources"],"entry_scenes":changed["entry_scenes"],"runtime_evidence":changed["runtime_evidence"],
            "historical_full_code_mcp_status":"FAIL_UNPROVEN","required_gate_complete":False,"human_green":False,"production_green":False,
            "status":"PASS_SCOPED_OPERATION_CLASSIFICATION","reviewer":"/root/governance_history_audit","findings_checked":["ISOLATED_FIXTURE_ONLY"],"unresolved_blockers":[]}
        if review_change:review_change(review)
        doc={**bindings,"operation_profile":pref,"operation_review":keep("fixture-review",review)}
        validator=s.reviewed_operation_validator(root,doc,idx,fixture_reader,True)
        return s.verify_indexed_source_chains(root,specs,idx,2,10,fixture_reader,operation_validator=validator)
    check("profile_exact_fixture_chain",len(check_profile(profile)["sources"])==2)
    for label,modify,token in (
        ("omitted_operation",lambda p:p["entries"].clear(),"EXACT_COVERAGE"),
        ("duplicate_operation",lambda p:p["entries"].append(p["entries"][0]),"ENTRY_SCHEMA"),
        ("out_of_interval_operation",lambda p:p["entries"][0].__setitem__("id",11),"EXACT_COVERAGE"),
        ("source_write_exemption",lambda p:p["entries"].append(dict(p["entries"][0],id=4)),"EXACT_COVERAGE"),
        ("wrong_outcome",lambda p:p["entries"][0].__setitem__("outcome","PASS"),"OUTCOME"),
        ("raw_reference_conflict",lambda p:p["entries"][0]["response"].__setitem__("sha256","0"*64),"ENTRY_BINDING"),
        ("service_source_stale",lambda p:p["bound_sources"].__setitem__("addons/funplay_mcp/core/funplay_core_tools.gd","0"*64),"SOURCE_DRIFT"),
        ("historical_promotion",lambda p:p.__setitem__("historical_full_code_mcp_status","PASS"),"FALSE_GREEN"),
    ):
        changed=copy.deepcopy(profile);modify(changed)
        reject("profile_"+label,lambda:check_profile(changed),token)
    reject("profile_review_mismatch",lambda:check_profile(profile,lambda r:r["profile"].__setitem__("sha256","0"*64)),"INDEPENDENT_REVIEW")
    reject("profile_review_blocker",lambda:check_profile(profile,lambda r:r.__setitem__("unresolved_blockers",["not reviewed"])),"INDEPENDENT_REVIEW")
    reject("profile_missing_validator_no_bypass",lambda:s.verify_indexed_source_chains(root,specs,idx,2,10,fixture_reader),"STRUCTURED_RESULT_MISSING")

    # Exact retained EDITOR observation; no engine execution or runtime FPS verdict.
    perf_refs = {
        "request": {"path":str(c.SLICE_EVIDENCE_ROOT / "2669-tools-call.request.json").replace(chr(92), "/"),
            "sha256":"c239df40c7642ae9d095f1bdfd1b65de64bbf15a6ce462d159a60dea88461e0a"},
        "response": {"path":str(c.SLICE_EVIDENCE_ROOT / "2669-tools-call.response.json").replace(chr(92), "/"),
            "sha256":"0a8db2fa2d9b2f2cc7231d8329378a34aa2e957df802c95485816bbc6e0fea24"},
        "metadata": {"path":str(c.SLICE_EVIDENCE_ROOT / "2669-tools-call.metadata.json").replace(chr(92), "/"),
            "sha256":"c16dd1c02340690929284a83b397898b49990f0c9361b9cc0d5143882b78582e"},
    }
    perf_request = s.provenance.strict_json(c.external_evidence(perf_refs["request"]))
    perf_response = s.provenance.strict_json(c.external_evidence(perf_refs["response"]))
    perf_row = {"id":2669, "method":"tools/call", "tool":"get_performance_snapshot",
        "transport_http_observed":200, "is_error":False, **perf_refs}
    s.verify_current_metadata({"records":[perf_row]}, 2669, 2669, c.external_evidence)
    check("performance_actual_three_raw_refs_and_transport", True)
    check("performance_actual_editor_only_outcome",
        s.classify_profile_operation(perf_row, perf_request, perf_response,
            {"res://scenes/main.tscn"}) == "EDITOR_PERFORMANCE_SNAPSHOT_OBSERVED")
    def performance_case(label, mutate, token, permitted=None):
        row, request, response = copy.deepcopy((perf_row, perf_request, perf_response))
        mutate(row, request, response)
        row["request"]["sha256"] = s.provenance.sha(s.provenance.canonical(request))
        row["response"]["sha256"] = s.provenance.sha(s.provenance.canonical(response))
        reject("performance_" + label,
            lambda:s.classify_profile_operation(row, request, response,
                {"res://scenes/main.tscn"} if permitted is None else permitted), token)
    performance_case("failed_tool", lambda r,q,p:(r.__setitem__("is_error",True),
        p["result"].__setitem__("isError",True)), "UNREVIEWED_FAILURE")
    performance_case("http_failure", lambda r,q,p:r.__setitem__("transport_http_observed",500), "TRANSPORT")
    performance_case("http_unknown", lambda r,q,p:r.__setitem__("transport_http_observed",None), "TRANSPORT")
    performance_case("response_id", lambda r,q,p:p.__setitem__("id",2670), "ENVELOPE")
    performance_case("structured_text_conflict",
        lambda r,q,p:p["result"]["content"][0].__setitem__("text","{}"), "TEXT_STRUCTURED_CONFLICT")
    performance_case("structured_missing",
        lambda r,q,p:p["result"].pop("structuredContent"), "PERFORMANCE_RESULT")
    performance_case("extra_content_block",
        lambda r,q,p:p["result"]["content"].append({"type":"image","data":"not-evidence"}), "PERFORMANCE_RESULT")
    performance_case("non_mapping_content",
        lambda r,q,p:p["result"].__setitem__("content",["bad"]), "PERFORMANCE_RESULT")
    performance_case("extra_result_field",
        lambda r,q,p:p["result"].__setitem__("unreviewed",True), "PERFORMANCE_RESULT")
    for key, value in (("path","res://scripts/main.gd"), ("content","write"),
                       ("code","save()"), ("run_build",True), ("save_path","user://out.json")):
        performance_case("write_looking_argument_" + key,
            lambda r,q,p,key=key,value=value:q["params"]["arguments"].__setitem__(key,value),
            "PERFORMANCE_ARGUMENTS")
    performance_case("unknown_command", lambda r,q,p:(r.__setitem__("tool","get_unreviewed"),
        q["params"].__setitem__("name","get_unreviewed")), "TOOL")
    performance_case("field_missing",
        lambda r,q,p:change_structured(p,lambda d:d.pop("viewport_2d_size")), "PERFORMANCE_RESULT")
    performance_case("field_extra",
        lambda r,q,p:change_structured(p,lambda d:d.__setitem__("runtime_fps",60)), "PERFORMANCE_RESULT")
    performance_case("edited_scene_missing",
        lambda r,q,p:change_structured(p,lambda d:d.__setitem__("edited_scene",None)), "PERFORMANCE_SCENE")
    performance_case("edited_scene_other",
        lambda r,q,p:change_structured(p,lambda d:d["edited_scene"].__setitem__("scene_file_path","res://other.tscn")),
        "PERFORMANCE_SCENE")
    performance_case("edited_scene_unapproved", lambda r,q,p:None, "PERFORMANCE_SCENE",
        {"res://scenes/bench/V076KernelWorldTimeBench.tscn"})
    performance_case("edited_id_mismatch",
        lambda r,q,p:change_structured(p,lambda d:d["edited_scene"].__setitem__("id","1")), "PERFORMANCE_SCENE")
    performance_case("edited_runtime_path",
        lambda r,q,p:change_structured(p,lambda d:d["edited_scene"].__setitem__("path","/root/Main")), "PERFORMANCE_SCENE")
    performance_case("edited_traversal_path",
        lambda r,q,p:change_structured(p,lambda d:d["edited_scene"].__setitem__("path","/root/@EditorNode@1/../Main")),
        "PERFORMANCE_SCENE")
    for key,value in (("frames_per_second",True),("frames_per_second",-1),
                      ("frames_per_second",0.5),("open_scene_count",0),
                      ("scene_node_count",False),("is_playing_scene",1)):
        performance_case("counter_" + key + "_" + str(value),
            lambda r,q,p,key=key,value=value:change_structured(p,lambda d:d.__setitem__(key,value)),
            "PERFORMANCE_COUNTERS")
    for value in (True,-1):
        performance_case("time_scale_" + str(value),
            lambda r,q,p,value=value:change_structured(p,lambda d:d.__setitem__("time_scale",value)),
            "PERFORMANCE_METRICS")
    for value,label in ((float("nan"),"nan"),(float("inf"),"infinity")):
        performance_case("nonfinite_" + label,
            lambda r,q,p,value=value:change_structured(p,lambda d:d.__setitem__("time_scale",value)),
            "NONFINITE_JSON")
    for value,label in ((None,"null"),({"x":2},"missing"),
                        ({"x":True,"y":2},"boolean"),({"x":-1,"y":2},"negative")):
        performance_case("viewport_" + label,
            lambda r,q,p,value=value:change_structured(p,lambda d:d.__setitem__("viewport_2d_size",value)),
            "PERFORMANCE_VIEWPORT")
    zero_response = copy.deepcopy(perf_response)
    change_structured(zero_response,lambda d:(d.__setitem__("frames_per_second",0),
        d.__setitem__("time_scale",0),d.__setitem__("is_playing_scene",False)))
    check("performance_zero_paused_is_observation_not_failure",
        s.classify_profile_operation(perf_row,perf_request,zero_response,
            {"res://scenes/main.tscn"}) == "EDITOR_PERFORMANCE_SNAPSHOT_OBSERVED")

    # Isolated contract fixture only: copied packet identities are re-numbered,
    # not claimed as real RPC2669 or as an independent review of project work.
    perf_packets = fixtures()
    fixture_perf = copy.deepcopy(perf_row)
    fixture_perf.pop("metadata")
    fixture_perf["id"] = 10
    fixture_perf["request"] = copy.deepcopy(perf_request)
    fixture_perf["response"] = copy.deepcopy(perf_response)
    fixture_perf["request"]["id"] = fixture_perf["response"]["id"] = 10
    perf_packets.append(fixture_perf)
    perf_idx, perf_raw_reader = packed(perf_packets)
    perf_files = {}
    def perf_keep(name,payload):
        raw=s.provenance.canonical(payload);perf_files[name]=raw
        return {"path":name,"sha256":s.provenance.sha(raw)}
    def perf_reader(ref):
        if ref["path"] in perf_files:
            raw=perf_files[ref["path"]]
            if s.provenance.sha(raw)!=ref["sha256"]:raise ValueError("FIXTURE_REFERENCE_DRIFT")
            return raw
        return perf_raw_reader(ref)
    perf_bindings={"index":perf_keep("performance-fixture-index",perf_idx),
        "first_id":2,"last_id":10,"project_root":root.resolve().as_posix(),"project_identity":s.PROJECT_IDENTITY}
    perf_profile={**perf_bindings,"historical_full_code_mcp_status":"FAIL_UNPROVEN",
        "required_gate_complete":False,"human_green":False,"production_green":False,
        "bound_sources":{path:s.provenance.sha((root/path).read_bytes()) for path in s.OP_SOURCE_PATHS},
        "entry_scenes":["res://scenes/main.tscn"],
        "runtime_evidence":[perf_keep("performance-fixture-evidence",{"fixture_only":True})],
        "entries":[{"id":10,"request":perf_idx["records"][-1]["request"],
            "response":perf_idx["records"][-1]["response"],"outcome":"EDITOR_PERFORMANCE_SNAPSHOT_OBSERVED"}]}
    def performance_profile_case(profile_change=None,review_change=None,omit_review=False):
        payload=copy.deepcopy(perf_profile)
        if profile_change:profile_change(payload)
        pref=perf_keep("performance-fixture-profile",payload)
        review={**perf_bindings,"profile":pref,"bound_sources":payload["bound_sources"],
            "entry_scenes":payload["entry_scenes"],"runtime_evidence":payload["runtime_evidence"],
            "historical_full_code_mcp_status":"FAIL_UNPROVEN","required_gate_complete":False,
            "human_green":False,"production_green":False,"status":"PASS_SCOPED_OPERATION_CLASSIFICATION",
            "reviewer":"/root/governance_history_audit","findings_checked":["ISOLATED_FIXTURE_ONLY"],
            "unresolved_blockers":[]}
        if review_change:review_change(review)
        document={**perf_bindings,"operation_profile":pref}
        if not omit_review:document["operation_review"]=perf_keep("performance-fixture-review",review)
        validator=s.reviewed_operation_validator(root,document,perf_idx,perf_reader,True)
        return s.verify_indexed_source_chains(root,specs,perf_idx,2,10,perf_reader,operation_validator=validator)
    check("performance_profile_complete_fixture_chain",len(performance_profile_case()["sources"])==2)
    reject("performance_profile_omitted_operation",
        lambda:performance_profile_case(lambda d:d["entries"].clear()),"EXACT_COVERAGE")
    reject("performance_profile_missing_independent_review",
        lambda:performance_profile_case(omit_review=True),"operation_review")
    reject("performance_profile_wrong_reviewer",
        lambda:performance_profile_case(review_change=lambda d:d.__setitem__("reviewer","/root/not_the_reviewer")),
        "INDEPENDENT_REVIEW")
    reject("performance_profile_write_exemption",
        lambda:performance_profile_case(lambda d:d["entries"].append(dict(d["entries"][0],id=4))),
        "EXACT_COVERAGE")
    reject("performance_profile_runtime_fps_claim",
        lambda:performance_profile_case(lambda d:d["entries"][0].__setitem__("outcome","RUNTIME_FPS_PASS")),
        "OUTCOME")
    reject("performance_profile_no_validator_still_rejected",
        lambda:s.verify_indexed_source_chains(root,specs,perf_idx,2,10,perf_reader),"UNREVIEWED_EXECUTION")

    # Retained2735 is a failed pre-open observation, never a content read or write.
    failed_read_refs = {
        "request":{"path":str(c.SLICE_EVIDENCE_ROOT / "2735-tools-call.request.json").replace(chr(92), "/"),
            "sha256":"2e79e536534d5b678f5a625649230a028fad0a7522564b84a2097c7d04605f01"},
        "response":{"path":str(c.SLICE_EVIDENCE_ROOT / "2735-tools-call.response.json").replace(chr(92), "/"),
            "sha256":"b46feefd1cabf840cf325d1d7113362c97039b69c525e599ff865046d946a3ab"},
        "metadata":{"path":str(c.SLICE_EVIDENCE_ROOT / "2735-tools-call.metadata.json").replace(chr(92), "/"),
            "sha256":"51a5b9eba3eed14d1e4ca8653c7a31cb05202e187b1e072b0e74c205bd44b943"},
    }
    failed_read_request=s.provenance.strict_json(c.external_evidence(failed_read_refs["request"]))
    failed_read_response=s.provenance.strict_json(c.external_evidence(failed_read_refs["response"]))
    failed_read_row={"id":2735,"method":"tools/call","tool":"read_file",
        "transport_http_observed":200,"is_error":True,**failed_read_refs}
    s.verify_current_metadata({"records":[failed_read_row]},2735,2735,c.external_evidence)
    check("failed_read_exact_three_raw_refs_and_transport",True)
    check("failed_read_exact_pair_is_profiled",s.is_reviewed_profile_operation(failed_read_row))
    check("ordinary_read_is_not_profile_exempt",not s.is_reviewed_profile_operation(index["records"][1]))
    check("failed_read_not_source_success",
        s.classify_profile_operation(failed_read_row,failed_read_request,failed_read_response,
            {"res://scenes/main.tscn"})=="REJECTED_READ_NOT_FOUND_BEFORE_OPEN")
    def failed_read_case(label,mutate,token,rehash=True):
        row,request,response=copy.deepcopy((failed_read_row,failed_read_request,failed_read_response))
        mutate(row,request,response)
        if rehash:
            row["request"]["sha256"]=s.provenance.sha(s.provenance.canonical(request))
            row["response"]["sha256"]=s.provenance.sha(s.provenance.canonical(response))
        reject("failed_read_"+label,
            lambda:s.classify_profile_operation(row,request,response,{"res://scenes/main.tscn"}),token)
    failed_read_case("other_path",lambda r,q,p:q["params"]["arguments"].__setitem__("path","res://other.json"),"TOOL")
    failed_read_case("other_limit",lambda r,q,p:q["params"]["arguments"].__setitem__("max_chars",500000),"TOOL")
    failed_read_case("write_looking_args",lambda r,q,p:q["params"]["arguments"].__setitem__("content","write"),"TOOL")
    failed_read_case("other_error",lambda r,q,p:p["result"]["structuredContent"].__setitem__("error","permission denied"),"TOOL")
    failed_read_case("false_success",lambda r,q,p:(r.__setitem__("is_error",False),p["result"].__setitem__("isError",False)),"TOOL")
    failed_read_case("missing_error_flag",lambda r,q,p:r.pop("is_error"),"TOOL")
    failed_read_case("http_failure",lambda r,q,p:r.__setitem__("transport_http_observed",500),"TRANSPORT",False)
    failed_read_case("unknown_transport",lambda r,q,p:r.__setitem__("transport_http_observed",None),"TRANSPORT",False)
    failed_read_case("stale_hash_cannot_hide_changed_error",
        lambda r,q,p:p["result"]["structuredContent"].__setitem__("success",True),
        "EXACT_READ_FAILURE_RESULT",False)
    failed_read_case("stale_hash_cannot_hide_write_args",
        lambda r,q,p:q["params"]["arguments"].__setitem__("code","save()"),
        "EXACT_READ_FAILURE_RESULT",False)
    # Actual packet refs, isolated in-memory profile/review fixtures only.
    # This verifies classification plumbing, not a real project approval.
    read_fixture_files={}
    def failed_read_keep(name,payload):
        raw=s.provenance.canonical(payload);read_fixture_files[name]=raw
        return {"path":name,"sha256":s.provenance.sha(raw)}
    def failed_read_reader(ref):
        if ref["path"] in read_fixture_files:
            raw=read_fixture_files[ref["path"]]
            if s.provenance.sha(raw)!=ref["sha256"]:raise ValueError("FIXTURE_REFERENCE_DRIFT")
            return raw
        return c.external_evidence(ref)
    failed_idx={"records":[copy.deepcopy(failed_read_row)]}
    read_bindings={"index":failed_read_keep("read-failure-fixture-index",failed_idx),
        "first_id":2735,"last_id":2735,"project_root":root.resolve().as_posix(),"project_identity":s.PROJECT_IDENTITY}
    def failed_read_profile_case(profile_change=None,omit_review=False):
        payload={**read_bindings,"historical_full_code_mcp_status":"FAIL_UNPROVEN",
            "required_gate_complete":False,"human_green":False,"production_green":False,
            "bound_sources":{path:s.provenance.sha((root/path).read_bytes()) for path in s.OP_SOURCE_PATHS},
            "entry_scenes":["res://scenes/main.tscn"],
            "runtime_evidence":[failed_read_keep("read-failure-fixture-evidence",{"fixture_only":True})],
            "entries":[{"id":2735,"request":failed_read_refs["request"],
                "response":failed_read_refs["response"],"outcome":"REJECTED_READ_NOT_FOUND_BEFORE_OPEN"}]}
        if profile_change:profile_change(payload)
        pref=failed_read_keep("read-failure-fixture-profile",payload)
        review={**read_bindings,"profile":pref,"bound_sources":payload["bound_sources"],
            "entry_scenes":payload["entry_scenes"],"runtime_evidence":payload["runtime_evidence"],
            "historical_full_code_mcp_status":"FAIL_UNPROVEN","required_gate_complete":False,
            "human_green":False,"production_green":False,"status":"PASS_SCOPED_OPERATION_CLASSIFICATION",
            "reviewer":"/root/governance_history_audit","findings_checked":["ISOLATED_FIXTURE_ONLY"],
            "unresolved_blockers":[]}
        document={**read_bindings,"operation_profile":pref}
        if not omit_review:document["operation_review"]=failed_read_keep("read-failure-fixture-review",review)
        validator=s.reviewed_operation_validator(root,document,failed_idx,failed_read_reader,True)
        accepted=validator(failed_read_row,failed_read_request,failed_read_response)
        validator.finish()
        return accepted
    check("failed_read_profile_exact_fixture_consumption",failed_read_profile_case() is True)
    reject("failed_read_profile_omission",
        lambda:failed_read_profile_case(lambda d:d["entries"].clear()),"EXACT_COVERAGE")
    reject("failed_read_profile_missing_review",
        lambda:failed_read_profile_case(omit_review=True),"operation_review")
    reject("failed_read_profile_not_success",
        lambda:failed_read_profile_case(lambda d:d["entries"][0].__setitem__("outcome","CURRENT_WRITE_AND_EXACT_READBACK")),
        "OUTCOME")
    reject("failed_read_profile_cannot_exempt_source_write",
        lambda:failed_read_profile_case(lambda d:d["entries"].append(dict(d["entries"][0],id=4))),
        "EXACT_COVERAGE")
    draft_ref={"path":str(c.SLICE_EVIDENCE_ROOT/"preflight003-current-draft-for-direct-validation-001.json").replace(chr(92),"/"),"sha256":"e21f2718f640ea381e61179ab7cfb5dc09ba708d9e489a998883bebf84d26fc4"}
    parent=json.loads(c.read_ref(root,s.DELTA_ANCHOR))
    child=json.loads(c.external_evidence(draft_ref))
    s.verify_preflight_delta(root,parent,child,c.read_ref,c.external_evidence,check_live=False)
    check("actual_complete_product_source_delta",True)
    actual_runs=json.loads(c.external_evidence(child["bound_run_evidence"]))["runs"]
    for run in actual_runs:
        target=run["target_path"]
        if target not in s.AFFECTED_TESTS:continue
        line=c.external_evidence(s.narrow_ref(run["stdout_raw"])).decode().strip().splitlines()[-1]
        check("actual_affected_rows_"+Path(target).stem,s.affected_marker(target,line))
        if "commodity" in target:
            damaged=line.replace('"phase":"loaded"','"phase":"empty"')
        elif "responsive" in target:
            damaged=line.replace('"green":true','"green":false',1)
        else:
            damaged=line.replace('"activated_count":1','"activated_count":0')
        check("actual_affected_bad_rows_"+Path(target).stem,not s.affected_marker(target,damaged))
    # Rehashed historical after-snapshot cannot smuggle an unproved later version.
    altered=copy.deepcopy(child)
    altered["inputs_after"]=parent["inputs_after"]
    reject("historical_after_snapshot_drift",lambda:s.verify_preflight_delta(root,parent,altered,c.read_ref,c.external_evidence,check_live=False),"BEFORE_AFTER_INPUT_DRIFT")
    altered=copy.deepcopy(child);altered["bound_run_evidence"]=parent["bound_run_evidence"]
    reject("historical_run_snapshot_mismatch",lambda:s.verify_preflight_delta(root,parent,altered,c.read_ref,c.external_evidence,check_live=False),"HISTORICAL_RUN_INPUT_CHAIN_CONFLICT")
    for label,modify in (("dependency",lambda a:a["dependencies"].pop()),("unknown_fact",lambda a:a["summary"]["assets_without_complete_exact_registry_facts"].pop())):
        altered=copy.deepcopy(child);asset=json.loads(c.external_evidence(altered["asset_scope"]["review"]));modify(asset)
        raw=s.provenance.canonical(asset);ref={"path":altered["asset_scope"]["review"]["path"],"sha256":s.provenance.sha(raw)};altered["asset_scope"]["review"]=ref
        def reader(reference):
            if reference==ref:return raw
            return c.external_evidence(reference)
        reject("asset_"+label+"_cannot_disappear",lambda:s.verify_preflight_delta(root,parent,altered,c.read_ref,reader,check_live=False),"ASSET_DEPENDENCY_OR_GAP_DROPPED")
    for label,mutate,token in (
        ("omitted_input_delta",lambda p:p["input_delta"].pop(),"EXACT_INPUT_DELTA_REQUIRED"),
        ("missing_chain",lambda p:p.__setitem__("source_chains",[]),"SOURCE_CHAINS_MISSING"),
        ("omitted_code_chain",lambda p:p["source_chains"].pop(0),"COMPLETE_SOURCE_DELTA_MISMATCH"),
        ("omitted_asset_chain",lambda p:p["source_chains"].pop(),"COMPLETE_SOURCE_DELTA_MISMATCH"),
        ("duplicate_chain",lambda p:p["source_chains"].append(p["source_chains"][0]),"PRODUCT_SOURCE_GAP_OR_REORDER"),
        ("new_unproven_source",lambda p:p["source_sha256"].__setitem__("tools/unproven.py","0"*64),"NEW_SOURCE_NOT_INHERITED_OR_PROVEN"),
        ("changed_source_binding",lambda p:p["source_sha256"].__setitem__("scripts/ui/v075/v075_sample_game_screen.gd","0"*64),"CHANGED_SOURCE_BINDING_CONFLICT"),
        ("inherited_source_removed",lambda p:p["source_sha256"].pop("scenes/main.tscn"),"INHERITED_SOURCE_DROPPED"),
        ("new_source_missing",lambda p:p["source_sha256"].pop("tests/v076_commodity_loaded_viewport_test.gd"),"CHANGED_SOURCE_BINDING_CONFLICT"),
        ("scope_auth_mismatch",lambda p:p["authorization"].__setitem__("sha256","0"*64),"SCOPE_AUTHORITY"),
    ):
        changed=copy.deepcopy(child);mutate(changed)
        reject("product_delta_"+label,lambda:s.verify_preflight_delta(root,parent,changed,c.read_ref,c.external_evidence,check_live=False),token)
    import unittest.mock as mock
    child_path="reports/reuse/full_convergence/generation10/commercial_slice_development_preflight_003.json"
    child_bytes=s.provenance.canonical(child);child_ref={"path":child_path,"sha256":s.provenance.sha(child_bytes)}
    lane={"registered_preflights":[s.GRAPH_ROOT,s.DELTA_ANCHOR,child_ref],"preflight":child_ref}
    def child_reader(project,ref):
        if ref==child_ref:return child_bytes
        return c.read_ref(project,ref)
    selected,edges=s.selected_preflight(root,lane,child_reader)
    check("registered_current_child_selected",selected==child and len(edges)==1)
    reject("registered_selected_rollback",lambda:s.selected_preflight(root,{**lane,"preflight":s.DELTA_ANCHOR},child_reader),"SELECTED_NOT_UNIQUE_LEAF")
    # A later child cannot hide a missing prior edge. selected_preflight exposes both.
    bad_child=copy.deepcopy(child);bad_child["source_chains"]=[]
    bad_bytes=s.provenance.canonical(bad_child);bad_ref={"path":child_path,"sha256":s.provenance.sha(bad_bytes)}
    next_child=copy.deepcopy(child);next_child["predecessor"]=bad_ref
    next_bytes=s.provenance.canonical(next_child);next_ref={"path":child_path.replace("003","004"),"sha256":s.provenance.sha(next_bytes)}
    def edges_reader(project,ref):
        if ref==bad_ref:return bad_bytes
        if ref==next_ref:return next_bytes
        return c.read_ref(project,ref)
    selected,edges=s.selected_preflight(root,{"registered_preflights":[s.GRAPH_ROOT,s.DELTA_ANCHOR,bad_ref,next_ref],"preflight":next_ref},edges_reader)
    check("all_post_anchor_edges_exposed",len(edges)==2 and edges[0][1]["source_chains"]==[])
    def all_edges():
        for before_edge,after_edge in edges:s.verify_preflight_delta(root,before_edge,after_edge,c.read_ref,c.external_evidence,check_live=False)
    reject("bad_intermediate_cannot_be_inherited",all_edges,"SOURCE_CHAINS_MISSING")
    # Real historical root proof is reverified without substituting live bytes.
    import unittest.mock as mock
    task={"task_id":"V076_CURRENT_NEXT_CONTINUATION_VALIDATION_REPAIR","completion":s.COMPLETION_ANCHOR}
    anchor=json.loads(c.read_ref(root,s.COMPLETION_ANCHOR))["source_sha256"]
    historical=json.loads(c.read_ref(root,s.COMPLETION_SOURCE_ROOT))
    root_sources=historical["current_sources"]
    old_drift={p:h for p,h in anchor.items() if p in root_sources and root_sources[p]!=h}
    s._verify_completion_proof(root,task,old_drift,s.COMPLETION_SOURCE_ROOT,c.read_ref,c.external_evidence,check_live=False)
    check("completion_actual_frozen_six_source_root_verified",True)
    wrong_drift={p:"0"*64 for p in old_drift}
    reject("completion_root_original_preimage_required",lambda:s._verify_completion_proof(root,task,wrong_drift,s.COMPLETION_SOURCE_ROOT,c.read_ref,c.external_evidence,check_live=False),"EXACT_DRIFT_REQUIRED")
    # Graph-only fixtures: source verifier arguments are captured, not accepted as evidence.
    hop_sources=dict(root_sources)
    changed_path="tools/product_continuity/current_work_continuation.py"
    hop_sources[changed_path]="1"*64
    fixture_hop={**historical,"predecessor":s.COMPLETION_SOURCE_ROOT,"current_sources":hop_sources}
    def walk_fixture(payload, extra_drift=None):
        raw=s.provenance.canonical(payload)
        href={"path":"fixture-hop.json","sha256":s.provenance.sha(raw)}
        def rr(project,ref):
            if ref==href:return raw
            return c.read_ref(project,ref)
        with mock.patch.object(s,"_verify_completion_proof") as verify:
            s.verify_completion_successor(root,task,old_drift if extra_drift is None else extra_drift,href,rr,c.external_evidence)
            return verify.call_args_list
    calls=walk_fixture(fixture_hop)
    check("completion_hop_historical_then_live_modes",len(calls)==2 and calls[0].kwargs=={"check_live":False}
        and calls[1].kwargs=={"check_live":True,"inherited_sources":root_sources}
        and calls[1].args[2]=={changed_path:root_sources[changed_path]})
    for label,modify,token in (
        ("empty",lambda p:p.__setitem__("current_sources",dict(root_sources)),"EMPTY_HOP"),
        ("lost_inherited",lambda p:p["current_sources"].pop("tools/v076/v076_full_code_mcp_provenance.py"),"HOP_SOURCE_COVERAGE"),
        ("rollback",lambda p:p["current_sources"].__setitem__(changed_path,anchor[changed_path]),"SOURCE_ROLLBACK"),
        ("unknown_parent",lambda p:p.__setitem__("predecessor",s.COMPLETION_ANCHOR),"FIXED_SOURCE_ROOT_REQUIRED"),
    ):
        value=copy.deepcopy(fixture_hop);modify(value)
        reject("completion_hop_"+label,lambda:walk_fixture(value),token)
    reject("completion_hop_foreign_anchor_drift",lambda:walk_fixture(fixture_hop,{**old_drift,"tools/foreign.py":"0"*64}),"ANCHOR_DRIFT_OUTSIDE_CLOSURE")
    # Real root remains pinned, including its original review and direct checks.
    for label,modify,token in (
        ("review_missing",lambda p:p.pop("independent_direct_review"),"independent_direct_review"),
        ("check_omitted",lambda p:p["direct_checks"].pop(),"INDEPENDENT_REVIEW_REQUIRED"),
        ("source_omitted",lambda p:p["current_sources"].pop("tools/v076/v076_full_code_mcp_provenance.py"),"UNREVIEWED_INTERLEAVED_SOURCE"),
        ("history_green",lambda p:p.__setitem__("historical_full_code_mcp_status","PASS"),"IDENTITY"),
    ):
        value=copy.deepcopy(historical);modify(value);raw=s.provenance.canonical(value)
        altered_ref={"path":"isolated-root-mutant.json","sha256":s.provenance.sha(raw)}
        def mr(project,ref):
            if ref==altered_ref:return raw
            return c.read_ref(project,ref)
        reject("completion_historical_"+label,lambda:s._verify_completion_proof(root,task,old_drift,altered_ref,mr,c.external_evidence,check_live=False),token)
    # A shared source document cannot hide another source's wrong parent bytes.
    inter_sources=dict(root_sources)
    inter_sources[changed_path]="1"*64
    other_path="tools/product_continuity/current_work_baseline_successor.py"
    inter_sources[other_path]="2"*64
    inter_drift={p:root_sources[p] for p in (changed_path,other_path)}
    def interleaved_mutant(mutate):
        specs=[{"path":p,"before_sha256":h,"sha256":inter_sources[p]} for p,h in inter_drift.items()]
        mutate(specs)
        doc={"sources":specs}
        raw_doc=s.provenance.canonical(doc);doc_ref={"path":"fixture-hop-chain","sha256":s.provenance.sha(raw_doc)}
        payload={**historical,"current_sources":inter_sources,
            "source_transitions":[{"path":p,"chain":doc_ref} for p in inter_drift]}
        raw=s.provenance.canonical(payload);pref={"path":"fixture-interleaved-hop","sha256":s.provenance.sha(raw)}
        def rr(project,ref):
            if ref==pref:return raw
            return c.read_ref(project,ref)
        def er(ref):
            if ref==doc_ref:return raw_doc
            return c.external_evidence(ref)
        with mock.patch.object(s,"verify_source_document",return_value={}):
            s._verify_completion_proof(root,task,inter_drift,pref,rr,er,check_live=False,inherited_sources=root_sources)
    reject("completion_interleaved_wrong_parent_rejected",lambda:interleaved_mutant(lambda rows:rows[1].__setitem__("before_sha256","0"*64)),"INTERLEAVED_PREIMAGE_CONFLICT")
    reject("completion_interleaved_unmodified_source_rejected",lambda:interleaved_mutant(lambda rows:rows.append({"path":"tools/v076/v076_full_code_mcp_provenance.py","before_sha256":"0"*64,"sha256":root_sources["tools/v076/v076_full_code_mcp_provenance.py"]})),"INTERLEAVED_PREIMAGE_CONFLICT")
    reject("completion_interleaved_wrong_child_rejected",lambda:interleaved_mutant(lambda rows:rows[1].__setitem__("sha256","0"*64)),"INTERLEAVED_PREIMAGE_CONFLICT")
    real_nodes=[]
    for ref in (s.GRAPH_ROOT,s.DELTA_ANCHOR):
        raw=(root/ref["path"]).read_bytes()
        check("actual_frozen_hash_"+Path(ref["path"]).stem,s.provenance.sha(raw)==ref["sha256"])
        real_nodes.append((ref,s.provenance.strict_json(raw)))
    check("actual_frozen_001_002_chain",s.validate_linear_preflight_chain(real_nodes,s.DELTA_ANCHOR,s.GRAPH_ROOT)==(s.GRAPH_ROOT,s.DELTA_ANCHOR))
    # Synthetic drag packets test contracts only; never real MCP or project approval.
    drag_outcome = "RUNTIME_SINGLE_POINTER_DRAG_INPUT_SENT"
    def drag_packet():
        args = {"type":"mouse_drag", "from_position":{"x":100,"y":200},
            "to_position":{"x":300,"y":400}, "button":"left", "steps":8}
        sent = {"success":True, "type":"mouse_drag", "button_index":1,
            "from_position":copy.deepcopy(args["from_position"]),
            "to_position":copy.deepcopy(args["to_position"]), "steps":8}
        payload = {"event_count":1, "results":[sent]}
        data = {"command":"send_input", "command_id":"send_input_123", "elapsed_msec":1,
            "error":"", "result":payload, "success":True,
            "response":{"command":"send_input", "id":"send_input_123", "elapsed_msec":0,
                "result":payload, "success":True, "timestamp":"FIXTURE_ONLY"}}
        return {"id":10, "method":"tools/call", "tool":"send_runtime_input",
            "is_error":False, "transport_http_observed":200,
            "request":{"jsonrpc":"2.0", "id":10, "method":"tools/call",
                "params":{"name":"send_runtime_input", "arguments":args}},
            "response":{"jsonrpc":"2.0", "id":10, "result":{"isError":False,
                "structuredContent":data, "content":[{"type":"text", "text":json.dumps(data)}]}}}
    def drag_case(label, mutate=lambda r,q,p:None, token=None, sync=True):
        record = drag_packet()
        request, response = record["request"], record["response"]
        mutate(record, request, response)
        if sync and isinstance(response.get("result"), dict) and "structuredContent" in response["result"]:
            response["result"]["content"] = [{"type":"text", "text":json.dumps(response["result"]["structuredContent"])}]
        row = {k:v for k,v in record.items() if k not in {"request","response"}}
        for kind in ("request","response"):
            row[kind] = {"path":"drag-fixture-only."+kind+".json",
                "sha256":s.provenance.sha(s.provenance.canonical(record[kind]))}
        call = lambda:s.classify_profile_operation(row, request, response, {"res://scenes/main.tscn"})
        if token is None:
            check("drag_"+label, call() == drag_outcome)
        else:
            reject("drag_"+label, call, token)
    def drag_result(response):
        return response["result"]["structuredContent"]["result"]
    def drag_step(record, request, response, value):
        request["params"]["arguments"]["steps"] = value
        drag_result(response)["results"][0]["steps"] = value
    drag_case("exact_fixture_submission_only")
    for value in (1, 240):
        drag_case("step_boundary_"+str(value), lambda r,q,p,v=value:drag_step(r,q,p,v))
    def drag_fractional(record, request, response):
        for key,position in (("from_position",{"x":0.25,"y":1.5}), ("to_position",{"x":10.75,"y":2.25})):
            request["params"]["arguments"][key] = position
            drag_result(response)["results"][0][key] = copy.deepcopy(position)
    drag_case("finite_fractional_exact_echo", drag_fractional)
    def drag_wire_float(record, request, response):
        payload = drag_result(response); payload["event_count"] = 1.0
        payload["results"][0].update(button_index=1.0, steps=8.0,
            from_position={"x":100.0,"y":200.0}, to_position={"x":300.0,"y":400.0})
    drag_case("wire_integer_and_numeric_echo", drag_wire_float)
    for key in ("type", "from_position", "to_position", "button", "steps"):
        drag_case("missing_request_"+key, lambda r,q,p,k=key:q["params"]["arguments"].pop(k), "INPUT_SCOPE")
    for key,value in (("events",[]), ("events",[{}]), ("events",[{"type":"mouse_drag"},{"type":"key"}]),
            ("mode","tap"), ("position",{"x":1,"y":2}), ("action","ui_accept"), ("key","A"),
            ("physical_key","A"), ("strength",1), ("timeout_msec",10000), ("duration",1), ("unknown",False)):
        drag_case("extra_request_"+key+"_"+str(value), lambda r,q,p,k=key,v=value:q["params"]["arguments"].__setitem__(k,v), "INPUT_SCOPE")
    for key,values in (("type",("mouse_drag ","MOUSE_DRAG","key",None)),
            ("button",("right",1,True,"unknown",None)),
            ("steps",(0,241,-1,True,False,8.0,8.5,"8",None))):
        for value in values:
            drag_case("invalid_request_"+key+"_"+repr(value), lambda r,q,p,k=key,v=value:q["params"]["arguments"].__setitem__(k,v), "INPUT_SCOPE")
    for endpoint in ("from_position", "to_position"):
        for label,value in (("array",[100,200]), ("string","100,200"), ("null",None),
                ("missing_x",{"y":200}), ("missing_y",{"x":100}), ("extra",{"x":100,"y":200,"z":0})):
            drag_case("request_"+endpoint+"_"+label, lambda r,q,p,k=endpoint,v=value:q["params"]["arguments"].__setitem__(k,v), "INPUT_SCOPE")
        for axis in ("x", "y"):
            for label,value in (("bool",True), ("string","100"), ("null",None), ("nan",float("nan")),
                    ("inf",float("inf")), ("negative",-0.1), ("overflow",10**400)):
                drag_case("request_"+endpoint+"_"+axis+"_"+label,
                    lambda r,q,p,k=endpoint,a=axis,v=value:q["params"]["arguments"][k].__setitem__(a,v), "INPUT_SCOPE")
    drag_case("stationary_drag_rejected", lambda r,q,p:q["params"]["arguments"].__setitem__("to_position",
        copy.deepcopy(q["params"]["arguments"]["from_position"])), "INPUT_SCOPE")
    for label,mutate,token in (
        ("http_failed", lambda r,q,p:r.__setitem__("transport_http_observed",500), "TRANSPORT"),
        ("http_unknown", lambda r,q,p:r.__setitem__("transport_http_observed",None), "TRANSPORT"),
        ("http_boolean", lambda r,q,p:r.__setitem__("transport_http_observed",True), "TRANSPORT"),
        ("failed_tool_not_exempt", lambda r,q,p:(r.__setitem__("is_error",True),p["result"].__setitem__("isError",True)), "UNREVIEWED_FAILURE"),
        ("rpc_error", lambda r,q,p:p.__setitem__("error",{"message":"timeout; effects unknown"}), "ENVELOPE"),
        ("wrong_rpc_id", lambda r,q,p:p.__setitem__("id",11), "ENVELOPE"),
        ("boolean_rpc_id", lambda r,q,p:p.__setitem__("id",True), "ENVELOPE"),
        ("row_error_conflict", lambda r,q,p:r.__setitem__("is_error",True), "ERROR_CONFLICT"),
    ):
        drag_case(label, mutate, token)
    for key in ("content", "isError", "structuredContent"):
        drag_case("missing_mcp_"+key, lambda r,q,p,k=key:p["result"].pop(k), "DRAG_MCP_SHAPE", False)
    for label,value in (("nondict",[]), ("null",None)):
        drag_case("mcp_result_"+label, lambda r,q,p,v=value:p.__setitem__("result",v), "ENVELOPE", False)
    drag_case("mcp_extra_field", lambda r,q,p:p["result"].__setitem__("extra",1), "DRAG_MCP_SHAPE", False)
    for label,value in (("dict",{}), ("empty",[]), ("two",[{},{}]), ("nondict_row",[None]),
            ("missing_text",[{"type":"text"}]), ("wrong_type",[{"type":"image","text":"{}"}]),
            ("nonstr_text",[{"type":"text","text":{}}]), ("extra_field",[{"type":"text","text":"{}","extra":1}])):
        drag_case("mcp_content_"+label, lambda r,q,p,v=value:p["result"].__setitem__("content",v), "DRAG_MCP_SHAPE", False)
    drag_case("text_structured_conflict", lambda r,q,p:p["result"]["content"][0].__setitem__("text","{}"), "TEXT_STRUCTURED_CONFLICT", False)
    for key in ("command", "command_id", "elapsed_msec", "error", "response", "result", "success"):
        drag_case("missing_outer_"+key, lambda r,q,p,k=key:p["result"]["structuredContent"].pop(k), "DRAG_BRIDGE_SHAPE")
    drag_case("outer_extra", lambda r,q,p:p["result"]["structuredContent"].__setitem__("extra",1), "DRAG_BRIDGE_SHAPE")
    for label,value in (("list",[]), ("null",None), ("string","bad")):
        drag_case("inner_shape_"+label, lambda r,q,p,v=value:p["result"]["structuredContent"].__setitem__("response",v), "DRAG_BRIDGE_SHAPE")
    for key in ("command", "elapsed_msec", "id", "result", "success", "timestamp"):
        drag_case("missing_inner_"+key, lambda r,q,p,k=key:p["result"]["structuredContent"]["response"].pop(k), "DRAG_BRIDGE_SHAPE")
    drag_case("inner_extra", lambda r,q,p:p["result"]["structuredContent"]["response"].__setitem__("error",""), "DRAG_BRIDGE_SHAPE")
    for label,mutate,token in (
        ("bridge_command_conflict",lambda d:d["response"].__setitem__("command","query_node"),"BRIDGE_CONFLICT"),
        ("bridge_id_conflict",lambda d:d["response"].__setitem__("id","send_input_999"),"BRIDGE_CONFLICT"),
        ("bridge_false_success",lambda d:d.__setitem__("success",False),"BRIDGE_CONFLICT"),
        ("bridge_inner_false_success",lambda d:d["response"].__setitem__("success",False),"BRIDGE_CONFLICT"),
        ("bridge_error",lambda d:d.__setitem__("error","timeout; effects unknown"),"BRIDGE_CONFLICT"),
        ("bridge_payload_conflict",lambda d:d["response"].__setitem__("result",{}),"BRIDGE_CONFLICT"),
        ("bridge_payload_list",lambda d:d.__setitem__("result",[]),"BRIDGE_CONFLICT"),
        ("bridge_boolean_elapsed",lambda d:d.__setitem__("elapsed_msec",True),"BRIDGE_TIMING"),
        ("bridge_missing_timestamp",lambda d:d["response"].__setitem__("timestamp",""),"BRIDGE_TIMING"),
    ):
        drag_case(label, lambda r,q,p,m=mutate:m(p["result"]["structuredContent"]), token)
    for label,mutate in (
        ("payload_extra",lambda d:d.__setitem__("extra",1)),
        ("payload_missing_count",lambda d:d.pop("event_count")),
        ("payload_missing_results",lambda d:d.pop("results")),
        ("empty_results",lambda d:d.__setitem__("results",[])),
        ("two_results",lambda d:d["results"].append(copy.deepcopy(d["results"][0]))),
        ("nondict_row",lambda d:d.__setitem__("results",[None])),
        ("nondict_results",lambda d:d.__setitem__("results",{})),
    ):
        drag_case(label, lambda r,q,p,m=mutate:m(drag_result(p)), "DRAG_INPUT_RESULT")
    for key,values in (("event_count",(0,2,True,"1",1.5)), ("button_index",(0,2,True,"1",1.5)),
            ("steps",(0,7,241,True,"8",8.5)), ("success",(False,1,"true")), ("type",("mouse_button","MOUSE_DRAG",None))):
        for value in values:
            drag_case("invalid_result_"+key+"_"+repr(value),
                lambda r,q,p,k=key,v=value:(drag_result(p) if k=="event_count" else drag_result(p)["results"][0]).__setitem__(k,v), "DRAG_INPUT_RESULT")
    for key in ("success", "type", "button_index", "from_position", "to_position", "steps"):
        drag_case("missing_result_"+key, lambda r,q,p,k=key:drag_result(p)["results"][0].pop(k), "DRAG_INPUT_RESULT")
    drag_case("row_extra", lambda r,q,p:drag_result(p)["results"][0].__setitem__("position",{"x":1,"y":2}), "DRAG_INPUT_RESULT")
    for endpoint in ("from_position", "to_position"):
        for label,value in (("null",None), ("array",[100,200]), ("missing",{"x":100}),
                ("extra",{"x":100,"y":200,"z":0}), ("bool",{"x":True,"y":200}),
                ("negative",{"x":-1,"y":200}), ("nan",{"x":float("nan"),"y":200}),
                ("inf",{"x":float("inf"),"y":200}), ("overflow",{"x":10**400,"y":200}),
                ("shifted",{"x":101,"y":200})):
            drag_case("result_"+endpoint+"_"+label, lambda r,q,p,k=endpoint,v=value:drag_result(p)["results"][0].__setitem__(k,v),
                "NONFINITE_JSON" if label in {"nan","inf"} else "DRAG_INPUT_RESULT")
    def drag_swapped(record, request, response):
        sent=drag_result(response)["results"][0]
        sent["from_position"],sent["to_position"]=sent["to_position"],sent["from_position"]
    drag_case("swapped_echo", drag_swapped, "DRAG_INPUT_RESULT")

    def drag_zero(record, request, response):
        request["params"]["arguments"]["from_position"]={"x":0,"y":0}
        drag_result(response)["results"][0]["from_position"]={"x":0.0,"y":0.0}
    drag_case("zero_endpoint_exact_numeric_echo",drag_zero)
    for axis,value in (("x",True),("y",False)):
        def drag_coordinate_bool(record,request,response,a=axis,v=value):
            request["params"]["arguments"]["from_position"][a]=int(v)
            drag_result(response)["results"][0]["from_position"][a]=v
        drag_case("echo_boolean_numeric_trap_"+axis,drag_coordinate_bool,"DRAG_INPUT_RESULT")
    def drag_boolean_step(record,request,response):
        request["params"]["arguments"]["steps"]=1
        drag_result(response)["results"][0]["steps"]=True
    drag_case("step_boolean_numeric_trap",drag_boolean_step,"DRAG_INPUT_RESULT")
    for label,value in (("list",[]),("null",None)):
        drag_case("structured_"+label,lambda r,q,p,v=value:p["result"].__setitem__("structuredContent",v),"STRUCTURED_RESULT_MISSING")

    # Independent-review plumbing uses in-memory fixture refs, not an actual MCP run.
    drag_records=fixtures();drag_records.append(drag_packet())
    drag_idx,drag_raw_reader=packed(drag_records)
    drag_store={}
    def drag_keep(name,payload):
        raw=s.provenance.canonical(payload);drag_store[name]=raw
        return {"path":name,"sha256":s.provenance.sha(raw)}
    def drag_reader(reference):
        if reference["path"] in drag_store:
            raw=drag_store[reference["path"]]
            if s.provenance.sha(raw)!=reference["sha256"]:raise ValueError("DRAG_FIXTURE_REFERENCE_DRIFT")
            return raw
        return drag_raw_reader(reference)
    drag_bindings={"index":drag_keep("drag-fixture-index",drag_idx),"first_id":2,"last_id":10,
        "project_root":root.resolve().as_posix(),"project_identity":s.PROJECT_IDENTITY}
    def drag_profile_case(modify=None,review_modify=None,omit_review=False,consume=1,source_chain=False):
        payload={**drag_bindings,"historical_full_code_mcp_status":"FAIL_UNPROVEN",
            "required_gate_complete":False,"human_green":False,"production_green":False,
            "bound_sources":{path:s.provenance.sha((root/path).read_bytes()) for path in s.OP_SOURCE_PATHS},
            "entry_scenes":["res://scenes/main.tscn"],
            "runtime_evidence":[drag_keep("drag-fixture-evidence",{"fixture_only":True,"real_mcp":False})],
            "entries":[{"id":10,"request":drag_idx["records"][-1]["request"],
                "response":drag_idx["records"][-1]["response"],"outcome":drag_outcome}]}
        if modify:modify(payload)
        pref=drag_keep("drag-fixture-profile",payload)
        review={**drag_bindings,"profile":pref,"bound_sources":payload["bound_sources"],
            "entry_scenes":payload["entry_scenes"],"runtime_evidence":payload["runtime_evidence"],
            "historical_full_code_mcp_status":"FAIL_UNPROVEN","required_gate_complete":False,
            "human_green":False,"production_green":False,"status":"PASS_SCOPED_OPERATION_CLASSIFICATION",
            "reviewer":"/root/governance_history_audit","findings_checked":["ISOLATED_FIXTURE_ONLY"],"unresolved_blockers":[]}
        if review_modify:review_modify(review)
        document={**drag_bindings,"operation_profile":pref}
        if not omit_review:document["operation_review"]=drag_keep("drag-fixture-review",review)
        validator=s.reviewed_operation_validator(root,document,drag_idx,drag_reader,True)
        if source_chain:
            verified=s.verify_indexed_source_chains(root,specs,drag_idx,2,10,drag_reader,operation_validator=validator)
            return set(verified["sources"])=={"tools/a.py","tests/b.gd"}
        last=drag_idx["records"][-1]
        for _ in range(consume):
            validator(last,s.provenance.strict_json(drag_reader(last["request"])),
                s.provenance.strict_json(drag_reader(last["response"])))
        validator.finish()
        return True
    check("drag_profile_exact_fixture_consumption",drag_profile_case())
    check("drag_profile_interleaved_fixture_source_chain",drag_profile_case(source_chain=True))
    for label,modify,token in (
        ("omitted",lambda p:p["entries"].clear(),"EXACT_COVERAGE"),
        ("duplicate",lambda p:p["entries"].append(copy.deepcopy(p["entries"][0])),"ENTRY_SCHEMA"),
        ("out_of_interval",lambda p:p["entries"][0].__setitem__("id",11),"EXACT_COVERAGE"),
        ("source_write_exemption",lambda p:p["entries"].append(dict(p["entries"][0],id=4)),"EXACT_COVERAGE"),
        ("wrong_outcome",lambda p:p["entries"][0].__setitem__("outcome","RUNTIME_SINGLE_POINTER_INPUT_SENT"),"OUTCOME"),
        ("stale_sources",lambda p:p["bound_sources"].__setitem__("addons/funplay_mcp/core/funplay_core_tools.gd","0"*64),"SOURCE_DRIFT"),
        ("history_green",lambda p:p.__setitem__("historical_full_code_mcp_status","PASS"),"FALSE_GREEN"),
    ):
        reject("drag_profile_"+label,lambda m=modify:drag_profile_case(m),token)
    for kind in ("request","response"):
        reject("drag_profile_"+kind+"_mismatch",lambda k=kind:drag_profile_case(
            lambda p:p["entries"][0].__setitem__(k,dict(p["entries"][0][k],sha256="0"*64))),"ENTRY_BINDING")
    reject("drag_profile_missing_review",lambda:drag_profile_case(omit_review=True),"operation_review")
    reject("drag_profile_review_mismatch",lambda:drag_profile_case(review_modify=
        lambda r:r.__setitem__("profile",dict(r["profile"],sha256="0"*64))),"INDEPENDENT_REVIEW")
    reject("drag_profile_unconsumed",lambda:drag_profile_case(consume=0),"UNCONSUMED")
    reject("drag_profile_double_consume",lambda:drag_profile_case(consume=2),"ENTRY_BINDING")

    # Mixed product/tool source fixtures only. Mocked dependencies below test
    # joining/dispatch contracts, never confer real source or workspace admission.
    tool_a,tool_b=sorted(s.MIXED_TOOLING_PATHS)
    def mixed_fixture(time_shift=0, missing_time=False):
        files={}
        def put(name,value):
            raw=s.provenance.canonical(value)
            item={"path":"mixed-fixture/"+name,"sha256":s.provenance.sha(raw)}
            files[item["path"]]=raw
            return item
        def read(item):
            raw=files[item["path"]]
            if s.provenance.sha(raw)!=item["sha256"]:raise ValueError("MIXED_FIXTURE_HASH")
            return raw
        def rr(project,item):
            return read(item) if item["path"] in files else c.read_ref(project,item)
        old={tool_a:"1"*64,tool_b:"2"*64}
        middle={tool_a:"3"*64,tool_b:"4"*64}
        final={tool_a:"5"*64,tool_b:"6"*64}
        records=[]
        for oid in range(1,31):
            second = oid + (time_shift if oid >= 20 else 0)
            meta = {"id":oid,"kind":"metadata",
                    "started_utc":f"2026-09-27T00:00:{second:02}.000Z",
                    "finished_utc":f"2026-09-27T00:00:{second:02}.500Z"}
            if missing_time and oid == 20:
                meta.pop("started_utc")
            records.append({"id":oid,"request":put(f"{oid}-request",{"id":oid,"kind":"request"}),
                            "response":put(f"{oid}-response",{"id":oid,"kind":"response"}),
                            "metadata":put(f"{oid}-metadata",meta)})
        index_ref=put("index",{"records":records})
        def document(name,specs,start,end):
            data={"historical_full_code_mcp_status":"FAIL_UNPROVEN","index":index_ref,
                  "first_id":start,"last_id":end,"sources":specs}
            return put(name,data)
        def spec(path,before,after):
            return {"path":path,"before_sha256":before,"sha256":after}
        tool_specs=[spec(path,old[path],middle[path]) for path in (tool_a,tool_b)]
        tail_specs=[spec(path,middle[path],final[path]) for path in (tool_a,tool_b)]
        tool_doc=document("tool-source006",tool_specs,10,15)
        tail_doc=document("tool-source007",tail_specs,20,25)
        parent_successor=put("successor005",{"current_sources":old})
        source006=put("successor006",{"predecessor":parent_successor,"current_sources":middle,
            "source_transitions":[{"path":p,"chain":tool_doc} for p in (tool_a,tool_b)]})
        source007=put("successor007",{"predecessor":source006,"current_sources":final,
            "source_transitions":[{"path":p,"chain":tail_doc} for p in (tool_a,tool_b)]})
        before=snapshot([source("tests/mixed.gd","before")])
        after=snapshot([source("tests/mixed.gd","after")])
        before_ref=put("inputs-before",before);after_ref=put("inputs-after",after)
        auth={"path":"reports/reuse/full_convergence/generation10/commercial_slice_layered_authorization_001.json",
              "sha256":"73add2b32c712381bde1b0f9fa267c65c08ed413a26274bdd71547d306cdc2b2"}
        scope={"scope":"NON_RELEASE_DEVELOPMENT_ONLY","task_id":"DECK_LIFECYCLE_PRESENTATION_SLICE_V1",
               "authorization":auth,"new_owner_count":0,"new_asset_count":0,"product_reimplementation_count":0,
               "files":["tests/mixed.gd"],"tooling_files":[tool_a,tool_b]}
        scope_ref=put("scope",scope)
        product_specs=[spec("tests/mixed.gd",before["files"][0]["sha256"],after["files"][0]["sha256"]),
                       spec(scope_ref["path"],None,scope_ref["sha256"])]
        mixed_doc=document("mixed-source",product_specs+tool_specs,1,15)
        assets_ref=put("assets",{"dependencies":[{"path":"a.png"}],
            "summary":{"assets_without_complete_exact_registry_facts":["a.png"]}})
        parent={"inputs_after":before_ref,"source_sha256":{"tests/mixed.gd":before["files"][0]["sha256"]},
                "asset_scope":{"review":assets_ref},"supplementary_inherited_checks":{"source_successor":parent_successor}}
        proof={"task_id":scope["task_id"],"status":"PASS_AFFECTED_BASELINE_ONLY",
               "historical_full_code_mcp_status":"FAIL_UNPROVEN","required_gate_complete":False,
               "asset_release_complete":False,"production_green":False,"human_green":False,
               "authorization":auth,"scope_record":scope_ref,"inputs_before":after_ref,"inputs_after":after_ref,
               "bound_run_evidence":put("runs",{"before_after_complete_payload_equal":True,
                    "input_before":after_ref,"input_after":after_ref}),
               "input_delta":s.actual_input_delta(before,after),
               "source_sha256":{"tests/mixed.gd":after["files"][0]["sha256"]},
               "source_chains":[mixed_doc,tail_doc],"asset_scope":{"review":assets_ref},
               "supplementary_inherited_checks":{"source_successor":source007}}
        def verify_document(project,value,reader,check_live_sources=True):
            outputs={}
            for row in value["sources"]:
                path=row["path"]
                start=(10 if path==tool_a else 13) if row["sha256"] in middle.values() else (20 if path==tool_a else 23)
                if path not in old:start=value["first_id"]
                outputs[path]={"transitions":[{"before_read_id":start,"write_id":start+1,
                    "before_sha256":row["before_sha256"],"after_sha256":row["sha256"]}],
                    "read_ids":[start,start+2],"sha256":row["sha256"]}
            return {"sources":outputs}
        def change_doc(which,modify):
            value=json.loads(read(proof["source_chains"][which]));modify(value)
            proof["source_chains"][which]=put("changed-doc-"+str(which),value)
        def change_scope(modify):
            value=copy.deepcopy(scope);modify(value);proof["scope_record"]=put("changed-scope",value)
        return {"parent":parent,"proof":proof,"scope":scope,"read":read,"rr":rr,"put":put,
                "document":verify_document,"change_doc":change_doc,"change_scope":change_scope,
                "old":old,"middle":middle,"final":final,"source006":source006,"source007":source007,
                "parent_successor":parent_successor,"mixed_doc":mixed_doc,"tail_doc":tail_doc}
    def run_mixed(f, live=False, successor_error=None):
        with mock.patch.object(s,"verify_completion_successor",side_effect=successor_error) as delegated:
            with mock.patch.object(s,"verify_source_document",side_effect=f["document"]):
                s.verify_preflight_delta(root,f["parent"],f["proof"],f["rr"],f["read"],check_live=live)
        return delegated.call_args_list
    f=mixed_fixture();calls=run_mixed(f)
    check("mixed_exact_product_and_two_tool_segments",len(calls)==1 and calls[0].kwargs=={"check_live":False})
    def segmented_product_fixture(time_shift=0, missing_time=False):
        f=mixed_fixture(time_shift=time_shift, missing_time=missing_time)
        path="tests/mixed.gd"
        middle="7"*64
        final=f["proof"]["source_sha256"][path]
        f["change_doc"](0,lambda x:x["sources"][0].__setitem__("sha256",middle))
        f["change_doc"](1,lambda x:x["sources"].append(
            {"path":path,"before_sha256":middle,"sha256":final}))
        return f
    f=segmented_product_fixture();calls=run_mixed(f)
    check("product_two_verified_segments_join_exact_parent_to_leaf",
          len(calls)==1 and calls[0].kwargs=={"check_live":False})
    reject("product_segment_raw_time_reorder",
           lambda:run_mixed(segmented_product_fixture(time_shift=-19)),
           "PRODUCT_SEGMENT_TIME_REORDER")
    reject("product_segment_raw_time_overlap",
           lambda:run_mixed(segmented_product_fixture(time_shift=-17)),
           "PRODUCT_SEGMENT_TIME_REORDER")
    reject("product_segment_raw_time_missing",
           lambda:run_mixed(segmented_product_fixture(missing_time=True)),
           "PRODUCT_SEGMENT_TIME_UNPROVEN")
    f=segmented_product_fixture()
    second=json.loads(f["read"](f["proof"]["source_chains"][1]))
    third={"historical_full_code_mcp_status":"FAIL_UNPROVEN","index":second["index"],
           "first_id":26,"last_id":29,"sources":[{
               "path":"tests/mixed.gd","before_sha256":"8"*64,
               "sha256":f["proof"]["source_sha256"]["tests/mixed.gd"]}]}
    f["change_doc"](1,lambda x:x["sources"][-1].__setitem__("sha256","8"*64))
    f["proof"]["source_chains"].append(f["put"]("product-third-segment",third))
    calls=run_mixed(f)
    check("product_three_verified_segments_join_exact_parent_to_leaf",
          len(calls)==1 and calls[0].kwargs=={"check_live":False})
    for label,modify,token in (
        ("wrong_next_preimage",lambda f:f["change_doc"](1,lambda x:x["sources"][-1].__setitem__(
            "before_sha256","0"*64)),"PRODUCT_SOURCE_GAP_OR_REORDER"),
        ("missing_tail",lambda f:f["change_doc"](1,lambda x:x["sources"].pop()),
            "COMPLETE_SOURCE_DELTA_MISMATCH"),
        ("wrong_terminal",lambda f:f["change_doc"](1,lambda x:x["sources"][-1].__setitem__(
            "sha256","9"*64)),"COMPLETE_SOURCE_DELTA_MISMATCH"),
        ("foreign_target",lambda f:f["change_doc"](1,lambda x:x["sources"][-1].__setitem__(
            "path","tests/foreign.gd")),"COMPLETE_SOURCE_DELTA_MISMATCH"),
        ("duplicate_replay",lambda f:f["proof"]["source_chains"].append(
            f["put"]("replayed-product-segment",{
                "historical_full_code_mcp_status":"FAIL_UNPROVEN","index":
                    json.loads(f["read"](f["proof"]["source_chains"][1]))["index"],
                "first_id":26,"last_id":29,"sources":[
                    {"path":"tests/mixed.gd","before_sha256":"7"*64,
                     "sha256":f["proof"]["source_sha256"]["tests/mixed.gd"]}]})),
            "PRODUCT_SOURCE_GAP_OR_REORDER"),
    ):
        f=segmented_product_fixture();modify(f)
        reject("product_segment_"+label,lambda:run_mixed(f),token)
    # Live validation is still delegated before any source can be accepted.
    f=mixed_fixture()
    reject("mixed_current_leaf_live_failure_propagates",lambda:run_mixed(f,True,ValueError("LIVE_DRIFT")),"LIVE_DRIFT")
    for label,modify,token in (
        ("scope_type",lambda f:f["change_scope"](lambda x:x.__setitem__("tooling_files",{})),"TOOLING_SCOPE"),
        ("scope_duplicate",lambda f:f["change_scope"](lambda x:x["tooling_files"].append(tool_a)),"TOOLING_SCOPE"),
        ("scope_foreign_tool",lambda f:f["change_scope"](lambda x:x["tooling_files"].append("tools/other.py")),"TOOLING_SCOPE"),
        ("scope_missing",lambda f:f["change_scope"](lambda x:x.pop("tooling_files")),"COMPLETE_SOURCE_DELTA_MISMATCH"),
        ("undeclared_second_tool",lambda f:f["change_scope"](lambda x:x.__setitem__("tooling_files",[tool_a])),"TOOLING_UNDECLARED_CHANGE"),
        ("missing_parent_ref",lambda f:f["parent"]["supplementary_inherited_checks"].pop("source_successor"),"source_successor"),
        ("missing_current_ref",lambda f:f["proof"]["supplementary_inherited_checks"].pop("source_successor"),"source_successor"),
        ("empty_successor",lambda f:f["proof"]["supplementary_inherited_checks"].__setitem__("source_successor",f["parent_successor"]),"TOOLING_EMPTY_SUCCESSOR"),
        ("wrong_parent_hash",lambda f:f["parent"]["supplementary_inherited_checks"]["source_successor"].__setitem__("sha256","0"*64),"MIXED_FIXTURE_HASH"),
        ("parent_not_ancestor",lambda f:f["parent"]["supplementary_inherited_checks"].__setitem__("source_successor",f["put"]("unrelated-parent",{"current_sources":f["old"]})),"TOOLING_PARENT_NOT_ANCESTOR"),
        ("product_empty",lambda f:(f["proof"].__setitem__("inputs_before",f["parent"]["inputs_after"]),f["proof"].__setitem__("inputs_after",f["parent"]["inputs_after"]),f["proof"].__setitem__("input_delta",[]),f["proof"].__setitem__("bound_run_evidence",f["put"]("empty-runs",{"before_after_complete_payload_equal":True,"input_before":f["parent"]["inputs_after"],"input_after":f["parent"]["inputs_after"]}))),"EXACT_INPUT_DELTA_REQUIRED"),
        ("product_delta_forged",lambda f:f["proof"].__setitem__("input_delta",[]),"EXACT_INPUT_DELTA_REQUIRED"),
        ("product_scope_wrong",lambda f:f["change_scope"](lambda x:x.__setitem__("files",["tests/other.gd"])),"SCOPE_DELTA_MISMATCH"),
        ("product_missing_spec",lambda f:f["change_doc"](0,lambda x:x["sources"].pop(0)),"COMPLETE_SOURCE_DELTA_MISMATCH"),
        ("tool_missing_spec",lambda f:f["change_doc"](0,lambda x:x["sources"].pop(2)),"TOOLING_SOURCE_GAP_OR_REORDER"),
        ("tool_segment_reorder",lambda f:f["proof"]["source_chains"].reverse(),"TOOLING_SOURCE_GAP_OR_REORDER"),
        ("tool_segment_duplicate",lambda f:f["proof"]["source_chains"].append(f["tail_doc"]),"TOOLING_SOURCE_GAP_OR_REORDER"),
        ("tool_middle_hash",lambda f:f["change_doc"](1,lambda x:x["sources"][0].__setitem__("before_sha256","0"*64)),"TOOLING_SOURCE_GAP_OR_REORDER"),
        ("tool_final_hash",lambda f:f["change_doc"](1,lambda x:x["sources"][0].__setitem__("sha256","0"*64)),"TOOLING_EXACT_RAW_CHAIN_REQUIRED"),
        ("tool_missing_tail",lambda f:f["proof"]["source_chains"].pop(),"TOOLING_EXACT_RAW_CHAIN_REQUIRED"),
        ("tool_as_product_pin",lambda f:f["proof"]["source_sha256"].__setitem__(tool_a,f["final"][tool_a]),"NEW_SOURCE_NOT_INHERITED_OR_PROVEN"),
        ("product_duplicate_doc",lambda f:f["proof"]["source_chains"].append(f["mixed_doc"]),"PRODUCT_SOURCE_GAP_OR_REORDER"),
        ("historical_green",lambda f:f["proof"].__setitem__("historical_full_code_mcp_status","PASS"),"HISTORICAL_FALSE_GREEN"),
    ):
        f=mixed_fixture();modify(f)
        reject("mixed_"+label,lambda:run_mixed(f),token)
    # Exact bytes, not an equal summary/hash endpoint, bind the actual operation.
    f=mixed_fixture()
    def replace_tool_raw(value):
        index=json.loads(f["read"](value["index"]))
        index["records"][10]["request"]=f["put"]("different-write",{"id":11,"kind":"different"})
        value["index"]=f["put"]("different-index",index)
    f["change_doc"](0,replace_tool_raw)
    reject("mixed_same_endpoint_different_raw_write",lambda:run_mixed(f),"TOOLING_EXACT_RAW_CHAIN_REQUIRED")
    # A caller-owned proof flag cannot suppress the actual current live call.
    f=mixed_fixture()
    leaf=json.loads(f["read"](f["source007"]));leaf["check_live"]=False
    f["proof"]["supplementary_inherited_checks"]["source_successor"]=f["put"]("leaf-with-ignored-flag",leaf)
    with mock.patch.object(s,"verify_completion_successor") as delegated:
        with mock.patch.object(s,"verify_source_document",side_effect=f["document"]):
            s._preflight_tooling_sources(root,f["parent"],f["proof"],f["scope"],f["rr"],f["read"],True)
    check("mixed_payload_flag_cannot_disable_live",delegated.call_args.kwargs=={"check_live":True})
    # The internal historical switch cannot weaken the current default or be a payload flag.
    with mock.patch.object(s,"_verify_completion_proof") as verify:
        s.verify_completion_successor(root,task,old_drift,s.COMPLETION_SOURCE_ROOT,c.read_ref,c.external_evidence,check_live=False)
        historical_call=verify.call_args
    check("mixed_historical_mode_only_passed_by_caller",historical_call.kwargs=={"check_live":False})
    reject("mixed_nonboolean_live_mode",lambda:s.verify_completion_successor(root,task,old_drift,s.COMPLETION_SOURCE_ROOT,c.read_ref,c.external_evidence,check_live=0),"LIVE_MODE")

    # Isolated identity-hook fixtures reuse the real frozen proof only to test
    # acceptance/rejection branches; they are never current successor evidence.
    replacement_auth = json.loads(c.read_ref(root, s.SOURCE_REVIEW_REPLACEMENT))
    def replacement_review_case(review_change=None, proof_change=None, path=None, authority_change=None, full_graph=False):
        proof = copy.deepcopy(historical)
        proof["predecessor"] = copy.deepcopy(replacement_auth["predecessor"])
        review = json.loads(c.external_evidence(proof["independent_direct_review"]))
        review.update({"reviewer": replacement_auth["replacement"]["reviewer"],
                       "reviewer_thread_id": replacement_auth["replacement"]["thread_id"],
                       "replacement_authorization": s.SOURCE_REVIEW_REPLACEMENT})
        if review_change: review_change(review)
        review_raw = s.provenance.canonical(review)
        review_ref = {"path":"isolated-replacement-review", "sha256":s.provenance.sha(review_raw)}
        proof["independent_direct_review"] = review_ref
        if proof_change: proof_change(proof)
        proof_raw = s.provenance.canonical(proof)
        proof_ref = {"path":path or replacement_auth["successor_path"], "sha256":s.provenance.sha(proof_raw)}
        def reader(project, reference):
            if reference == proof_ref: return proof_raw
            if reference == s.SOURCE_REVIEW_REPLACEMENT and authority_change:
                return authority_change(c.read_ref(project, reference))
            return c.read_ref(project, reference)
        def external(reference):
            return review_raw if reference == review_ref else c.external_evidence(reference)
        verify = s.verify_completion_successor if full_graph else s._verify_completion_proof
        verify(root, task, old_drift, proof_ref, reader, external, check_live=False)
    replacement_review_case()
    check("replacement_identity_hook_isolated_positive_not_admission", True)
    for label, modify in (
        ("wrong_role", lambda r:r.__setitem__("reviewer", "/root/unapproved")),
        ("wrong_thread", lambda r:r.__setitem__("reviewer_thread_id", "00000000-0000-0000-0000-000000000000")),
        ("missing_thread", lambda r:r.pop("reviewer_thread_id")),
        ("missing_authorization", lambda r:r.pop("replacement_authorization")),
        ("stale_authorization", lambda r:r.__setitem__("replacement_authorization", dict(s.SOURCE_REVIEW_REPLACEMENT,sha256="0"*64))),
        ("foreign_authorization", lambda r:r.__setitem__("replacement_authorization", dict(s.SOURCE_REVIEW_REPLACEMENT,path="foreign.json"))),
        ("wrong_source_hash", lambda r:r["source_sha256"].__setitem__(changed_path,"0"*64)),
        ("missing_source_hash", lambda r:r["source_sha256"].pop(changed_path)),
        ("unresolved_blocker", lambda r:r.__setitem__("unresolved_blockers", ["UNRESOLVED"])),
        ("failed_verdict", lambda r:r.__setitem__("status", "FAIL_SCOPED_CURRENT_SOURCE_REVIEW")),
        ("empty_findings", lambda r:r.__setitem__("findings_checked", [])),
    ):
        reject("replacement_"+label, lambda m=modify:replacement_review_case(review_change=m), "INDEPENDENT_REVIEW_REQUIRED")
    reject("replacement_wrong_predecessor", lambda:replacement_review_case(
        proof_change=lambda p:p.__setitem__("predecessor",s.COMPLETION_SOURCE_ROOT)), "INDEPENDENT_REVIEW_REQUIRED")
    reject("replacement_wrong_successor_path", lambda:replacement_review_case(path="unapproved-successor009.json"), "INDEPENDENT_REVIEW_REQUIRED")
    reject("replacement_auth_bytes_drift", lambda:replacement_review_case(authority_change=lambda b:b+b" "), "AUTHORIZATION_DRIFT")
    reject("replacement_source_scope_missing", lambda:replacement_review_case(
        proof_change=lambda p:p["current_sources"].pop(changed_path), full_graph=True), "HOP_SOURCE_COVERAGE")
    reject("replacement_does_not_authorize_operation_review", lambda:drag_profile_case(review_modify=lambda r:r.update({
        "reviewer":replacement_auth["replacement"]["reviewer"],
        "reviewer_thread_id":replacement_auth["replacement"]["thread_id"],
        "replacement_authorization":s.SOURCE_REVIEW_REPLACEMENT})), "INDEPENDENT_REVIEW")


    # Actual retained Codex evidence is the positive control; mutations below
    # are isolated verifier inputs, never claimed as new editor operations.
    ca = s.codex_authorization(root)
    cd = {"format": s.CODEX_PROFILE, "authorization": s.CODEX_ADMISSION_AUTH,
          "index": ca["product_index"], "sources": ca["product_sources"],
          "derived_assets": ca["derived_assets"], "generated_imports": ca["generated_imports"],
          "first_id": 4000, "last_id": 4256, "historical_full_code_mcp_status": "FAIL_UNPROVEN"}
    cv = s.verify_source_document(root, cd, c.external_evidence, check_live_sources=False)
    check("codex_retained_19_complete_content_chains", set(cv["sources"]) == {x["path"] for x in ca["product_sources"]})
    check("codex_three_complete_binary_histories", all(len(cv["sources"][a["path"]]["binary_write_history"]) == 3 for a in ca["assets"]))
    for label, change, token in (
        ("unknown_format", lambda d:d.__setitem__("format", "ANY_PNG"), "UNSUPPORTED_FORMAT"),
        ("missing_authorization", lambda d:d.pop("authorization"), "FINITE_SCOPE"),
        ("old_main_hash", lambda d:next(x for x in d["sources"] if x["path"] == "scenes/main.tscn").__setitem__("sha256", "d99b7ae769172b1a7d2d7860223fcf397c8526182b9e2983e8411663401a5c94"), "FINITE_SCOPE"),
        ("extra_asset", lambda d:d["sources"].append({"path":"assets/unlisted.png","before_sha256":None,"sha256":"0"*64}), "FINITE_SCOPE"),
        ("missing_png", lambda d:d["sources"].pop(), "FINITE_SCOPE"),
        ("missing_import", lambda d:d["generated_imports"].pop(), "FINITE_SCOPE"),
        ("unknown_import", lambda d:d["generated_imports"][0].__setitem__("path", "assets/other.png.import"), "FINITE_SCOPE"),
        ("missing_origin", lambda d:d.pop("derived_assets"), "FINITE_SCOPE"),
        ("foreign_index", lambda d:d["index"].__setitem__("sha256", "0"*64), "FINITE_SCOPE"),
        ("partial_transcript", lambda d:d.__setitem__("first_id", 4192), "FINITE_SCOPE"),
        ("history_promotion", lambda d:d.__setitem__("historical_full_code_mcp_status", "PASS"), "HISTORICAL_PROMOTION"),
    ):
        d = copy.deepcopy(cd); change(d)
        reject("codex_"+label, lambda d=d:s.verify_source_document(root,d,c.external_evidence), token)
    actual_read_bytes = Path.read_bytes
    # Keep the old Codex derivation fixture at its verified source snapshot
    # when isolating a generated-import mutation from this later menu change.
    historical_menu_path = root / "scripts/runtime/menu_lifecycle_application_flow_controller.gd"
    historical_menu_raw = json.loads((Path("E:/SpaceSyndicateData/evidence/ae850e00e6a28132/menu-terminal-continue-fix-20260927-001") /
        "02-menu-before-read.json").read_bytes())
    historical_menu_bytes = historical_menu_raw["result"]["structuredContent"]["content"].encode()
    assert s.provenance.sha(historical_menu_bytes) == "877cbc130ca2b0f72ffc9b3eb0282f51b1c1bdc389dd20ac210f8f29594822c3"
    for label, target, token in (
        ("changed_render_input", ca["source_inputs"][0]["path"], "INPUT_HASH"),
        ("changed_license", next(x["path"] for x in ca["source_inputs"] if x["path"].endswith("LICENSE_CC0.txt")), "INPUT_HASH"),
        ("changed_main", "scenes/main.tscn", "CURRENT_CONTENT"),
        ("changed_output", ca["assets"][0]["path"], "CURRENT_CONTENT"),
        ("changed_import", ca["generated_imports"][0]["path"], "IMPORT_METADATA"),
    ):
        def changed_bytes(path, target=target, label=label):
            if label == "changed_import" and path == historical_menu_path:
                return historical_menu_bytes
            value = actual_read_bytes(path)
            return value+b"changed" if path == root / target else value
        with mock.patch.object(Path,"read_bytes",changed_bytes):
            reject("codex_"+label,lambda:s.verify_source_document(root,cd,c.external_evidence),token)
    actual_derivation = json.loads(c.external_evidence(ca["derived_assets"]))
    for label, mutate in (
        ("no_source_inputs", lambda d:d.__setitem__("source_inputs",[])),
        ("no_source_authority", lambda d:d.__setitem__("source_authority",[])),
        ("wrong_input_hash", lambda d:d["source_inputs"][0].__setitem__("sha256","0"*64)),
        ("wrong_output_hash", lambda d:d["assets"][0].__setitem__("sha256","0"*64)),
        ("omitted_failed_write", lambda d:d["write_read_rounds"].pop(0)),
        ("unsupported_derivation", lambda d:d.__setitem__("format","UNKNOWN")),
    ):
        modified=copy.deepcopy(actual_derivation);mutate(modified)
        def injected(ref, payload=s.provenance.canonical(modified)):
            return payload if ref==ca["derived_assets"] else c.external_evidence(ref)
        reject("codex_"+label,lambda:s.verify_source_document(root,cd,injected),"SOURCE_OR_PROCESS")
    # Real MCP array wrapper must agree with its text representation.
    ix=json.loads(c.external_evidence(ca["product_index"]))
    final_read=next(row for row in ix["records"] if row["id"]==4194)
    q=json.loads(c.external_evidence(s.narrow_ref(final_read["request"])))
    r=json.loads(c.external_evidence(s.narrow_ref(final_read["response"])))
    check("codex_real_array_wrapper",len(s.codex_rpc_data(q,r)["items"])==3)
    r["result"]["structuredContent"]["items"][0]["base64"]="conflict"
    reject("codex_conflicting_array_representation",lambda:s.codex_rpc_data(q,r),"REPRESENTATION_CONFLICT")
    cp={"dispatch_mode":"EXISTING_ACCEPTANCE_CHAIN","continuity_admission":s.CODEX_ADMISSION_AUTH,
        "successor_path":ca["preflight_path"],"predecessor":ca["preflight_predecessor"]}
    check("codex_exact_dispatch_authority",s.codex_admission(root,cp,{"path":ca["preflight_path"]})==ca)
    check("codex_legacy_dispatch_unchanged",s.codex_admission(root,{}) is None)
    for label,change in (
        ("unknown_mode",lambda p:p.__setitem__("dispatch_mode","READY")),
        ("missing_mode",lambda p:p.pop("dispatch_mode")),
        ("missing_grant",lambda p:p.pop("continuity_admission")),
        ("foreign_successor",lambda p:p.__setitem__("successor_path","future.json")),
        ("wrong_parent",lambda p:p.__setitem__("predecessor",s.GRAPH_ROOT)),
    ):
        p=copy.deepcopy(cp);change(p)
        reject("codex_dispatch_"+label,lambda:s.codex_admission(root,p),"DISPATCH_AUTHORITY")
    reject("codex_dispatch_copied_to_old_proof",lambda:s.codex_admission(root,cp,ca["preflight_predecessor"]),"DISPATCH_AUTHORITY")
    review={"continuity_admission":s.CODEX_ADMISSION_AUTH,"reviewer":ca["reviewer"],"reviewer_thread_id":ca["reviewer_thread_id"]}
    proof={"predecessor":ca["source_predecessor"],"current_sources":dict.fromkeys(ca["source_paths"],"fixture-only")}
    pr={"path":ca["source_successor_path"]}
    check("codex_exact_source009_reviewer",s.current_source_reviewer_authorized(root,pr,proof,review,c.read_ref))
    for field in ("reviewer","reviewer_thread_id","continuity_admission"):
        bad=copy.deepcopy(review);bad[field]="unapproved"
        check("codex_review_reject_"+field,not s.current_source_reviewer_authorized(root,pr,proof,bad,c.read_ref))
    check("codex_review_not_future_authority",not s.current_source_reviewer_authorized(root,{"path":"future.json"},proof,review,c.read_ref))

    # Historical name-only review is limited to six exact frozen proof identities.
    legacy_dir = "reports/reuse/full_convergence/generation10/"
    for n in range(2, 8):
        legacy_path = legacy_dir + f"continuity_source_successor_revalidation_{n:03}.json"
        legacy_raw = (root / legacy_path).read_bytes()
        legacy_proof = json.loads(legacy_raw)
        legacy_ref = {"path":legacy_path,"sha256":s.provenance.sha(legacy_raw)}
        legacy_review = {"reviewer":"/root/governance_history_audit"}
        check(f"legacy_source{n:03}_exact_reviewer",
              s.current_source_reviewer_authorized(root,legacy_ref,legacy_proof,legacy_review,c.read_ref))
        if n in (2, 7):
            bad_ref = dict(legacy_ref, sha256="0"*64)
            check(f"legacy_source{n:03}_changed_hash_rejected",
                  not s.current_source_reviewer_authorized(root,bad_ref,legacy_proof,legacy_review,c.read_ref))
            bad_proof = dict(legacy_proof, predecessor={"path":"wrong","sha256":"0"*64})
            check(f"legacy_source{n:03}_wrong_predecessor_rejected",
                  not s.current_source_reviewer_authorized(root,legacy_ref,bad_proof,legacy_review,c.read_ref))
            check(f"legacy_source{n:03}_future_path_rejected",
                  not s.current_source_reviewer_authorized(root,dict(legacy_ref,path="future.json"),
                                                           legacy_proof,legacy_review,c.read_ref))
            check(f"legacy_source{n:03}_batch013_name_rejected",
                  not s.current_source_reviewer_authorized(root,legacy_ref,legacy_proof,
                      {"reviewer":"/root/batch013_dynamic_audit"},c.read_ref))

    # Finite full-code start grant: independent of the older Codex grant.
    fa = s.full_code_start_authorization(root, c.read_ref)
    fr = {"full_code_start_authorization":s.FULL_CODE_START_AUTH,
          "reviewer":fa["reviewer"], "reviewer_thread_id":fa["reviewer_thread_id"]}
    fp = {"predecessor":fa["source_predecessor"], "current_sources":dict.fromkeys(fa["source_paths"],"fixture")}
    fref = {"path":fa["source_successor_path"]}
    check("full_code_start_exact_reviewer",s.current_source_reviewer_authorized(root,fref,fp,fr,c.read_ref))
    for label, change in (
        ("wrong_reviewer", lambda x:x.__setitem__("reviewer","foreign")),
        ("wrong_thread", lambda x:x.__setitem__("reviewer_thread_id","foreign")),
        ("wrong_grant", lambda x:x.__setitem__("full_code_start_authorization",s.CODEX_ADMISSION_AUTH)),
    ):
        bad=copy.deepcopy(fr);change(bad)
        check("full_code_start_"+label,not s.current_source_reviewer_authorized(root,fref,fp,bad,c.read_ref))
    check("full_code_start_future_rejected",not s.current_source_reviewer_authorized(root,{"path":"future.json"},fp,fr,c.read_ref))
    bad=copy.deepcopy(fp);bad["predecessor"]=s.COMPLETION_SOURCE_ROOT
    check("full_code_start_wrong_parent",not s.current_source_reviewer_authorized(root,fref,bad,fr,c.read_ref))
    check("full_code_start_legacy_lane",s.verify_full_code_start_lane(root,{},c.read_ref,c.external_evidence) is None)
    replacement={"path":fa["baseline_tool_path"],"before_sha256":fa["baseline_tool_before_sha256"],"sha256":"a"*64}
    oldref={"path":replacement["path"],"sha256":replacement["before_sha256"]}
    check("full_code_start_exact_baseline_tool",s.revalidated_tool_ref(oldref,replacement)=={"path":replacement["path"],"sha256":"a"*64})
    reject("full_code_start_wrong_baseline_preimage",lambda:s.revalidated_tool_ref(dict(oldref,sha256="b"*64),replacement),"PREIMAGE")
    reject("full_code_start_current_ref_without_017_grant_rejected",
           lambda:s.revalidated_tool_ref(dict(oldref,sha256="a"*64),replacement),"PREIMAGE")
    replacement017=dict(replacement,current_pin_preflight=s.PREFLIGHT017_CURRENT_AUDIT)
    check("full_code_start_017_current_ref_after_verified_grant",
          s.revalidated_tool_ref(dict(oldref,sha256="a"*64),replacement017)
          == {"path":replacement["path"],"sha256":"a"*64})
    reject("full_code_start_017_third_hash_rejected",
           lambda:s.revalidated_tool_ref(dict(oldref,sha256="b"*64),replacement017),"PREIMAGE")
    replacement018=dict(replacement,current_pin_preflight=s.PREFLIGHT018_CURRENT_PLAYABLE_STAGE)
    check("full_code_start_018_current_ref_after_verified_grant",
          s.revalidated_tool_ref(dict(oldref,sha256="a"*64),replacement018)
          == {"path":replacement["path"],"sha256":"a"*64})
    reject("full_code_start_018_third_hash_rejected",
           lambda:s.revalidated_tool_ref(dict(oldref,sha256="b"*64),replacement018),"PREIMAGE")
    reject("full_code_start_018_unpinned_current_ref_rejected",
           lambda:s.revalidated_tool_ref(dict(oldref,sha256="a"*64),
                                         dict(replacement,current_pin_preflight={"path":"future.json","sha256":"f"*64})),
           "PREIMAGE")
    replacement019=dict(replacement,current_pin_preflight=s.PREFLIGHT019_CURRENT_DECK_FEEDBACK)
    check("full_code_start_019_current_ref_after_verified_grant",
          s.revalidated_tool_ref(dict(oldref,sha256="a"*64),replacement019)
          == {"path":replacement["path"],"sha256":"a"*64})
    reject("full_code_start_019_third_hash_rejected",
           lambda:s.revalidated_tool_ref(dict(oldref,sha256="b"*64),replacement019),"PREIMAGE")
    other={"path":"tools/invoke_godot_test.ps1","sha256":"c"*64}
    check("full_code_start_unlisted_tool_unchanged",s.revalidated_tool_ref(other,replacement)==other)
    auth012=s.full_code_start_authorization(root,c.read_ref,s.FULL_CODE_SOURCE017_AUTH)
    check("full_code_start_017_exact_preflight_authority",
          auth012["preflight"]==s.PREFLIGHT017_CURRENT_AUDIT
          and auth012["predecessor_authorization"]==s.FULL_CODE_SOURCE016_FINAL_AUTH)
    check("full_code_start_017_exact_source_predecessors",
          auth012["source_predecessor"]["path"].endswith("continuity_source_successor_revalidation_016.json")
          and auth012["source_predecessor"]["sha256"]==s.provenance.sha(c.read_ref(root,auth012["source_predecessor"]))
          and auth012["preflight_source_predecessor"]==fa["source_predecessor"])
    check("full_code_start_017_audit_preimage_unchanged",
          auth012["baseline_tool_before_sha256"]==fa["baseline_tool_before_sha256"])
    auth012_source_document=s.provenance.strict_json(
        c.external_evidence(s.FULL_CODE_SOURCE017_AUTH_SOURCE_DOCUMENT))
    auth012_source_result=s.verify_source_document(root,auth012_source_document,
                                                    c.external_evidence)
    check("full_code_start_017_real_auth012_mcp_write_and_readback",
          auth012_source_document["first_id"]==9509
          and auth012_source_document["last_id"]==9510
          and auth012_source_result["sources"][s.FULL_CODE_SOURCE017_AUTH["path"]]["sha256"]
              ==s.FULL_CODE_SOURCE017_AUTH["sha256"]
          and auth012_source_result["sources"][s.FULL_CODE_SOURCE017_AUTH["path"]]["read_ids"]==[9510])
    reject("full_code_start_017_missing_lane_binding",
           lambda:s.verify_full_code_start_lane(root,{"preflight":s.PREFLIGHT017_CURRENT_AUDIT},
                                                  c.read_ref,c.external_evidence),"LANE_SCOPE")
    reject("full_code_start_018_missing_lane_binding",
           lambda:s.verify_full_code_start_lane(root,{"preflight":s.PREFLIGHT018_CURRENT_PLAYABLE_STAGE},
                                                  c.read_ref,c.external_evidence),"LANE_SCOPE")
    lane017={"preflight":s.PREFLIGHT017_CURRENT_AUDIT,"full_code_start_revalidation":{
        "authorization":s.FULL_CODE_SOURCE017_AUTH,
        "boundary_successor":s.FULL_CODE_BOUNDARY_SUCCESSOR,
        "source_successor":{"path":auth012["source_successor_path"],"sha256":"a"*64}}}
    for label,mutate in (
        ("wrong_preflight_sha",lambda q:q.__setitem__("preflight",dict(q["preflight"],sha256="0"*64))),
        ("wrong_boundary_sha",lambda q:q["full_code_start_revalidation"].__setitem__("boundary_successor",dict(s.FULL_CODE_BOUNDARY_SUCCESSOR,sha256="0"*64))),
        ("wrong_source_successor_path",lambda q:q["full_code_start_revalidation"].__setitem__("source_successor",{"path":"future.json","sha256":"a"*64})),
        ("auth011_reused",lambda q:q["full_code_start_revalidation"].__setitem__("authorization",s.FULL_CODE_SOURCE016_FINAL_AUTH)),
        ("missing_boundary",lambda q:q["full_code_start_revalidation"].pop("boundary_successor")),
    ):
        changed=copy.deepcopy(lane017);mutate(changed)
        reject("full_code_start_017_"+label,
               lambda:s.verify_full_code_start_lane(root,changed,c.read_ref,c.external_evidence),"LANE_SCOPE")
    source016=s.provenance.strict_json(c.read_ref(root,auth012["source_predecessor"]))
    source017_drift={path:source016["current_sources"][path]
                     for path in auth012["changed_source_paths"]}
    source017_ref={"path":auth012["source_successor_path"],"sha256":"a"*64}
    source017_auth_doc_ref=s.FULL_CODE_SOURCE017_AUTH_SOURCE_DOCUMENT
    source017_proof={"predecessor":auth012["source_predecessor"],
                     "full_code_start_authorization":s.FULL_CODE_SOURCE017_AUTH,
                     "source_documents":[{"path":"E:/synthetic-source017-document.json","sha256":"e"*64}],
                     "authorization_source_document":source017_auth_doc_ref,
                     "current_sources":source016["current_sources"]}
    def source017_doc_reader(doc):
        return lambda ref:(s.provenance.canonical(doc) if ref==source017_auth_doc_ref
                           else c.external_evidence(ref))
    def source017_auth_doc_check(proof, doc):
        return s.verify_ordered_tool_documents(root,source017_ref,proof,source017_drift,
            source016["current_sources"],c.read_ref,source017_doc_reader(doc),False)
    old_auth_doc=s.provenance.strict_json(c.external_evidence({
        "path":"E:/SpaceSyndicateData/evidence/ae850e00e6a28132/finite-patch-batch-admission-20260927-001/source016-auth011-document-001.json",
        "sha256":"599395800206e3d0bf3a81008401b3c6338fdc3cec46d4ba0c9788d3cbb24d89"}))
    reject("full_code_start_017_missing_auth_write_document",
           lambda:source017_auth_doc_check({k:v for k,v in source017_proof.items()
                                             if k!="authorization_source_document"},old_auth_doc),
           "AUTH_WRITE_SCOPE")
    changed_proof=copy.deepcopy(source017_proof)
    changed_proof["authorization_source_document"]["sha256"]="0"*64
    reject("full_code_start_017_wrong_auth_document_ref_rejected",
           lambda:source017_auth_doc_check(changed_proof,old_auth_doc),"AUTH_WRITE_SCOPE")
    relabeled=copy.deepcopy(old_auth_doc)
    relabeled["sources"]=[{"path":s.FULL_CODE_SOURCE017_AUTH["path"],
                           "before_sha256":None,"sha256":s.FULL_CODE_SOURCE017_AUTH["sha256"]}]
    reject("full_code_start_017_relabelled_auth011_raw_write_rejected",
           lambda:source017_auth_doc_check(source017_proof,relabeled),"SOURCE_CHAIN_UNREVIEWED_MUTATION")
    changed=copy.deepcopy(relabeled);changed["sources"][0]["sha256"]="0"*64
    reject("full_code_start_017_wrong_auth_write_sha_rejected",
           lambda:source017_auth_doc_check(source017_proof,changed),"AUTH_WRITE_SCOPE")
    changed=copy.deepcopy(relabeled);changed["last_id"]+=1
    reject("full_code_start_017_incomplete_auth_write_interval_rejected",
           lambda:source017_auth_doc_check(source017_proof,changed),"AUTH_WRITE_INTERVAL")
    changed=copy.deepcopy(relabeled);changed["sources"][0]["path"]="future.json"
    reject("full_code_start_017_foreign_auth_write_path_rejected",
           lambda:source017_auth_doc_check(source017_proof,changed),"AUTH_WRITE_SCOPE")
    unordered_source017=copy.deepcopy(source016)
    unordered_source017["predecessor"]=auth012["source_predecessor"]
    unordered_source017["full_code_start_authorization"]=s.FULL_CODE_SOURCE017_AUTH
    unordered_source017["authorization_source_document"]=s.FULL_CODE_SOURCE017_AUTH_SOURCE_DOCUMENT
    unordered_source017["current_sources"]=dict(source016["current_sources"])
    for path in source017_drift:
        unordered_source017["current_sources"][path]="a"*64
    unordered_source017["source_transitions"]=[
        {"path":path,"chain":{"path":"E:/synthetic-source017-"+str(i)+".json","sha256":"e"*64}}
        for i,path in enumerate(sorted(source017_drift))]
    def unordered_source017_check(proof):
        def injected(project,ref):
            return s.provenance.canonical(proof) if ref==source017_ref else c.read_ref(project,ref)
        return s._verify_completion_proof(root,
            {"task_id":"V076_CURRENT_NEXT_CONTINUATION_VALIDATION_REPAIR",
             "completion":s.COMPLETION_ANCHOR},source017_drift,source017_ref,
            injected,c.external_evidence,check_live=False,
            inherited_sources=source016["current_sources"])
    for label,mutate in (
        ("missing",lambda q:q.pop("source_documents",None)),
        ("null",lambda q:q.__setitem__("source_documents",None)),
        ("empty",lambda q:q.__setitem__("source_documents",[])),
    ):
        changed=copy.deepcopy(unordered_source017);mutate(changed)
        reject("full_code_start_017_"+label+"_ordered_documents_rejected",
               lambda:unordered_source017_check(changed),"ORDERED_DOCUMENTS_REQUIRED")
    auth013_fixture=copy.deepcopy(auth012)
    auth013_fixture.update(
        preflight=s.PREFLIGHT018_CURRENT_PLAYABLE_STAGE,
        predecessor_authorization=s.FULL_CODE_SOURCE017_AUTH,
        source_predecessor=s.SOURCE017_CURRENT_CONTENT,
        source_successor_path="reports/reuse/full_convergence/generation10/continuity_source_successor_revalidation_018.json")
    preflight018_fixture={
        "predecessor":s.PREFLIGHT017_CURRENT_AUDIT,
        "inputs_before":auth013_fixture["native20_inputs"],
        "supplementary_inherited_checks":{
            "source_successor":auth013_fixture["preflight_source_predecessor"]}}
    def read_auth013_fixture(project,ref):
        if ref==s.FULL_CODE_SOURCE018_AUTH:
            return s.provenance.canonical(auth013_fixture)
        if ref==s.PREFLIGHT018_CURRENT_PLAYABLE_STAGE:
            return s.provenance.canonical(preflight018_fixture)
        return c.read_ref(project,ref)
    check("full_code_start_018_exact_finite_scope_fixture",
          s.verify_source018_authorization_contract(root,auth013_fixture,read_auth013_fixture)
          == preflight018_fixture)
    lane018={"preflight":s.PREFLIGHT018_CURRENT_PLAYABLE_STAGE,"full_code_start_revalidation":{
        "authorization":s.FULL_CODE_SOURCE018_AUTH,
        "boundary_successor":s.FULL_CODE_BOUNDARY_SUCCESSOR,
        "source_successor":{"path":auth013_fixture["source_successor_path"],"sha256":"a"*64}}}
    for label,mutate in (
        ("wrong_preflight_sha",lambda q:q.__setitem__("preflight",dict(q["preflight"],sha256="0"*64))),
        ("wrong_source_successor",lambda q:q["full_code_start_revalidation"].__setitem__("source_successor",{"path":"future.json","sha256":"a"*64})),
        ("auth012_reused",lambda q:q["full_code_start_revalidation"].__setitem__("authorization",s.FULL_CODE_SOURCE017_AUTH)),
        ("missing_boundary",lambda q:q["full_code_start_revalidation"].pop("boundary_successor")),
    ):
        changed=copy.deepcopy(lane018);mutate(changed)
        reject("full_code_start_018_"+label,
               lambda:s.verify_full_code_start_lane(root,changed,read_auth013_fixture,c.external_evidence),
               "LANE_SCOPE")
    source017=s.provenance.strict_json(c.read_ref(root,s.SOURCE017_CURRENT_CONTENT))
    source018_drift={path:source017["current_sources"][path]
                     for path in auth013_fixture["changed_source_paths"]}
    source018_ref={"path":auth013_fixture["source_successor_path"],"sha256":"a"*64}
    source018_proof={"predecessor":s.SOURCE017_CURRENT_CONTENT,
                     "full_code_start_authorization":s.FULL_CODE_SOURCE018_AUTH,
                     "source_documents":[{"path":"E:/synthetic-source018-document.json","sha256":"e"*64}],
                     "authorization_source_document":s.FULL_CODE_SOURCE018_AUTH_SOURCE_DOCUMENT,
                     "current_sources":source017["current_sources"]}
    def source018_auth_doc_check(proof,doc):
        reader=lambda ref:(s.provenance.canonical(doc)
                           if ref==s.FULL_CODE_SOURCE018_AUTH_SOURCE_DOCUMENT
                           else c.external_evidence(ref))
        return s.verify_ordered_tool_documents(root,source018_ref,proof,source018_drift,
            source017["current_sources"],read_auth013_fixture,reader,False)
    reject("full_code_start_018_missing_auth_write_document",
           lambda:source018_auth_doc_check({k:v for k,v in source018_proof.items()
                                           if k!="authorization_source_document"},old_auth_doc),
           "AUTH_WRITE_SCOPE")
    changed_proof=copy.deepcopy(source018_proof)
    changed_proof["authorization_source_document"]["sha256"]="0"*64
    reject("full_code_start_018_wrong_auth_document_ref_rejected",
           lambda:source018_auth_doc_check(changed_proof,old_auth_doc),"AUTH_WRITE_SCOPE")
    relabeled018=copy.deepcopy(old_auth_doc)
    relabeled018["sources"]=[{"path":s.FULL_CODE_SOURCE018_AUTH["path"],
                              "before_sha256":None,"sha256":s.FULL_CODE_SOURCE018_AUTH["sha256"]}]
    def relabelled_auth011_rejected():
        # A valid synthetic pin reaches the raw operation check before auth013 exists.
        valid_ref=dict(s.FULL_CODE_SOURCE018_AUTH,sha256="a"*64)
        proof=copy.deepcopy(source018_proof)
        proof["full_code_start_authorization"]=valid_ref
        document=copy.deepcopy(relabeled018)
        document["sources"][0]["sha256"]=valid_ref["sha256"]
        with mock.patch.object(s,"FULL_CODE_SOURCE018_AUTH",valid_ref):
            return source018_auth_doc_check(proof,document)
    reject("full_code_start_018_relabelled_auth011_raw_write_rejected",
           relabelled_auth011_rejected,"SOURCE_CHAIN_UNREVIEWED_MUTATION")
    wrong_sha=copy.deepcopy(relabeled018);wrong_sha["sources"][0]["sha256"]="0"*64
    reject("full_code_start_018_wrong_auth_write_sha_rejected",
           lambda:source018_auth_doc_check(source018_proof,wrong_sha),"AUTH_WRITE_SCOPE")
    incomplete=copy.deepcopy(relabeled018)
    incomplete["first_id"]=9511;incomplete["last_id"]=9513
    reject("full_code_start_018_incomplete_auth_write_interval_rejected",
           lambda:source018_auth_doc_check(source018_proof,incomplete),"AUTH_WRITE_INTERVAL")
    wrong_path=copy.deepcopy(relabeled018);wrong_path["sources"][0]["path"]="future.json"
    reject("full_code_start_018_foreign_auth_write_path_rejected",
           lambda:source018_auth_doc_check(source018_proof,wrong_path),"AUTH_WRITE_SCOPE")
    for label,mutate in (
        ("wrong_preflight",lambda q:q.__setitem__("preflight",s.PREFLIGHT017_CURRENT_AUDIT)),
        ("wrong_predecessor_authorization",lambda q:q.__setitem__("predecessor_authorization",s.FULL_CODE_SOURCE016_FINAL_AUTH)),
        ("wrong_source_predecessor",lambda q:q.__setitem__("source_predecessor",auth012["source_predecessor"])),
        ("missing_changed_path",lambda q:q.__setitem__("changed_source_paths",q["changed_source_paths"][:-1])),
        ("duplicate_changed_path",lambda q:q.__setitem__("changed_source_paths",q["changed_source_paths"][:-1]+[q["changed_source_paths"][0]])),
        ("extra_changed_path",lambda q:q["changed_source_paths"].append("tools/v076/v076_full_code_mcp_provenance.py")),
        ("missing_source_path",lambda q:q.__setitem__("source_paths",q["source_paths"][:-1])),
        ("duplicate_source_path",lambda q:q.__setitem__("source_paths",q["source_paths"][:-1]+[q["source_paths"][0]])),
        ("extra_source_path",lambda q:q["source_paths"].append("future.py")),
        ("wrong_native20_inputs",lambda q:q.__setitem__("native20_inputs",dict(q["native20_inputs"],sha256="0"*64))),
        ("wrong_preflight_source_predecessor",lambda q:q.__setitem__("preflight_source_predecessor",s.SOURCE017_CURRENT_CONTENT)),
    ):
        changed_auth=copy.deepcopy(auth013_fixture);mutate(changed_auth)
        def bad_reader(project,ref):
            return (s.provenance.canonical(changed_auth) if ref==s.FULL_CODE_SOURCE018_AUTH
                    else read_auth013_fixture(project,ref))
        reject("full_code_start_018_"+label+"_rejected",
               lambda:s.verify_ordered_tool_documents(root,source018_ref,source018_proof,
                   source018_drift,source017["current_sources"],bad_reader,c.external_evidence,False),
               "ORDERED_DOCUMENT_SCOPE" if label=="wrong_source_predecessor" else "FINITE_SCOPE")
    for label,mutate in (
        ("wrong_preflight_parent",lambda q:q.__setitem__("predecessor",s.DELTA_ANCHOR)),
        ("wrong_preflight_input",lambda q:q.__setitem__("inputs_before",dict(q["inputs_before"],sha256="0"*64))),
        ("wrong_preflight_source",lambda q:q["supplementary_inherited_checks"].__setitem__("source_successor",s.SOURCE017_CURRENT_CONTENT)),
    ):
        changed_preflight=copy.deepcopy(preflight018_fixture);mutate(changed_preflight)
        def bad_preflight_reader(project,ref):
            return (s.provenance.canonical(changed_preflight)
                    if ref==s.PREFLIGHT018_CURRENT_PLAYABLE_STAGE
                    else read_auth013_fixture(project,ref))
        reject("full_code_start_018_"+label+"_rejected",
               lambda:s.verify_source018_authorization_contract(root,auth013_fixture,
                   bad_preflight_reader),"FINITE_SCOPE")
    unordered_source018=copy.deepcopy(source017)
    unordered_source018["predecessor"]=s.SOURCE017_CURRENT_CONTENT
    unordered_source018["full_code_start_authorization"]=s.FULL_CODE_SOURCE018_AUTH
    unordered_source018["authorization_source_document"]=s.FULL_CODE_SOURCE018_AUTH_SOURCE_DOCUMENT
    unordered_source018["current_sources"]=dict(source017["current_sources"])
    for path in source018_drift:
        unordered_source018["current_sources"][path]="a"*64
    unordered_source018["source_transitions"]=[
        {"path":path,"chain":{"path":"E:/synthetic-source018-"+str(i)+".json","sha256":"e"*64}}
        for i,path in enumerate(sorted(source018_drift))]
    def unordered_source018_check(proof):
        def injected(project,ref):
            return s.provenance.canonical(proof) if ref==source018_ref else read_auth013_fixture(project,ref)
        return s._verify_completion_proof(root,
            {"task_id":"V076_CURRENT_NEXT_CONTINUATION_VALIDATION_REPAIR",
             "completion":s.COMPLETION_ANCHOR},source018_drift,source018_ref,
            injected,c.external_evidence,check_live=False,
            inherited_sources=source017["current_sources"])
    for label,mutate in (
        ("missing",lambda q:q.pop("source_documents",None)),
        ("null",lambda q:q.__setitem__("source_documents",None)),
        ("empty",lambda q:q.__setitem__("source_documents",[])),
    ):
        changed=copy.deepcopy(unordered_source018);mutate(changed)
        reject("full_code_start_018_"+label+"_ordered_documents_rejected",
               lambda:unordered_source018_check(changed),"ORDERED_DOCUMENTS_REQUIRED")
    auth014=s.full_code_start_authorization(root,c.read_ref,s.FULL_CODE_SOURCE019_AUTH)
    preflight019=s.verify_source019_authorization_contract(root,auth014,c.read_ref)
    check("full_code_start_019_actual_authorization_and_preflight",
          auth014["preflight"]==s.PREFLIGHT019_CURRENT_DECK_FEEDBACK
          and preflight019["predecessor"]==s.PREFLIGHT018_CURRENT_PLAYABLE_STAGE
          and auth014["source_predecessor"]==s.SOURCE018_CURRENT_CONTENT)
    source018=s.provenance.strict_json(c.read_ref(root,s.SOURCE018_CURRENT_CONTENT))
    source019_drift={path:source018["current_sources"][path]
                     for path in auth014["changed_source_paths"]}
    source019_ref={"path":auth014["source_successor_path"],"sha256":"a"*64}
    source019_proof={"predecessor":s.SOURCE018_CURRENT_CONTENT,
                     "full_code_start_authorization":s.FULL_CODE_SOURCE019_AUTH,
                     "source_documents":[{"path":"E:/synthetic-source019-document.json","sha256":"e"*64}],
                     "authorization_source_document":s.FULL_CODE_SOURCE019_AUTH_SOURCE_DOCUMENT,
                     "current_sources":source018["current_sources"]}
    for label,mutate in (
        ("wrong_preflight",lambda q:q.__setitem__("preflight",s.PREFLIGHT018_CURRENT_PLAYABLE_STAGE)),
        ("wrong_parent_authorization",lambda q:q.__setitem__("predecessor_authorization",s.FULL_CODE_SOURCE017_AUTH)),
        ("wrong_source_predecessor",lambda q:q.__setitem__("source_predecessor",s.SOURCE017_CURRENT_CONTENT)),
        ("missing_changed_path",lambda q:q.__setitem__("changed_source_paths",q["changed_source_paths"][:-1])),
        ("duplicate_changed_path",lambda q:q.__setitem__("changed_source_paths",q["changed_source_paths"][:-1]+[q["changed_source_paths"][0]])),
        ("extra_changed_path",lambda q:q["changed_source_paths"].append("tools/v076/v076_full_code_mcp_provenance.py")),
        ("missing_source_path",lambda q:q.__setitem__("source_paths",q["source_paths"][:-1])),
        ("duplicate_source_path",lambda q:q.__setitem__("source_paths",q["source_paths"][:-1]+[q["source_paths"][0]])),
        ("extra_source_path",lambda q:q["source_paths"].append("future.py")),
        ("wrong_native20_inputs",lambda q:q.__setitem__("native20_inputs",dict(q["native20_inputs"],sha256="0"*64))),
        ("wrong_inherited_source",lambda q:q.__setitem__("preflight_source_predecessor",s.SOURCE018_CURRENT_CONTENT)),
    ):
        changed_auth=copy.deepcopy(auth014);mutate(changed_auth)
        def changed_auth_reader(project,ref):
            return (s.provenance.canonical(changed_auth) if ref==s.FULL_CODE_SOURCE019_AUTH
                    else c.read_ref(project,ref))
        reject("full_code_start_019_"+label+"_rejected",
               lambda:s.verify_source019_authorization_contract(root,changed_auth,changed_auth_reader),
               "FINITE_SCOPE")
    for label,mutate in (
        ("wrong_preflight_parent",lambda q:q.__setitem__("predecessor",s.PREFLIGHT017_CURRENT_AUDIT)),
        ("wrong_preflight_input",lambda q:q.__setitem__("inputs_before",dict(q["inputs_before"],sha256="0"*64))),
        ("wrong_preflight_source",lambda q:q["supplementary_inherited_checks"].__setitem__("source_successor",s.SOURCE018_CURRENT_CONTENT)),
    ):
        changed_preflight=copy.deepcopy(preflight019);mutate(changed_preflight)
        def changed_preflight_reader(project,ref):
            return (s.provenance.canonical(changed_preflight)
                    if ref==s.PREFLIGHT019_CURRENT_DECK_FEEDBACK else c.read_ref(project,ref))
        reject("full_code_start_019_"+label+"_rejected",
               lambda:s.verify_source019_authorization_contract(root,auth014,changed_preflight_reader),
               "FINITE_SCOPE")
    lane019={"preflight":s.PREFLIGHT019_CURRENT_DECK_FEEDBACK,"full_code_start_revalidation":{
        "authorization":s.FULL_CODE_SOURCE019_AUTH,
        "boundary_successor":s.FULL_CODE_BOUNDARY_SUCCESSOR,
        "source_successor":source019_ref}}
    for label,mutate in (
        ("old_grant_new_leaf",lambda q:q["full_code_start_revalidation"].__setitem__("authorization",s.FULL_CODE_SOURCE018_AUTH)),
        ("old_preflight_new_grant",lambda q:q.__setitem__("preflight",s.PREFLIGHT018_CURRENT_PLAYABLE_STAGE)),
        ("wrong_leaf_path",lambda q:q["full_code_start_revalidation"].__setitem__("source_successor",{"path":"future.json","sha256":"a"*64})),
    ):
        changed=copy.deepcopy(lane019);mutate(changed)
        reject("full_code_start_019_"+label+"_rejected",
               lambda:s.verify_full_code_start_lane(root,changed,c.read_ref,c.external_evidence),
               "LANE_SCOPE")
    unordered_source019=copy.deepcopy(source018)
    unordered_source019["predecessor"]=s.SOURCE018_CURRENT_CONTENT
    unordered_source019["full_code_start_authorization"]=s.FULL_CODE_SOURCE019_AUTH
    unordered_source019["authorization_source_document"]=s.FULL_CODE_SOURCE019_AUTH_SOURCE_DOCUMENT
    unordered_source019["current_sources"]=dict(source018["current_sources"])
    for path in source019_drift:
        unordered_source019["current_sources"][path]="a"*64
    unordered_source019["source_transitions"]=[
        {"path":path,"chain":{"path":"E:/synthetic-source019-"+str(i)+".json","sha256":"e"*64}}
        for i,path in enumerate(sorted(source019_drift))]
    def unordered_source019_check(proof):
        def injected(project,ref):
            return s.provenance.canonical(proof) if ref==source019_ref else c.read_ref(project,ref)
        return s._verify_completion_proof(root,
            {"task_id":"V076_CURRENT_NEXT_CONTINUATION_VALIDATION_REPAIR",
             "completion":s.COMPLETION_ANCHOR},source019_drift,source019_ref,
            injected,c.external_evidence,check_live=False,
            inherited_sources=source018["current_sources"])
    for label,mutate in (
        ("missing",lambda q:q.pop("source_documents",None)),
        ("null",lambda q:q.__setitem__("source_documents",None)),
        ("empty",lambda q:q.__setitem__("source_documents",[])),
    ):
        changed=copy.deepcopy(unordered_source019);mutate(changed)
        reject("full_code_start_019_"+label+"_ordered_documents_rejected",
               lambda:unordered_source019_check(changed),"ORDERED_DOCUMENTS_REQUIRED")
    # Design fixture only. Real auth015, raw MCP records and review must be
    # created and hash-pinned before this branch can be admitted live.
    auth015_fixture=copy.deepcopy(auth014)
    auth015_fixture["predecessor_authorization"]=s.FULL_CODE_SOURCE019_AUTH
    auth015_fixture["source_predecessor"]=s.SOURCE019_CURRENT_CONTENT
    auth015_fixture["changed_source_paths"]=sorted(s.SOURCE020_CHANGED_PATHS)
    auth015_fixture["source_successor_path"]=(
        "reports/reuse/full_convergence/generation10/continuity_source_successor_revalidation_020.json")
    check("full_code_start_020_synthetic_exact_finite_scope",
          s.verify_source020_authorization_contract(root,auth015_fixture,c.read_ref)==preflight019)
    for label,mutate in (
        ("old_grant",lambda q:q.__setitem__("predecessor_authorization",s.FULL_CODE_SOURCE018_AUTH)),
        ("old_leaf",lambda q:q.__setitem__("source_predecessor",s.SOURCE018_CURRENT_CONTENT)),
        ("wrong_preflight",lambda q:q.__setitem__("preflight",s.PREFLIGHT018_CURRENT_PLAYABLE_STAGE)),
        ("missing_changed_path",lambda q:q.__setitem__("changed_source_paths",q["changed_source_paths"][:-1])),
        ("duplicate_changed_path",lambda q:q.__setitem__("changed_source_paths",q["changed_source_paths"][:-1]+q["changed_source_paths"][:1])),
        ("extra_changed_path",lambda q:q["changed_source_paths"].append("tools/product_continuity/current_work_continuation.py")),
        ("missing_source_path",lambda q:q.__setitem__("source_paths",q["source_paths"][:-1])),
        ("wrong_leaf_path",lambda q:q.__setitem__("source_successor_path","future.json")),
        ("wrong_native20_inputs",lambda q:q.__setitem__("native20_inputs",dict(q["native20_inputs"],sha256="0"*64))),
    ):
        changed_auth=copy.deepcopy(auth015_fixture);mutate(changed_auth)
        reject("full_code_start_020_"+label+"_rejected",
               lambda:s.verify_source020_authorization_contract(root,changed_auth,c.read_ref),
               "FINITE_SCOPE")
    source019=s.provenance.strict_json(c.read_ref(root,s.SOURCE019_CURRENT_CONTENT))
    source020_drift={path:source019["current_sources"][path]
                     for path in s.SOURCE020_CHANGED_PATHS}
    source020_ref={"path":auth015_fixture["source_successor_path"],"sha256":"a"*64}
    source020_proof=copy.deepcopy(source019)
    source020_proof["predecessor"]=s.SOURCE019_CURRENT_CONTENT
    source020_proof["full_code_start_authorization"]=s.FULL_CODE_SOURCE020_AUTH
    source020_proof["current_sources"]=dict(source019["current_sources"])
    for path in source020_drift:
        source020_proof["current_sources"][path]="a"*64
    source020_proof["source_transitions"]=[
        {"path":path,"chain":{"path":"E:/synthetic-source020-"+str(i)+".json","sha256":"e"*64}}
        for i,path in enumerate(sorted(source020_drift))]
    def unordered_source020_check(proof):
        def injected(project,ref):
            return s.provenance.canonical(proof) if ref==source020_ref else c.read_ref(project,ref)
        return s._verify_completion_proof(root,
            {"task_id":"V076_CURRENT_NEXT_CONTINUATION_VALIDATION_REPAIR",
             "completion":s.COMPLETION_ANCHOR},source020_drift,source020_ref,
            injected,c.external_evidence,check_live=False,
            inherited_sources=source019["current_sources"])
    for label,mutate in (
        ("missing",lambda q:q.pop("source_documents",None)),
        ("null",lambda q:q.__setitem__("source_documents",None)),
        ("empty",lambda q:q.__setitem__("source_documents",[])),
    ):
        changed=copy.deepcopy(source020_proof);mutate(changed)
        reject("full_code_start_020_"+label+"_ordered_documents_rejected",
               lambda:unordered_source020_check(changed),"ORDERED_DOCUMENTS_REQUIRED")
    reject("boundary_wrong_task_rejected",lambda:s.verify_boundary_successor(root,
        {"task_id":"V076_CURRENT_NEXT_CONTINUATION_VALIDATION_REPAIR","completion":fa["boundary_completion_anchor"]},
        {},{"path":fa["boundary_successor_path"]},c.read_ref,c.external_evidence),"TASK_ANCHOR")
    reject("boundary_future_proof_rejected",lambda:s.verify_boundary_successor(root,
        {"task_id":fa["boundary_task_id"],"completion":fa["boundary_completion_anchor"]},
        {},{"path":"future.json"},c.read_ref,c.external_evidence),"TASK_ANCHOR")

    # Actual retained source documents are consumed as data; no fixture write receipts.
    eroot = Path("E:/SpaceSyndicateData/evidence/commercial-long-goal-20260908-001")
    docrefs = []
    for name in ("tool-source-document-003.json", "tool-source-document-004.json"):
        p=eroot/name
        docrefs.append({"path":p.as_posix(),"sha256":s.provenance.sha(p.read_bytes())})
    inherited=json.loads(c.read_ref(root,fa["source_predecessor"]))["current_sources"]
    current=dict(inherited)
    for docref in docrefs:
        for spec in json.loads(c.external_evidence(docref))["sources"]:
            current[spec["path"]]=spec["sha256"]
    changed={p:h for p,h in inherited.items() if current[p]!=h}
    ordered={"predecessor":fa["source_predecessor"],"full_code_start_authorization":s.FULL_CODE_START_AUTH,
             "current_sources":current,"source_documents":docrefs,
             "source_transitions":[{"path":p,"documents":docrefs} for p in sorted(changed)]}
    bound=s.verify_ordered_tool_documents(root,fref,ordered,changed,inherited,c.read_ref,c.external_evidence,False)
    check("ordered_actual_documents_chain",bound[1]=={p:current[p] for p in changed})
    for label, mutate, code in (
        ("missing",lambda x:x["source_documents"].pop(0),"GAP"),
        ("reordered",lambda x:x["source_documents"].reverse(),"GAP"),
        ("duplicate",lambda x:x["source_documents"].append(x["source_documents"][0]),"IDENTITY"),
        ("wrong_final",lambda x:x["current_sources"].__setitem__(next(iter(changed)),"0"*64),"COVERAGE"),
        ("missing_transition",lambda x:x["source_transitions"].pop(),"TRANSITION_COVERAGE"),
        ("old_grant",lambda x:x.__setitem__("full_code_start_authorization",s.CODEX_ADMISSION_AUTH),"SCOPE"),
    ):
        bad=copy.deepcopy(ordered);mutate(bad)
        reject("ordered_reject_"+label,lambda:s.verify_ordered_tool_documents(root,fref,bad,changed,inherited,
            c.read_ref,c.external_evidence,False),code)
    reject("ordered_future_proof",lambda:s.verify_ordered_tool_documents(root,{"path":"future.json"},ordered,
        changed,inherited,c.read_ref,c.external_evidence,False),"SCOPE")

    # First-DONE contract fixtures use real source documents, never fabricated RPC pairs.
    boundary_template=json.loads((eroot/"boundary-successor-review-candidate-002.json").read_text())
    review_ref={"path":"fixture-review.json","sha256":"8"*64}
    boundary_template["independent_direct_review"]=review_ref
    reviewed={"status":"PASS_SCOPED_SOURCE_BOUNDARY_REVALIDATION","authorization":s.FULL_CODE_START_AUTH,
        "reviewer":fa["reviewer"],"reviewer_thread_id":fa["reviewer_thread_id"],
        "source_sha256":boundary_template["current_sources"],"main_resource_roles":fa["main_resource_roles"],
        "findings_checked":["fixture only"],"unresolved_blockers":[]}
    boundary_task={"task_id":fa["boundary_task_id"],"completion":fa["boundary_completion_anchor"]}
    boundary_ref={"path":fa["boundary_successor_path"],"sha256":"7"*64}
    boundary_drift=json.loads(c.read_ref(root,fa["boundary_completion_anchor"]))["source_sha256"]
    def boundary_consume(value, review_value=reviewed, focused=None):
        def read_local(project,r):
            return s.provenance.canonical(value) if r==boundary_ref else c.read_ref(project,r)
        def read_evidence(r):
            if r==review_ref:
                return s.provenance.canonical(review_value)
            if focused is not None and r==value["focused_check"]:
                return s.provenance.canonical(focused)
            return c.external_evidence(r)
        return s.verify_boundary_successor(root,boundary_task,boundary_drift,boundary_ref,read_local,read_evidence)
    check("boundary_fixture_valid_contract",boundary_consume(boundary_template)==boundary_template["current_sources"])
    for label, mutate, token in (
        ("asset_promotion",lambda p:p.__setitem__("asset_release_complete",True),"IDENTITY"),
        ("missing_asset_flag",lambda p:p.pop("asset_release_complete"),"IDENTITY"),
        ("source_omitted",lambda p:p["current_sources"].pop(next(iter(p["current_sources"]))),"IDENTITY"),
        ("ordered_chain_gap",lambda p:p["source_documents"].reverse(),"CHAIN_GAP"),
    ):
        bad=copy.deepcopy(boundary_template);mutate(bad)
        reject("boundary_reject_"+label,lambda:boundary_consume(bad),token)
    bad_review=copy.deepcopy(reviewed);bad_review["findings_checked"]=[]
    reject("boundary_empty_review",lambda:boundary_consume(boundary_template,bad_review),"INDEPENDENT_REVIEW")
    focused=json.loads(c.external_evidence(boundary_template["focused_check"]))
    for label, mutate in (
        ("boolean_failure_count",lambda p:p.__setitem__("failure_count",False)),
        ("incorrect_total",lambda p:p.__setitem__("case_count",39)),
        ("missing_total",lambda p:p.pop("case_count")),
    ):
        bad=copy.deepcopy(focused);report=json.loads(bad["stdout"]);mutate(report);bad["stdout"]=json.dumps(report)
        reject("boundary_reject_"+label,lambda:boundary_consume(boundary_template,reviewed,bad),"FOCUSED_CHECK")
    reject("development_lane_unknown_key",lambda:c.apply_development_lane(root,{"development_lane":{
        "authorization":c.LAYERED_AUTH_REF,"preflight":fa["preflight"],"task_id":c.DEVELOPMENT_TASK,
        "registered_preflights":[],"unknown":{}}},{}),"SCHEMA")
    reject("development_lane_null_revalidation",lambda:c.apply_development_lane(root,{"development_lane":{
        "authorization":c.LAYERED_AUTH_REF,"preflight":fa["preflight"],"task_id":c.DEVELOPMENT_TASK,
        "registered_preflights":[],"full_code_start_revalidation":None}},{}),"SCHEMA")

    # One finite 010 -> 011 continuation; old 009 -> 010 remains independently pinned.
    fb = s.full_code_start_authorization(root, c.read_ref, s.FULL_CODE_NEGATIVE_LAYER_AUTH)
    check("layer2_preserves_original_preflight", fb["preflight"] == fa["preflight"])
    check("layer2_preserves_source009_preflight_leaf", fb["preflight_source_predecessor"] == fa["source_predecessor"])
    check("layer2_direct_parent_is_pinned_source010", fb["source_predecessor"]["path"] == fa["source_successor_path"]
          and fb["source_predecessor"]["sha256"] == c.digest(c.read_ref(root, fb["source_predecessor"])))
    check("layer2_same_six_paths_and_native_inputs", fb["source_paths"] == fa["source_paths"] and fb["native20_inputs"] == fa["native20_inputs"])
    reject("layer2_unknown_authorization",lambda:s.full_code_start_authorization(root,c.read_ref,{"path":"future.json","sha256":"f"*64}),"AUTHORIZATION")
    reject("layer2_altered_authorization_pin",lambda:s.full_code_start_authorization(root,c.read_ref,dict(s.FULL_CODE_NEGATIVE_LAYER_AUTH,sha256="f"*64)),"AUTHORIZATION")
    rp2={"path":fb["source_successor_path"]}
    p2={"predecessor":fb["source_predecessor"],"full_code_start_authorization":s.FULL_CODE_NEGATIVE_LAYER_AUTH,
        "current_sources":{p:"a"*64 for p in fb["source_paths"]}}
    r2={"full_code_start_authorization":s.FULL_CODE_NEGATIVE_LAYER_AUTH,"reviewer":fb["reviewer"],"reviewer_thread_id":fb["reviewer_thread_id"]}
    check("layer2_exact_review_pair",s.current_source_reviewer_authorized(root,rp2,p2,r2,c.read_ref))
    for name, path, proof, review in (
        ("old_grant_new_path",rp2,p2,dict(r2,full_code_start_authorization=s.FULL_CODE_START_AUTH)),
        ("new_grant_old_path",fref,fp,r2),
        ("future_path",{"path":"future.json"},p2,r2),
        ("missing_proof_grant",rp2,{k:v for k,v in p2.items() if k!="full_code_start_authorization"},r2),
        ("wrong_direct_parent",rp2,dict(p2,predecessor=fa["source_predecessor"]),r2),
        ("foreign_reviewer",rp2,p2,dict(r2,reviewer="/root/foreign")),
        ("foreign_thread",rp2,p2,dict(r2,reviewer_thread_id="foreign")),
        ("expanded_source_set",rp2,dict(p2,current_sources=dict(p2["current_sources"],unlisted="f"*64)),r2),
    ):
        check("layer2_reject_"+name,not s.current_source_reviewer_authorized(root,path,proof,review,c.read_ref))
    lane2={"preflight":fb["preflight"],"full_code_start_revalidation":{
        "authorization":s.FULL_CODE_NEGATIVE_LAYER_AUTH,"boundary_successor":s.FULL_CODE_BOUNDARY_SUCCESSOR,
        "source_successor":{"path":fb["source_successor_path"],"sha256":"a"*64}}}
    for name, mutate in (
        ("old_grant_new_leaf",lambda q:q["full_code_start_revalidation"].__setitem__("authorization",s.FULL_CODE_START_AUTH)),
        ("new_grant_old_leaf",lambda q:q["full_code_start_revalidation"].__setitem__("source_successor",fb["source_predecessor"])),
        ("altered_preflight",lambda q:q.__setitem__("preflight",dict(fb["preflight"],sha256="f"*64))),
        ("wrong_boundary_hash",lambda q:q["full_code_start_revalidation"].__setitem__("boundary_successor",dict(s.FULL_CODE_BOUNDARY_SUCCESSOR,sha256="f"*64))),
        ("wrong_boundary_path",lambda q:q["full_code_start_revalidation"].__setitem__("boundary_successor",{"path":"future.json","sha256":"f"*64})),
        ("extra_field",lambda q:q["full_code_start_revalidation"].__setitem__("approve_future",True)),
    ):
        q=copy.deepcopy(lane2);mutate(q)
        reject("layer2_lane_"+name,lambda:s.verify_full_code_start_lane(root,q,c.read_ref,c.external_evidence),"SCOPE")
    ordered2=dict(p2,source_documents=[])
    reject("layer2_no_documents",lambda:s.verify_ordered_tool_documents(root,rp2,ordered2,{}, {},c.read_ref,c.external_evidence,False),"DOCUMENT_IDENTITY")
    for name, path, proof in (
        ("skipped_source010",rp2,dict(ordered2,predecessor=fa["source_predecessor"])),
        ("source010_hash_drift",rp2,dict(ordered2,predecessor=dict(fb["source_predecessor"],sha256="f"*64))),
        ("old_grant_new_path",rp2,dict(ordered2,full_code_start_authorization=s.FULL_CODE_START_AUTH)),
        ("new_grant_old_path",fref,ordered2),
        ("future_path",{"path":"future.json"},ordered2),
    ):
        reject("layer2_ordered_"+name,lambda:s.verify_ordered_tool_documents(root,path,proof,{}, {},c.read_ref,c.external_evidence,False),"SCOPE")


    # The positive is the real pinned root fetch, never a synthetic MCP receipt.
    fc = s.full_code_start_authorization(root, c.read_ref, s.FULL_CODE_ROOT_METADATA_AUTH)
    scope3 = fc["retained_root_metadata"]
    doc3 = {k: copy.deepcopy(scope3[k]) for k in ("format", "index", "first_id", "last_id", "sources")}
    doc3.update(authorization=s.FULL_CODE_ROOT_METADATA_AUTH, historical_full_code_mcp_status="FAIL_UNPROVEN")
    old3 = {k:v for k,v in doc3.items() if k not in {"format", "authorization"}}
    reject("root3844_original_unprofiled_still_rejected",
           lambda:s.verify_source_document(root,old3,c.external_evidence), "SOURCE_CHAIN_TRANSPORT_METADATA_CONFLICT")
    result3 = s.verify_source_document(root,doc3,c.external_evidence)
    check("root3844_actual_finite_chain_only",
          result3["status"] == "INDEXED_CURRENT_CONTENT_CHAINS_VERIFIED_NOT_HISTORICAL_PROVENANCE"
          and set(result3["sources"]) == {"docs/development_log.md"})
    for name, mutate, token in (
        ("unknown_format",lambda d:d.__setitem__("format","ROOT_ANY"),"UNSUPPORTED_FORMAT"),
        ("old_grant",lambda d:d.__setitem__("authorization",s.FULL_CODE_NEGATIVE_LAYER_AUTH),"FINITE_SCOPE"),
        ("missing_grant",lambda d:d.pop("authorization"),"FINITE_SCOPE"),
        ("foreign_index",lambda d:d["index"].__setitem__("sha256","f"*64),"FINITE_SCOPE"),
        ("changed_interval",lambda d:d.__setitem__("first_id",3904),"FINITE_SCOPE"),
        ("neighbor_record",lambda d:d.__setitem__("last_id",3908),"FINITE_SCOPE"),
        ("foreign_path",lambda d:d["sources"][0].__setitem__("path","assets/unlisted.png"),"FINITE_SCOPE"),
        ("wrong_preimage",lambda d:d["sources"][0].__setitem__("before_sha256","f"*64),"FINITE_SCOPE"),
        ("wrong_current_hash",lambda d:d["sources"][0].__setitem__("sha256","f"*64),"FINITE_SCOPE"),
        ("extra_source",lambda d:d["sources"].append(copy.deepcopy(d["sources"][0])),"FINITE_SCOPE"),
        ("legacy_mix",lambda d:d.__setitem__("legacy_trace",s.LEGACY_TRACE),"FINITE_SCOPE"),
        ("operation_mix",lambda d:d.__setitem__("operation_profile","ANY"),"FINITE_SCOPE"),
        ("derivation_mix",lambda d:d.__setitem__("derived_assets",{}),"FINITE_SCOPE"),
        ("global_promotion",lambda d:d.__setitem__("historical_full_code_mcp_status","PASS"),"HISTORICAL_PROMOTION"),
    ):
        q=copy.deepcopy(doc3);mutate(q)
        reject("root3844_document_"+name,lambda:s.verify_source_document(root,q,c.external_evidence),token)
    ix3=json.loads(c.external_evidence(scope3["index"]))
    for name, mutate in (
        ("missing_first",lambda q:q["records"].pop(0)),
        ("missing_middle",lambda q:q["records"].pop(30)),
        ("reordered",lambda q:q["records"].reverse()),
        ("duplicate",lambda q:q["records"].append(copy.deepcopy(q["records"][0]))),
        ("substituted_3845",lambda q:q["records"].__setitem__(0,copy.deepcopy(q["records"][1]))),
        ("root_raw_pin",lambda q:q["records"][0]["request"].__setitem__("sha256","f"*64)),
    ):
        changed=copy.deepcopy(ix3);mutate(changed)
        def altered_index(ref, changed=changed):
            return s.provenance.canonical(changed) if ref==scope3["index"] else c.external_evidence(ref)
        reject("root3844_index_"+name,lambda:s.verify_source_document(root,doc3,altered_index),"COMPLETE_INDEX")
    row3=ix3["records"][0]
    meta3=json.loads(c.external_evidence(row3["metadata"]))
    # These injected fixtures test semantics inside the already pinned branch.
    for name, mutate, token in (
        ("false_http",lambda m:m.__setitem__("http_status",False),"METADATA_CONFLICT"),
        ("string_http",lambda m:m.__setitem__("http_status","200"),"METADATA_CONFLICT"),
        ("failed_http",lambda m:m.__setitem__("http_status",500),"METADATA_CONFLICT"),
        ("wrong_response_hash",lambda m:m.__setitem__("response_sha256","f"*64),"METADATA_CONFLICT"),
        ("wrong_request_hash",lambda m:m.__setitem__("request_sha256","f"*64),"METADATA_CONFLICT"),
        ("response_length",lambda m:m.__setitem__("response_bytes",0),"METADATA_CONFLICT"),
        ("boolean_length",lambda m:m.__setitem__("response_bytes",True),"METADATA_CONFLICT"),
        ("wrong_id",lambda m:m.__setitem__("id",3845),"METADATA_CONFLICT"),
        ("method",lambda m:m.__setitem__("method","initialize"),"METADATA_CONFLICT"),
        ("write_tool",lambda m:m.__setitem__("tool","write_file"),"METADATA_CONFLICT"),
        ("foreign_root",lambda m:m.__setitem__("project_root","D:/other"),"METADATA_CONFLICT"),
        ("fake_mcp_path",lambda m:m.__setitem__("endpoint","http://127.0.0.1:23207/mcp"),"METADATA_CONFLICT"),
        ("wrong_host",lambda m:m.__setitem__("endpoint","http://localhost:23207/"),"METADATA_CONFLICT"),
        ("wrong_port",lambda m:m.__setitem__("endpoint","http://127.0.0.1:23208/"),"METADATA_CONFLICT"),
        ("wrong_scheme",lambda m:m.__setitem__("endpoint","https://127.0.0.1:23207/"),"METADATA_CONFLICT"),
        ("alias_field",lambda m:m.__setitem__("started_utc",m["started_at_utc"]),"METADATA_CONFLICT"),
        ("missing_time",lambda m:m.pop("started_at_utc"),"METADATA_CONFLICT"),
        ("nonstring_time",lambda m:m.__setitem__("started_at_utc",None),"METADATA_TIME"),
        ("malformed_time",lambda m:m.__setitem__("started_at_utc","2026-99-99T07:40:13.016Z"),"METADATA_TIME"),
        ("reversed_time",lambda m:m.__setitem__("started_at_utc","2026-09-08T07:40:14.016Z"),"METADATA_TIME"),
    ):
        changed=copy.deepcopy(meta3);mutate(changed)
        def altered_metadata(ref, changed=changed):
            return s.provenance.canonical(changed) if ref==row3["metadata"] else c.external_evidence(ref)
        reject("root3844_metadata_"+name,lambda:s.verify_retained_root_metadata(root,row3,altered_metadata),token)
    for name,key in (("request_drift","request"),("response_drift","response"),("metadata_drift","metadata")):
        q=copy.deepcopy(row3);q[key]["sha256"]="f"*64
        reject("root3844_"+name,lambda:s.verify_retained_root_metadata(root,q,c.external_evidence),"DEVELOPMENT_LANE_RAW_DRIFT")
    def changed_devlog(path):
        value=actual_read_bytes(path)
        return value+b"drift" if path==root/"docs/development_log.md" else value
    with mock.patch.object(Path,"read_bytes",changed_devlog):
        reject("root3844_live_content_drift",lambda:s.verify_source_document(root,doc3,c.external_evidence),"RETAINED_ROOT_CURRENT_CONTENT")
    q3={"predecessor":fc["source_predecessor"],"full_code_start_authorization":s.FULL_CODE_ROOT_METADATA_AUTH,
        "current_sources":{p:"a"*64 for p in fc["source_paths"]}}
    r3={"full_code_start_authorization":s.FULL_CODE_ROOT_METADATA_AUTH,"reviewer":fc["reviewer"],"reviewer_thread_id":fc["reviewer_thread_id"]}
    ref3={"path":fc["source_successor_path"]}
    check("root3844_finite_source012_reviewer",s.current_source_reviewer_authorized(root,ref3,q3,r3,c.read_ref))
    for name,path,proof,review in (
        ("old_grant_new_leaf",ref3,q3,dict(r3,full_code_start_authorization=s.FULL_CODE_NEGATIVE_LAYER_AUTH)),
        ("new_grant_old_leaf",rp2,p2,r3),
        ("future_leaf",{"path":"future.json"},q3,r3),
        ("skipped_source011",ref3,dict(q3,predecessor=fb["source_predecessor"]),r3),
        ("foreign_reviewer",ref3,q3,dict(r3,reviewer="/root/foreign")),
        ("expanded_sources",ref3,dict(q3,current_sources=dict(q3["current_sources"],unlisted="f"*64)),r3),
    ):
        check("root3844_reviewer_"+name,not s.current_source_reviewer_authorized(root,path,proof,review,c.read_ref))
    check("root3844_preserves_pf015_source009",fc["preflight_source_predecessor"]==fb["preflight_source_predecessor"])


    # Four separately pinned original absence/write/read intervals. No new MCP calls.
    fd = s.full_code_start_authorization(root, c.read_ref, s.FULL_CODE_FOUR_CREATIONS_AUTH)
    scope4 = fd["retained_root_metadata"]
    docs4 = [dict(format=s.RETAINED_ROOT_PROFILE, authorization=s.FULL_CODE_FOUR_CREATIONS_AUTH,
                  index=scope4["index"], historical_full_code_mcp_status="FAIL_UNPROVEN", **copy.deepcopy(entry))
             for entry in scope4["documents"]]
    check("creation4_preserves_original_grants_inputs_and_pf015",
          fd["predecessor_authorization"] == s.FULL_CODE_ROOT_METADATA_AUTH
          and fd["source_predecessor"]["path"] == fc["source_successor_path"]
          and fd["preflight"] == fc["preflight"] and fd["native20_inputs"] == fc["native20_inputs"]
          and fd["preflight_source_predecessor"] == fc["preflight_source_predecessor"])
    for number, document in enumerate(docs4):
        result = s.verify_source_document(root, document, c.external_evidence)
        spec = document["sources"][0]
        check("creation4_actual_original_interval_" + str(number),
              result["status"] == "INDEXED_CURRENT_CONTENT_CHAINS_VERIFIED_NOT_HISTORICAL_PROVENANCE"
              and set(result["sources"]) == {spec["path"]} and not result["unknown_transport_ids"]
              and result["sources"][spec["path"]]["sha256"] == spec["sha256"]
              and result["sources"][spec["path"]]["before_sha256"] is None
              and result["sources"][spec["path"]]["transitions"][0]["write_id"] == document["first_id"] + 1
              and result["sources"][spec["path"]]["transitions"][0]["after_read_id"] == document["last_id"])
        def drift_creation(path, target=root/spec["path"]):
            value = actual_read_bytes(path)
            return value + b"drift" if path == target else value
        with mock.patch.object(Path, "read_bytes", drift_creation):
            reject("creation4_live_drift_" + str(number),
                   lambda:s.verify_source_document(root, document, c.external_evidence), "RETAINED_ROOT_CURRENT_CONTENT")
    doc4 = docs4[0]
    for name, mutate in (
        ("old_grant", lambda d:d.__setitem__("authorization", s.FULL_CODE_ROOT_METADATA_AUTH)),
        ("unknown_grant", lambda d:d.__setitem__("authorization", {"path":"future.json","sha256":"f"*64})),
        ("wrong_grant_hash", lambda d:d["authorization"].__setitem__("sha256", "f"*64)),
        ("missing_absence", lambda d:d.__setitem__("first_id", d["first_id"]+1)),
        ("extra_interval_row", lambda d:d.__setitem__("last_id", d["last_id"]+1)),
        ("merged_intervals", lambda d:d.__setitem__("last_id", docs4[1]["last_id"])),
        ("crossed_interval_source", lambda d:d.update(first_id=docs4[1]["first_id"],last_id=docs4[1]["last_id"])),
        ("extra_document_field", lambda d:d.__setitem__("approve_future", True)),
        ("foreign_index", lambda d:d["index"].__setitem__("sha256", "f"*64)),
        ("future_file", lambda d:d["sources"][0].__setitem__("path", "future.json")),
        ("wrong_content", lambda d:d["sources"][0].__setitem__("sha256", "f"*64)),
        ("invented_preimage", lambda d:d["sources"][0].__setitem__("before_sha256", "f"*64)),
        ("extra_source", lambda d:d["sources"].append(copy.deepcopy(d["sources"][0]))),
        ("legacy_mix", lambda d:d.__setitem__("legacy_trace", s.LEGACY_TRACE)),
        ("generic_file_exists", lambda d:d.__setitem__("operation_profile", "FILE_EXISTS_ANY")),
    ):
        changed = copy.deepcopy(doc4); mutate(changed)
        reject("creation4_document_" + name, lambda:s.verify_source_document(root, changed, c.external_evidence), "FINITE_SCOPE")
    reject("creation4_new_grant_cannot_expand_old_devlog",
           lambda:s.verify_source_document(root,dict(doc3,authorization=s.FULL_CODE_FOUR_CREATIONS_AUTH),c.external_evidence), "FINITE_SCOPE")
    ix4 = json.loads(c.external_evidence(scope4["index"]))
    absence4 = next(row for row in ix4["records"] if row["id"] == doc4["first_id"])
    response4 = json.loads(c.external_evidence(absence4["response"]))
    for name, mutate in (
        ("exists_true", lambda d:d.__setitem__("exists", True)),
        ("exists_zero", lambda d:d.__setitem__("exists", 0)),
        ("exists_null", lambda d:d.__setitem__("exists", None)),
        ("exists_string", lambda d:d.__setitem__("exists", "false")),
        ("exists_missing", lambda d:d.pop("exists")),
        ("foreign_path", lambda d:d.__setitem__("path", "res://future.json")),
        ("unrecognized_field", lambda d:d.__setitem__("future_trust", True)),
    ):
        changed = copy.deepcopy(response4); data = changed["result"]["structuredContent"]; mutate(data)
        changed["result"]["content"][0]["text"] = json.dumps(data)
        def altered_absence(ref, changed=changed):
            return s.provenance.canonical(changed) if ref == absence4["response"] else c.external_evidence(ref)
        reject("creation4_absence_" + name, lambda:s.verify_source_document(root,doc4,altered_absence), "ABSENCE_NOT_PROVEN")
    for name, mutate, token in (
        ("extra_argument", lambda q:q["params"]["arguments"].__setitem__("recursive",True), "OBSERVATION_IDENTITY"),
        ("wrong_id", lambda q:q.__setitem__("id", q["id"]+1), "RAW_IDENTITY"),
        ("wrong_path", lambda q:q["params"]["arguments"].__setitem__("path","res://future.json"), "OBSERVATION_IDENTITY"),
        ("wrong_tool", lambda q:q["params"].__setitem__("name","write_file"), "TOOL_IDENTITY"),
    ):
        changed = json.loads(c.external_evidence(absence4["request"])); mutate(changed)
        def altered_request(ref, changed=changed):
            return s.provenance.canonical(changed) if ref == absence4["request"] else c.external_evidence(ref)
        reject("creation4_request_" + name, lambda:s.verify_source_document(root,doc4,altered_request), token)
    for name, mutate in (
        ("missing_absence",lambda q:q["records"].pop(next(i for i,r in enumerate(q["records"]) if r["id"]==doc4["first_id"]))),
        ("missing_write",lambda q:q["records"].pop(next(i for i,r in enumerate(q["records"]) if r["id"]==doc4["first_id"]+1))),
        ("missing_read",lambda q:q["records"].pop(next(i for i,r in enumerate(q["records"]) if r["id"]==doc4["last_id"]))),
        ("duplicate_absence",lambda q:q["records"].append(copy.deepcopy(absence4))),
        ("reordered",lambda q:q["records"].reverse()),
    ):
        changed=copy.deepcopy(ix4);mutate(changed)
        def altered_creation_index(ref,changed=changed):
            return s.provenance.canonical(changed) if ref==scope4["index"] else c.external_evidence(ref)
        reject("creation4_index_"+name,lambda:s.verify_source_document(root,doc4,altered_creation_index),"COMPLETE_INDEX")
    final_read4=next(row for row in ix4["records"] if row["id"]==doc4["last_id"])
    changed_read=json.loads(c.external_evidence(final_read4["response"]))
    changed_read["result"]["structuredContent"]["content"]=changed_read["result"]["structuredContent"]["content"][:-1]+" "
    changed_read["result"]["content"][0]["text"]=json.dumps(changed_read["result"]["structuredContent"])
    def altered_final_read(ref):
        return s.provenance.canonical(changed_read) if ref==final_read4["response"] else c.external_evidence(ref)
    reject("creation4_wrong_final_readback",lambda:s.verify_source_document(root,doc4,altered_final_read),"BODY_CHAIN_READBACK_MISMATCH")
    changed_meta = json.loads(c.external_evidence(absence4["metadata"])); changed_meta["http_status"] = 500
    def altered_creation_meta(ref):
        return s.provenance.canonical(changed_meta) if ref == absence4["metadata"] else c.external_evidence(ref)
    reject("creation4_absence_transport_failure",lambda:s.verify_source_document(root,doc4,altered_creation_meta), "TRANSPORT_METADATA_CONFLICT")
    # A corrupt original outside the selected three calls must still reject.
    outside4 = next(row for row in ix4["records"] if row["id"] == 3913)["response"]
    def drift_outside(path):
        value = actual_read_bytes(path)
        return value + b"drift" if path == Path(outside4["path"]) else value
    with mock.patch.object(Path, "read_bytes", drift_outside):
        reject("creation4_complete70_preserves_outside_raw",
               lambda:s.verify_source_document(root,doc4,c.external_evidence), "DEVELOPMENT_LANE_RAW_DRIFT")
    unobserved = s._retained_creation_observer(doc4["sources"][0]["path"], doc4["first_id"])
    reject("creation4_missing_observation_finish",unobserved.finish,"OBSERVATION_MISSING")
    original_request4 = json.loads(c.external_evidence(absence4["request"]))
    check("creation4_single_exact_observation",unobserved(absence4,original_request4,response4) is True)
    reject("creation4_duplicate_observation",lambda:unobserved(absence4,original_request4,response4),"OBSERVATION_IDENTITY")
    proof4 = {"predecessor":fd["source_predecessor"],"full_code_start_authorization":s.FULL_CODE_FOUR_CREATIONS_AUTH,
              "current_sources":{path:"a"*64 for path in fd["source_paths"]}}
    review4 = {"full_code_start_authorization":s.FULL_CODE_FOUR_CREATIONS_AUTH,"reviewer":fd["reviewer"],"reviewer_thread_id":fd["reviewer_thread_id"]}
    ref4 = {"path":fd["source_successor_path"]}
    check("creation4_exact_source013_reviewer",s.current_source_reviewer_authorized(root,ref4,proof4,review4,c.read_ref))
    for name, ref, proof, review in (
        ("old_grant_new_leaf", ref4, proof4, dict(review4,full_code_start_authorization=s.FULL_CODE_ROOT_METADATA_AUTH)),
        ("new_grant_old_leaf", ref3, q3, review4),
        ("future_leaf", {"path":"future.json"}, proof4, review4),
        ("skipped_source012", ref4, dict(proof4,predecessor=fc["source_predecessor"]), review4),
        ("foreign_reviewer", ref4, proof4, dict(review4,reviewer="/root/foreign")),
        ("expanded_sources", ref4, dict(proof4,current_sources=dict(proof4["current_sources"],unlisted="f"*64)), review4),
    ):
        check("creation4_reviewer_reject_" + name,not s.current_source_reviewer_authorized(root,ref,proof,review,c.read_ref))

    # The retained wrapper profile is bounded to two current files. These
    # checks do not make the old exact HTTP code or full history known.
    finite_dir = Path("E:/SpaceSyndicateData/evidence/ae850e00e6a28132/wrapper-current-content-admission-20260927-001")
    finite_doc = json.loads((finite_dir / "finite-wrapper-source-document-001.json").read_bytes())
    def finite_read(ref):
        raw = Path(ref["path"]).read_bytes()
        if s.provenance.sha(raw) != ref["sha256"]:
            raise ValueError("FINITE_TEST_EXTERNAL_HASH")
        return raw
    finite_positive = s.verify_source_document(root, finite_doc, finite_read, check_live_sources=False)
    check("finite_wrapper_retained_two_sources", finite_positive["status"] ==
          "FINITE_CURRENT_CONTENT_ONLY_NOT_HISTORICAL_PROVENANCE"
          and finite_positive["unknown_exact_http_status"] is True
          and set(finite_positive["sources"]) == {
              "scripts/runtime/menu_lifecycle_application_flow_controller.gd",
              "tests/v076_commercial_shell_reachability_test.gd"})
    reject("finite_wrapper_current_drift_rejected",
           lambda:s.verify_source_document(root,finite_doc,finite_read),"FINITE_WRAPPER_LIVE_DRIFT")
    for name, mutate, token in (
        ("old_menu_hash",lambda d:d["sources"][0].__setitem__("sha256", "0"*64),"SCOPE"),
        ("unlisted_future_file",lambda d:d["sources"].append(dict(d["sources"][0], path="scripts/future.gd")),"SCOPE"),
        ("historical_promotion",lambda d:d.__setitem__("historical_full_code_mcp_status", "PASS"),"HISTORICAL_PROMOTION"),
        ("unknown_format",lambda d:d.__setitem__("format", "UNKNOWN"),"UNSUPPORTED_FORMAT"),
    ):
        altered = copy.deepcopy(finite_doc)
        mutate(altered)
        reject("finite_wrapper_" + name,
               lambda altered=altered:s.verify_source_document(root, altered, finite_read,
                   check_live_sources=False), token)
    finite_auth = json.loads((root / s.FINITE_WRAPPER_AUTH["path"]).read_bytes())
    finite_trace = json.loads(finite_read(finite_auth["trace"]))
    finite_index = json.loads(finite_read(finite_trace["session_index"]))
    def finite_override(target, changed):
        def reader(ref):
            return s.provenance.canonical(changed) if ref == target else finite_read(ref)
        return reader
    wrong_group = copy.deepcopy(finite_trace)
    wrong_group["groups"][7]["session_lines"] = [15699,15703,15701,15704,15706]
    reject("finite_wrapper_async_reorder",lambda:s.verify_source_document(root,finite_doc,
           finite_override(finite_auth["trace"],wrong_group),
           check_live_sources=False),"GROUP_ORDER")
    claimed_http = copy.deepcopy(finite_trace)
    claimed_http["http_status_exact"] = 200
    reject("finite_wrapper_claimed_old_http",lambda:s.verify_source_document(root,finite_doc,
           finite_override(finite_auth["trace"],claimed_http),
           check_live_sources=False),"TRACE_SCOPE")
    missing_line = copy.deepcopy(finite_index)
    missing_line["records"] = [r for r in missing_line["records"] if r["line"] != 15703]
    reject("finite_wrapper_missing_async_completion",lambda:s.verify_source_document(root,finite_doc,
           finite_override(finite_trace["session_index"],missing_line),
           check_live_sources=False),"SESSION_COVERAGE")
    wrong_response = json.loads(finite_read(finite_trace["groups"][3]["response"]))
    wrong_response["result"]["structuredContent"]["content"] += " unexpected"
    reject("finite_wrapper_read_representation_mismatch",lambda:s.verify_source_document(root,finite_doc,
           finite_override(finite_trace["groups"][3]["response"],wrong_response),
           check_live_sources=False),"RPC_TEXT_STRUCTURED_CONFLICT")

    # Source013 terminal reads are inherited preimages. Current raw metadata
    # must identify the same method/tool/root/byte count as its request/response.
    bridge_doc_path = finite_dir / "source014-terminal-bridge-document-006.json"
    bridge_doc = json.loads(bridge_doc_path.read_bytes())
    bridge_retained = s.verify_source_document(root, bridge_doc, finite_read, check_live_sources=False)
    check("source013_bridge_retained_content", bridge_retained["status"] ==
          "FINITE_INHERITED_TERMINAL_TO_CURRENT_CONTENT_NOT_HISTORICAL_PROVENANCE"
          and bridge_retained["new_read_before_first_write"] is False
          and bridge_retained["inherited_terminal_read_ids"] == [8,11])
    reject("source013_bridge_current_drift_rejected",
           lambda:s.verify_source_document(root,bridge_doc,finite_read),"SOURCE013_BRIDGE_LIVE_DRIFT")
    bridge_index = json.loads(finite_read(bridge_doc["index"]))
    metadata_ref = bridge_index["records"][0]["metadata"]
    metadata = json.loads(finite_read(metadata_ref))
    for label, field, value in (
        ("tool", "tool", "execute_code"),
        ("method", "method", "tools/list"),
        ("root", "project_root", "D:/foreign"),
        ("response_bytes", "response_bytes", metadata["response_bytes"] + 1),
    ):
        changed = dict(metadata, **{field:value})
        reject("source013_bridge_metadata_"+label,
            lambda changed=changed:s.verify_source_document(root, bridge_doc,
                finite_override(metadata_ref, changed),
                check_live_sources=False), "SOURCE013_BRIDGE_METADATA_IDENTITY")

    # Source016 only admits the pinned first document, exact two changed paths,
    # and a real reviewer identity. Earlier grants and ordinary source chains stay unchanged.
    auth16 = json.loads((root / s.FULL_CODE_SOURCE016_CURRENT_AUTH["path"]).read_bytes())
    check("source016_grant_exact", s.full_code_start_authorization(
        root, c.read_ref, s.FULL_CODE_SOURCE016_CURRENT_AUTH)["source_document"] == auth16["source_document"])
    changed16 = {path: "before" for path in auth16["changed_source_paths"]}
    refs16 = [auth16["source_document"], {"path": "E:/reviewed-second-hop.json", "sha256": "a" * 64}]
    check("source016_exact_document_scope",
          s.verify_source016_document_scope(auth16, changed16, refs16) is None)
    for label, altered_drift, altered_refs in (
        ("missing_source", {next(iter(changed16)): "before"}, refs16),
        ("foreign_first_document", changed16, [{"path": "E:/foreign.json", "sha256": "b" * 64}, refs16[1]]),
        ("missing_second_document", changed16, refs16[:1]),
        ("duplicate_second_document", changed16, [refs16[0], refs16[0]]),
        ("extra_document", changed16, refs16 + [{"path": "E:/third.json", "sha256": "c" * 64}]),
    ):
        reject("source016_scope_" + label,
               lambda altered_drift=altered_drift, altered_refs=altered_refs:
                   s.verify_source016_document_scope(auth16, altered_drift, altered_refs),
               "FULL_CODE_SOURCE016_FINITE_DOCUMENT_SCOPE")
    proof16 = {"full_code_start_authorization": s.FULL_CODE_SOURCE016_CURRENT_AUTH,
               "predecessor": auth16["source_predecessor"],
               "current_sources": {path: "a" * 64 for path in auth16["source_paths"]}}
    proof16_ref = {"path": auth16["source_successor_path"], "sha256": "a" * 64}
    review16 = {"full_code_start_authorization": s.FULL_CODE_SOURCE016_CURRENT_AUTH,
                "reviewer": auth16["reviewer"], "reviewer_thread_id": auth16["reviewer_thread_id"]}
    check("source016_auth009_reviewer_superseded",
          not s.current_source_reviewer_authorized(root, proof16_ref, proof16, review16, c.read_ref))
    for label, altered in (
        ("missing_thread", {k: v for k, v in review16.items() if k != "reviewer_thread_id"}),
        ("null_thread", dict(review16, reviewer_thread_id=None)),
        ("foreign_thread", dict(review16, reviewer_thread_id="foreign")),
        ("foreign_role", dict(review16, reviewer="/root/foreign")),
    ):
        check("source016_reviewer_reject_" + label,
              not s.current_source_reviewer_authorized(root, proof16_ref, proof16, altered, c.read_ref))

    # The pinned first document is a real historical MCP hop; a second hop
    # must join its exact final hashes before the leaf can claim current bytes.
    first16 = json.loads(Path(refs16[0]["path"]).read_bytes())
    inherited16 = dict(json.loads((root / auth16["source_predecessor"]["path"]).read_bytes())["current_sources"])
    final16 = {path: ("a" if index == 0 else "b") * 64
               for index, path in enumerate(auth16["changed_source_paths"])}
    second16 = {"sources": [{"path": spec["path"], "before_sha256": spec["sha256"],
                             "sha256": final16[spec["path"]]} for spec in first16["sources"]]}
    proof16.update(current_sources=dict(inherited16, **final16), source_documents=refs16,
                   source_transitions=[{"path": path, "documents": refs16} for path in sorted(changed16)])
    def raw16(ref):
        if ref == refs16[1]:
            return s.provenance.canonical(second16)
        raw = Path(ref["path"]).read_bytes()
        if s.provenance.sha(raw) != ref["sha256"]:
            raise ValueError("SOURCE016_FIXTURE_HASH")
        return raw
    reject("source016_auth009_ordered_proof_superseded",
           lambda: s.verify_ordered_tool_documents(root, proof16_ref, proof16,
                                                    changed16, inherited16,
                                                    c.read_ref, raw16, True),
           "FULL_CODE_SOURCE016_AUTH_SUPERSEDED")

    # The first current write in the later real segment had no fresh pre-read.
    # Keep the ordinary contract red and admit only the exact inherited terminal
    # reads, complete new calls and current bytes under the finite auth010.
    bridge_dir = Path("E:/SpaceSyndicateData/evidence/ae850e00e6a28132/finite-patch-batch-admission-20260927-001")
    def bridge_ref(name):
        path = bridge_dir / name
        return {"path": path.as_posix(), "sha256": s.provenance.sha(path.read_bytes())}
    ordinary_ref = bridge_ref("source016-current-document-001.json")
    ordinary_doc = s.provenance.strict_json(c.external_evidence(ordinary_ref))
    reject("source016_ordinary_missing_preimage_still_rejected",
           lambda: s.verify_source_document(root, ordinary_doc, c.external_evidence),
           "BODY_CHAIN_PREIMAGE_REQUIRED")
    bridge_doc_ref = bridge_ref("source016-bridge-document-001.json")
    bridge_doc = s.provenance.strict_json(c.external_evidence(bridge_doc_ref))
    bridge_result = s.verify_source_document(
        root, bridge_doc, c.external_evidence, check_live_sources=False)
    check("source016_bridge_exact_current_content",
          set(bridge_result["sources"]) == set(auth16["changed_source_paths"])
          and all(bridge_result["sources"][row["path"]]["sha256"] == row["sha256"]
                  for row in bridge_doc["sources"])
          and bridge_result["unknown_transport_ids"] == [])
    auth_bridge = s.full_code_start_authorization(
        root, c.read_ref, s.FULL_CODE_SOURCE016_BRIDGE_AUTH)
    check("source016_bridge_authorization_successor",
          auth_bridge["predecessor_authorization"] == s.FULL_CODE_SOURCE016_CURRENT_AUTH
          and auth_bridge["source_document"] == bridge_doc["parent_document"])
    bridge_drift = {path: inherited16[path] for path in auth16["changed_source_paths"]}
    bridge_proof = {"full_code_start_authorization": s.FULL_CODE_SOURCE016_BRIDGE_AUTH,
                    "predecessor": auth_bridge["source_predecessor"],
                    "source_documents": [bridge_doc["parent_document"], bridge_doc_ref],
                    "current_sources": dict(inherited16),
                    "source_transitions": []}
    bridge_proof["current_sources"].update({row["path"]: row["sha256"] for row in bridge_doc["sources"]})
    bridge_proof["source_transitions"] = [
        {"path": path, "documents": bridge_proof["source_documents"]}
        for path in sorted(bridge_drift)]
    bridge_proof_ref = {"path": auth_bridge["source_successor_path"], "sha256": "a" * 64}
    reject("source016_auth010_ordered_proof_superseded",
           lambda: s.verify_ordered_tool_documents(
               root, bridge_proof_ref, bridge_proof, bridge_drift,
               inherited16, c.read_ref, c.external_evidence, True),
           "FULL_CODE_SOURCE016_AUTH_SUPERSEDED")
    for label, altered in (
        ("foreign_authorization", dict(bridge_doc, authorization=s.FULL_CODE_SOURCE016_CURRENT_AUTH)),
        ("wrong_terminal_parent", dict(bridge_doc, parent_document=ordinary_ref)),
        ("extra_source", dict(bridge_doc, sources=bridge_doc["sources"] + [dict(bridge_doc["sources"][0], path="foreign.py")])),
        ("wrong_interval", dict(bridge_doc, last_id=9413)),
        ("pretend_new_preread", dict(bridge_doc, new_read_before_first_write=True)),
    ):
        reject("source016_bridge_reject_" + label,
               lambda altered=altered: s.verify_source_document(root, altered, c.external_evidence),
               "SOURCE016_BRIDGE_")
    reject("source016_bridge_reject_unknown_format",
           lambda: s.verify_source_document(
               root, dict(bridge_doc, format="UNSUPPORTED"), c.external_evidence),
           "SOURCE_CHAIN_UNSUPPORTED_FORMAT")
    bridge_index = s.provenance.strict_json(c.external_evidence(bridge_doc["index"]))
    def altered_index_read(index):
        def read(ref):
            if ref == bridge_doc["index"]:
                return s.provenance.canonical(index)
            return c.external_evidence(ref)
        return read
    missing_intermediate = copy.deepcopy(bridge_index)
    missing_intermediate["records"] = [row for row in missing_intermediate["records"] if row["id"] != 9404]
    reject("source016_bridge_reject_missing_intermediate_read",
           lambda: s.verify_source_document(root, bridge_doc, altered_index_read(missing_intermediate)),
           "SOURCE016_BRIDGE_COMPLETE_INDEX")
    unexpected_tool = copy.deepcopy(bridge_index)
    unexpected_tool["records"][3]["tool"] = "patch_script"
    reject("source016_bridge_reject_unlisted_tool",
           lambda: s.verify_source_document(root, bridge_doc, altered_index_read(unexpected_tool)),
           "SOURCE016_BRIDGE_OPERATION_SCOPE")
    wrong_terminal = copy.deepcopy(bridge_doc)
    wrong_terminal["parent_document"] = ordinary_ref
    reject("source016_bridge_reject_wrong_terminal_document",
           lambda: s.verify_source_document(root, wrong_terminal, c.external_evidence),
           "SOURCE016_BRIDGE_AUTHORIZED_SCOPE")
    wrong_final = copy.deepcopy(bridge_doc)
    wrong_final["sources"][0]["sha256"] = "f" * 64
    reject("source016_bridge_reject_final_hash",
           lambda: s.verify_source_document(root, wrong_final, c.external_evidence),
           "SOURCE016_BRIDGE_CONTENT")
    review_bridge = {"full_code_start_authorization": s.FULL_CODE_SOURCE016_BRIDGE_AUTH,
                     "reviewer": auth_bridge["reviewer"],
                     "reviewer_thread_id": auth_bridge["reviewer_thread_id"]}
    check("source016_bridge_reviewer_exact",
          not s.current_source_reviewer_authorized(root, bridge_proof_ref,
                                                   bridge_proof, review_bridge, c.read_ref))
    check("source016_bridge_reviewer_foreign_rejected",
          not s.current_source_reviewer_authorized(
              root, bridge_proof_ref, bridge_proof,
              dict(review_bridge, reviewer_thread_id="foreign"), c.read_ref))

    auth_final = s.full_code_start_authorization(
        root, c.read_ref, s.FULL_CODE_SOURCE016_FINAL_AUTH)
    final_doc_ref = bridge_ref("source016-final-document-001.json")
    final_doc = s.provenance.strict_json(c.external_evidence(final_doc_ref))
    auth_doc_ref = bridge_ref("source016-auth011-document-001.json")
    final_refs = [bridge_doc["parent_document"], bridge_doc_ref, final_doc_ref]
    final_proof = {
        "full_code_start_authorization": s.FULL_CODE_SOURCE016_FINAL_AUTH,
        "predecessor": auth_final["source_predecessor"],
        "source_documents": final_refs,
        "authorization_source_document": auth_doc_ref,
        "current_sources": dict(inherited16),
        "source_transitions": [
            {"path": path, "documents": final_refs} for path in sorted(bridge_drift)
        ],
    }
    final_proof["current_sources"].update({row["path"]: row["sha256"]
                                           for row in final_doc["sources"]})
    final_proof_ref = {"path": auth_final["source_successor_path"], "sha256": "a" * 64}
    check("source016_final_three_document_join",
          s.verify_ordered_tool_documents(
              root, final_proof_ref, final_proof, bridge_drift,
              inherited16, c.read_ref, c.external_evidence, True)[1]
          == {path: final_proof["current_sources"][path] for path in bridge_drift})
    for label, changed in (
        ("missing_bridge", dict(final_proof, source_documents=[final_refs[0], final_refs[2]])),
        ("swapped_bridge", dict(final_proof, source_documents=[final_refs[1], final_refs[0], final_refs[2]])),
        ("missing_auth_write", {k:v for k,v in final_proof.items()
                                if k != "authorization_source_document"}),
    ):
        reject("source016_final_reject_" + label,
               lambda changed=changed: s.verify_ordered_tool_documents(
                   root, final_proof_ref, changed, bridge_drift, inherited16,
                   c.read_ref, c.external_evidence, True),
               "FULL_CODE_SOURCE016_")
    bad_final = copy.deepcopy(final_doc)
    bad_final["first_id"] = 9417
    def final_doc_read(ref):
        if ref == final_doc_ref:
            return s.provenance.canonical(bad_final)
        return c.external_evidence(ref)
    reject("source016_final_reject_missing_preread",
           lambda: s.verify_ordered_tool_documents(
               root, final_proof_ref, final_proof, bridge_drift,
               inherited16, c.read_ref, final_doc_read, True),
           "FULL_CODE_SOURCE016_FINAL_ORDINARY_SCOPE")
    bad_auth = copy.deepcopy(final_proof)
    bad_auth["authorization_source_document"] = ordinary_ref
    reject("source016_final_reject_wrong_auth_write",
           lambda: s.verify_ordered_tool_documents(
               root, final_proof_ref, bad_auth, bridge_drift,
               inherited16, c.read_ref, c.external_evidence, True),
           "FULL_CODE_SOURCE016_FINAL_AUTH_WRITE_SCOPE")
    final_review = {"full_code_start_authorization": s.FULL_CODE_SOURCE016_FINAL_AUTH,
                    "reviewer": auth_final["reviewer"],
                    "reviewer_thread_id": auth_final["reviewer_thread_id"]}
    check("source016_final_reviewer_exact",
          s.current_source_reviewer_authorized(root, final_proof_ref,
                                               final_proof, final_review, c.read_ref))
    check("source016_final_reviewer_foreign_rejected",
          not s.current_source_reviewer_authorized(
              root, final_proof_ref, final_proof,
              dict(final_review, reviewer_thread_id="foreign"), c.read_ref))

    # Exact original two-product batch replay; this candidate assumes the
    # finite authorization was actually MCP-written and fully read back.
    batch_dir = Path("E:/SpaceSyndicateData/evidence/ae850e00e6a28132/finite-patch-batch-admission-20260927-001")
    def batch_ref(name):
        path = batch_dir / name
        return {"path": path.as_posix(), "sha256": s.provenance.sha(path.read_bytes())}
    batch_docs = {
        label: s.provenance.strict_json(c.external_evidence(batch_ref(
            "product-batch-" + label + "-document-candidate-001.json")))
        for label in ("shell", "owner")}
    for label, count in (("shell", 5), ("owner", 2)):
        batch_result = s.verify_source_document(root, batch_docs[label], c.external_evidence)
        batch_row = next(iter(batch_result["sources"].values()))
        check("finite_product_batch_" + label + "_real_raw_positive",
              batch_result["status"] == "FINITE_PRODUCT_PATCH_BATCH_FINAL_CONTENT_ONLY_NOT_HISTORICAL_PROVENANCE"
              and len(batch_row["inferred_intermediate_hashes"]) == count
              and len(batch_row["transitions"]) == 1
              and batch_row["intermediate_content_status"] ==
                  "DETERMINISTIC_REPLAY_NOT_MCP_READBACK"
              and batch_row["sha256"] == batch_docs[label]["sources"][0]["sha256"])
    ordinary_owner = {key: value for key, value in batch_docs["owner"].items()
                      if key not in ("format", "authorization")}
    reject("finite_product_batch_ordinary_missing_intermediate_rejected",
           lambda: s.verify_source_document(root, ordinary_owner, c.external_evidence),
           "BODY_CHAIN_MISSING_INTERMEDIATE_READ")
    altered = copy.deepcopy(batch_docs["shell"])
    altered["sources"].append(copy.deepcopy(altered["sources"][0]))
    reject("finite_product_batch_extra_source_rejected",
           lambda: s.verify_source_document(root, altered, c.external_evidence),
           "FINITE_PRODUCT_BATCH_SCHEMA")
    altered = copy.deepcopy(batch_docs["owner"])
    altered["sources"][0]["sha256"] = "0" * 64
    reject("finite_product_batch_final_hash_rejected",
           lambda: s.verify_source_document(root, altered, c.external_evidence),
           "FINITE_PRODUCT_BATCH_SOURCE_BINDING")
    altered = copy.deepcopy(batch_docs["owner"])
    altered["format"] = "UNKNOWN_BATCH_FORMAT"
    reject("finite_product_batch_unknown_format_rejected",
           lambda: s.verify_source_document(root, altered, c.external_evidence),
           "SOURCE_CHAIN_UNSUPPORTED_FORMAT")
    def batch_mutate_equal_response(document, oid, old, new):
        assert len(old) == len(new)
        index = s.provenance.strict_json(c.external_evidence(document["index"]))
        row = next(item for item in index["records"] if item["id"] == oid)
        raw = c.external_evidence(row["response"])
        assert raw.count(old) >= 2
        changed = raw.replace(old, new)
        assert len(changed) == len(raw)
        def injected(ref):
            return changed if ref == row["response"] else c.external_evidence(ref)
        return injected
    reject("finite_product_batch_wrong_bytes_written_rejected",
           lambda: s.verify_source_document(root, batch_docs["owner"],
               batch_mutate_equal_response(batch_docs["owner"], 9080,
                   b"353751", b"353752"), check_live_sources=False),
           "FINITE_PRODUCT_BATCH_PATCH_RECEIPT")
    reject("finite_product_batch_wrong_final_readback_rejected",
           lambda: s.verify_source_document(root, batch_docs["owner"],
               batch_mutate_equal_response(batch_docs["owner"], 9082,
                   b"published_waiting_completion",
                   b"published_waiting_completiom"),
               check_live_sources=False),
           "FINITE_PRODUCT_BATCH_FINAL_READBACK")
    shell_index_ref = batch_docs["shell"]["index"]
    shell_index = s.provenance.strict_json(c.external_evidence(shell_index_ref))
    shell_index["records"] = [row for row in shell_index["records"] if row["id"] != 9059]
    def missing_interleaved(ref):
        return (s.provenance.canonical(shell_index) if ref == shell_index_ref
                else c.external_evidence(ref))
    reject("finite_product_batch_interleaved_gap_rejected",
           lambda: s.verify_source_document(root, batch_docs["shell"],
                                             missing_interleaved, check_live_sources=False),
           "FINITE_PRODUCT_BATCH_COMPLETE_INDEX")

    # Exact sparse Deck feedback batch. These are actual raw MCP records,
    # while mutations below are isolated synthetic rejection probes.
    deck_dir = Path(s.DECK_FEEDBACK_EVIDENCE)
    deck_doc_path = deck_dir / "deck-feedback-source-document-001.json"
    deck_doc_ref = {"path": deck_doc_path.as_posix(),
                    "sha256": s.provenance.sha(deck_doc_path.read_bytes())}
    deck_doc = s.provenance.strict_json(c.external_evidence(deck_doc_ref))
    deck_result = s.verify_source_document(root, deck_doc, c.external_evidence)
    check("deck_feedback_real_sparse_raw_current_content",
          set(deck_result["sources"]) == set(s.DECK_FEEDBACK_PATHS) | {s.DECK_FEEDBACK_SCOPE["path"]}
          and deck_result["unknown_transport_ids"] == []
          and deck_result["unobserved_numeric_id_ranges"] == [[20002, 20009], [20014, 20019], [20028, 20039]]
          and deck_result["call_set_scope"] == "EXACT_DECLARED_SPARSE_BATCH_NO_GAP_ABSENCE_CLAIM"
          and deck_result["status"] == "FINITE_DECK_FEEDBACK_CURRENT_CONTENT_NOT_HISTORICAL_PROVENANCE")
    deck_index = s.provenance.strict_json(c.external_evidence(deck_doc["index"]))
    def deck_injected(reference, replacements):
        return replacements.get((reference["path"], reference["sha256"]),
                                c.external_evidence(reference))
    def altered_deck_index(mutator):
        changed = copy.deepcopy(deck_index)
        mutator(changed["records"])
        injected = {(deck_doc["index"]["path"], deck_doc["index"]["sha256"]):
                    s.provenance.canonical(changed)}
        return lambda reference: deck_injected(reference, injected)
    for label, change in (
        ("missing_id", lambda rows: rows.pop(5)),
        ("duplicate_id", lambda rows: rows.insert(5, copy.deepcopy(rows[4]))),
        ("extra_id", lambda rows: rows.insert(5, dict(rows[4], id=20014))),
        ("wrong_id", lambda rows: rows[5].__setitem__("id", 20014)),
    ):
        reject("deck_feedback_" + label + "_rejected",
               lambda change=change: s.verify_source_document(
                   root, deck_doc, altered_deck_index(change), check_live_sources=False),
               "DECK_FEEDBACK_EXACT_IDS")
    reject("deck_feedback_wrong_raw_path_rejected",
           lambda: s.verify_source_document(root, deck_doc,
               altered_deck_index(lambda rows: rows[5]["request"].__setitem__(
                   "path", "E:/SpaceSyndicateData/evidence/other.request.json")),
               check_live_sources=False), "DECK_FEEDBACK_RAW_PATH")
    reject("deck_feedback_wrong_request_hash_rejected",
           lambda: s.verify_source_document(root, deck_doc,
               altered_deck_index(lambda rows: rows[5]["request"].__setitem__("sha256", "0"*64)),
               check_live_sources=False), "RAW_DRIFT")
    reject("deck_feedback_wrong_metadata_hash_rejected",
           lambda: s.verify_source_document(root, deck_doc,
               altered_deck_index(lambda rows: rows[5]["metadata"].__setitem__("sha256", "0"*64)),
               check_live_sources=False), "RAW_DRIFT")
    reject("deck_feedback_missing_metadata_ref_rejected",
           lambda: s.verify_source_document(root, deck_doc,
               altered_deck_index(lambda rows: rows[5].pop("metadata")),
               check_live_sources=False), "DECK_FEEDBACK_ROW_SCHEMA")
    for label, altered_doc, token in (
        ("extra_source", dict(deck_doc, sources=deck_doc["sources"] + [deck_doc["sources"][0]]),
         "DECK_FEEDBACK_SOURCE_SCHEMA"),
        ("foreign_source", dict(deck_doc, sources=[dict(deck_doc["sources"][0], path="other.gd")]
         + deck_doc["sources"][1:]), "DECK_FEEDBACK_SOURCE_PATHS"),
        ("wrong_before_hash", dict(deck_doc, sources=[dict(deck_doc["sources"][0],
         before_sha256="0"*64)] + deck_doc["sources"][1:]), "DECK_FEEDBACK_PREIMAGE_OR_SCOPE"),
        ("unknown_format", dict(deck_doc, format="UNKNOWN_DECK_FORMAT"),
         "SOURCE_CHAIN_UNSUPPORTED_FORMAT"),
    ):
        reject("deck_feedback_" + label + "_rejected",
               lambda altered_doc=altered_doc: s.verify_source_document(
                   root, altered_doc, c.external_evidence, check_live_sources=False), token)
    def altered_deck_raw(oid, kind, mutator):
        row = next(item for item in deck_index["records"] if item["id"] == oid)
        changed = s.provenance.strict_json(c.external_evidence(row[kind]))
        mutator(changed)
        replacement = {(row[kind]["path"], row[kind]["sha256"]): s.provenance.canonical(changed)}
        return lambda reference: deck_injected(reference, replacement)
    reject("deck_feedback_wrong_project_identity_rejected",
           lambda: s.verify_source_document(root, deck_doc,
               altered_deck_raw(20001, "response", lambda data: (
                   data["result"]["structuredContent"].__setitem__("project_identity", "other"),
                   data["result"]["content"][0].__setitem__("text", json.dumps(
                       data["result"]["structuredContent"], separators=(",", ":"))))),
               check_live_sources=False), "DECK_FEEDBACK_PROJECT_IDENTITY")
    reject("deck_feedback_wrong_endpoint_rejected",
           lambda: s.verify_source_document(root, deck_doc,
               altered_deck_raw(20020, "metadata", lambda data: data.__setitem__(
                   "endpoint", "http://127.0.0.1:23207/mcp")),
               check_live_sources=False), "DECK_FEEDBACK_RAW_METADATA")
    reject("deck_feedback_missing_raw_metadata_field_rejected",
           lambda: s.verify_source_document(root, deck_doc,
               altered_deck_raw(20020, "metadata", lambda data: data.pop("started_utc")),
               check_live_sources=False), "DECK_FEEDBACK_RAW_METADATA")
    reject("deck_feedback_wrong_request_target_rejected",
           lambda: s.verify_source_document(root, deck_doc,
               altered_deck_raw(20020, "request", lambda data: data["params"]["arguments"].__setitem__(
                   "path", "res://other.gd")),
               check_live_sources=False), "DECK_FEEDBACK_TARGET")
    reject("deck_feedback_wrong_process_owner_rejected",
           lambda: s.verify_source_document(root, deck_doc,
               altered_deck_raw(20020, "metadata", lambda data: data.__setitem__(
                   "endpoint_owner_pid", data["endpoint_owner_pid"] + 1)),
               check_live_sources=False), "DECK_FEEDBACK_PROCESS_IDENTITY")
    reject("deck_feedback_time_reorder_rejected",
           lambda: s.verify_source_document(root, deck_doc,
               altered_deck_raw(20020, "metadata", lambda data: data.__setitem__(
                   "started_utc", "2020-01-01T00:00:00Z")),
               check_live_sources=False), "DECK_FEEDBACK_RAW_TIME")
    def alter_structured(data, field, value):
        data["result"]["structuredContent"][field] = value
        data["result"]["content"][0]["text"] = json.dumps(
            data["result"]["structuredContent"], ensure_ascii=False, separators=(",", ":"))
    reject("deck_feedback_wrong_write_bytes_rejected",
           lambda: s.verify_source_document(root, deck_doc,
               altered_deck_raw(20020, "response", lambda data: alter_structured(
                   data, "bytes_written", data["result"]["structuredContent"]["bytes_written"] + 1)),
               check_live_sources=False), "BODY_CHAIN_WRITE_INCOMPLETE")
    reject("deck_feedback_wrong_readback_rejected",
           lambda: s.verify_source_document(root, deck_doc,
               altered_deck_raw(20021, "response", lambda data: alter_structured(
                   data, "content", data["result"]["structuredContent"]["content"] + "x")),
               check_live_sources=False), "BODY_CHAIN_READBACK_MISMATCH")

    failures=[c["case"] for c in cases if not c["pass"]]
    print(json.dumps({"status":"FAIL" if failures else "PASS","case_count":len(cases),"failure_count":len(failures),"failures":failures,"cases":cases,"scope":"PURE_CONTRACT_NEGATIVES_AND_FROZEN_ROOT_READS_NOT_DEVELOPMENT_ADMISSION"},indent=2))
    return bool(failures)


if __name__=="__main__":
    raise SystemExit(main())
