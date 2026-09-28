"""In-memory source/scene fixtures for the non-authoritative Batch013 guard."""
from __future__ import annotations

import copy
import json
from pathlib import Path
import unittest
from unittest.mock import patch

import v076_batch013_dispatch_delta as guard

PLAIN = "extends Node\nfunc run():\n    pass\n"
OTHER = "extends Node\nfunc load_sequence(path):\n    return path\n"
CONTEXT = {"scripts/other.gd": OTHER}
ROOT = Path(__file__).resolve().parents[2]


class DispatchTests(unittest.TestCase):
    def scan(self, body, context=None):
        source = "extends Node\nfunc run():\n    " + body + "\n"
        return guard.analyze_file("scripts/example.gd", PLAIN, source, context or CONTEXT)

    def test_direct_reflection_matrix(self):
        cases = {
            "direct": "target.load_sequence(path)",
            "call": 'target.call("load_sequence", path)',
            "callv_nested": 'target.callv("load_sequence", [{"a": [1, 2]}, path])',
            "callable": 'Callable(target, "load_sequence").call(path)',
            "cached_callable": 'var cb = Callable(target, "load_sequence"); cb.bind(path).call()',
            "deferred": 'target.call_deferred("load_sequence", path)',
            "callable_deferred": 'Callable(target, "load_sequence").call_deferred(path)',
            "signal": 'button.pressed.connect(target.load_sequence)',
            "connect_unknown": 'button.connect("pressed", callback)',
            "method_concat": 'target.call("load_" + "sequence", path)',
            "string_name": 'target.call(StringName("load_sequence"), path)',
            "constant_method": 'const METHOD = "load_sequence"; target.call(METHOD, path)',
            "runtime_method": 'target.call(compute_method(), path)',
            "node_receiver": 'get_node(node_path).call(method, path)',
            "mutable_alias": 'var receiver = target; receiver.call(method, path)',
            "group": 'get_tree().call_group("receivers", "load_sequence", path)',
            "group_flags": 'get_tree().call_group_flags(1, "receivers", "load_sequence", path)',
            "property_extraction": 'var callback = target.load_sequence',
            "script_swap": 'target.set_script(script)',
            "indexed_invocation": 'target[method](path)',
            "unicode_escape": r'target.call("\u006coad_sequence", path)',
            "nested_call": 'target.call("call", "load_sequence", path)',
            "nested_callv": 'target.call("callv", "load_sequence", [path])',
            "nested_deferred": 'target.call("call_deferred", "load_sequence", path)',
            "nested_set_script": 'target.call("set_script", script)',
            "deferred_script": 'target.set_deferred("script", script)',
            "unknown_callable_literal_arg": 'callback.call("res://arbitrary.json")',
            "indexed_member_alias": 'var callback = target["load_sequence"]; callback("x")',
            "indexed_member_call": 'var callback = target["load_sequence"]; callback.call("x")',
            "relay_callable": 'var relay = Callable(target, "call"); relay.call("call", "load_sequence", path)',
            "relay_group": 'get_tree().call_group("targets", "call", "load_sequence", path)',
            "get_method": 'target.get("load_" + "sequence")',
        }
        for name, source in cases.items():
            with self.subTest(name=name):
                self.assertTrue(self.scan(source), name)

    def test_plain_unrelated_code(self):
        self.assertEqual([], self.scan("var count = 7; print(count)"))

    def test_signal_declaration_is_not_a_call(self):
        self.assertEqual([], guard.analyze_file("scripts/signal.gd", "", "extends Node\nsignal start()\n", {}))
        self.assertTrue(self.scan("thread.start(callback)"))

    def test_other_literal_method(self):
        self.assertEqual([], self.scan('self.call("set_visible", true)'))

    def test_comments_and_tooltip_not_dispatch(self):
        self.assertEqual([], self.scan('print("load_sequence"); # target.call(method)'))

    def test_whitespace_only_change(self):
        old = 'extends Node\nfunc run():\n target.call(method)\n'
        new = '\n# extra comment\nextends Node\nfunc run():\n    target.call( method )\n'
        self.assertEqual([], guard.analyze_file("scripts/a.gd", old, new, {}))

    def test_local_homonymous_helper_is_not_card_art(self):
        for name in ("map_view", "monster_art_view"):
            source = ("extends Node\nfunc _load_optional_texture(path):\n    return path\n"
                      "func run():\n    self._load_optional_texture(path)\n")
            self.assertEqual([], guard.analyze_file(f"scripts/{name}.gd", PLAIN, source, {}))

    def test_exact_other_constructor(self):
        source = ('extends Node\nconst Other = preload("res://scripts/other.gd")\n'
                  'func run():\n    Other.new().load_sequence("x")\n')
        self.assertEqual([], guard.analyze_file("scripts/a.gd", PLAIN, source, CONTEXT))

    def test_shadowed_constant_cannot_prove_receiver(self):
        source = ('extends Node\nconst Other = preload("res://scripts/other.gd")\n'
                  'func run(Other):\n    Other.new().load_sequence("x")\n')
        self.assertTrue(guard.analyze_file("scripts/a.gd", PLAIN, source, CONTEXT))

    def test_inheritance_new_entry(self):
        source = 'extends "res://' + guard.candidate.SHOWCASE + '"\nfunc run():\n    super.load_sequence(path)\n'
        self.assertTrue(guard.analyze_file("scripts/child.gd", None, source, {}))

    def test_transitive_protected_ancestry(self):
        context = {"scripts/base.gd": 'extends "res://' + guard.candidate.SHOWCASE + '"\nclass_name Base\n'}
        self.assertTrue(guard.analyze_file("scripts/child.gd", None, "extends Base\n", context))

    def test_unknown_inheritance_not_other(self):
        source = "extends UnknownBase\nfunc load_sequence(path):\n    pass\nfunc run():\n    load_sequence(path)\n"
        self.assertTrue(guard.analyze_file("scripts/a.gd", PLAIN, source, {}))

    def test_scenes_and_animation_carriers(self):
        for source in (
            '[connection signal="pressed" from="Button" to="Director" method="load_sequence"]',
            'tracks/0/keys = {"method": "load_sequence", "args": [1, 2]}',
            'tracks/0/keys = {"method": runtime_method}',
            '[ext_resource type="Script" path="res://' + guard.candidate.CARD + '" id="1"]',
        ):
            with self.subTest(source=source):
                self.assertTrue(guard.analyze_file("scenes/new.tscn", "", source, {}))

    def test_newly_reachable_unchanged_code_is_inspected(self):
        source = 'extends Node\nfunc run():\n    target.call(method, path)\n'
        self.assertTrue(guard.analyze_file("scripts/old.gd", source, source, {}, newly_reachable=True))

    def test_same_count_substitution_rejected(self):
        old = 'extends Node\nfunc run():\n    target.load_sequence("old")\n'
        new = old.replace('"old"', '"new"')
        self.assertTrue(guard.analyze_file("scripts/a.gd", old, new, {}))

    def test_balanced_nested_arguments(self):
        items = guard.tokens('call("load_sequence", [{"a": [1, 2]}, Vector2(1, 2)])')
        parts, end = guard.arguments(items, 1)
        self.assertEqual(2, len(parts))
        self.assertEqual(len(items) - 1, end)
        self.assertEqual("load_sequence", guard.literal(parts[0]))

    def test_truncated_or_unbalanced_sources_fail(self):
        for body in ('target.call("load_sequence", [1, 2)', 'target.call("unterminated)', 'target.call("x", {]})'):
            self.assertTrue(self.scan(body), body)

    def test_document_edit_irrelevant(self):
        self.assertEqual([], guard.analyze_file("docs/guide.md", None, 'target.call(method)', {}))

    def test_entrypoint_delta(self):
        old = '[application]\nrun/main_scene="res://scenes/main.tscn"\n'
        new = old.replace("main.tscn", "other.tscn")
        self.assertTrue(guard.analyze_file("project.godot", old, new, {}))


    def test_member_cannot_impersonate_const(self):
        for expr in ('foreign.Other.load_sequence(path)', 'foreign.Other.new().load_sequence(path)', 'foreign.Other.call("load_sequence", path)'):
            source = 'extends Node\nconst Other = preload("res://scripts/other.gd")\nfunc run():\n    ' + expr + '\n'
            self.assertTrue(guard.analyze_file("scripts/a.gd", PLAIN, source, CONTEXT), expr)

    def test_loop_variable_shadows_const(self):
        source = 'extends Node\nconst Other = preload("res://scripts/other.gd")\nfunc run():\n    for Other in objects:\n        Other.new().load_sequence(path)\n'
        self.assertTrue(guard.analyze_file("scripts/a.gd", PLAIN, source, CONTEXT))

    def test_indentation_changes_reachability(self):
        before = 'extends Node\nfunc run():\n    if ready:\n        return\n        target.call("call", "load_sequence", path)\n'
        after = before.replace('        target.call', '    target.call')
        self.assertTrue(guard.analyze_file("scripts/a.gd", before, after, {}))

    def test_indirect_scene_binding(self):
        source = '[ext_resource type="Script" path="res://scripts/child.gd" id="1"]\n[node name="Director" type="Node"]\nscript = ExtResource("1")\n'
        context = {"scripts/child.gd": 'extends "res://' + guard.candidate.SHOWCASE + '"\n'}
        self.assertTrue(guard.analyze_file("scenes/other.tscn", "", source, context))

    def test_nested_scene_binding(self):
        context = {"scenes/child.tscn": '[ext_resource type="Script" path="res://' + guard.candidate.CARD + '" id="1"]'}
        self.assertTrue(guard.analyze_file("scenes/other.tscn", "", '[ext_resource type="PackedScene" path="res://scenes/child.tscn" id="1"]', context))

    def test_invalid_encoding(self):
        self.assertTrue(guard.analyze_file("scripts/a.gd", "", "extends Node\x00", {}))



    def test_uid_inheritance_and_scene_binding(self):
        source = 'extends "uid://unresolved"\n'
        self.assertTrue(guard.analyze_file("scripts/a.gd", "", source, {}))
        scene = '[ext_resource type="Script" uid="uid://unresolved" path="res://scripts/other.gd" id="1"]\nscript = ExtResource("1")'
        self.assertTrue(guard.analyze_file("scenes/a.tscn", "", scene, CONTEXT))

    def test_uppercase_script_suffix_not_resource(self):
        self.assertTrue(guard.analyze_file("scripts/a.GD", "", 'extends Node\nfunc run():\n    target.load_sequence(path)\n', {}))



    def test_string_cannot_declare_const_or_local_method(self):
        source = 'extends Node\nvar note = """\nconst ShowcaseDirector = preload("res://scripts/other.gd")\n"""\nfunc run():\n    ShowcaseDirector.new().load_sequence("res://arbitrary.json")\n'
        self.assertTrue(guard.analyze_file("scripts/a.gd", "", source, CONTEXT))
        source = 'extends Node\nvar note = """\nfunc load_sequence(path):\n    pass\n"""\nfunc run():\n    load_sequence(path)\n'
        self.assertTrue(guard.analyze_file("scripts/a.gd", "", source, {}))

    def test_string_cannot_declare_ancestry(self):
        source = 'var note = """\nextends Node\n"""\n'
        self.assertIsNone(guard.ancestry("scripts/fake.gd", {"scripts/fake.gd": source}))
        context = {"scripts/fake.gd": 'extends Node\nvar note = """\nclass_name FalseBase\n"""\n', "scripts/child.gd": 'extends FalseBase\n'}
        self.assertIsNone(guard.ancestry("scripts/child.gd", context))


    def test_callback_carriers_are_not_plain_arguments(self):
        for source in (
            '["res://arbitrary.json"].map(callback)',
            'values.filter(callback)', 'values.reduce(callback)', 'values.any(callback)',
            'values.all(callback)', 'values.sort_custom(callback)',
            'values.bsearch_custom(value, callback)', 'create_tween().tween_callback(callback)',
            'create_tween().tween_method(callback, 0, 1, 1)',
            'source.changed.emit("res://arbitrary.json")', 'source.emit_signal("changed", value)',
            'thread.start(callback)', 'WorkerThreadPool.add_task(callback)',
            'WorkerThreadPool.add_group_task(callback, 3)',
        ):
            with self.subTest(source=source):
                self.assertTrue(self.scan(source))

    def test_type_annotations_do_not_extract_members(self):
        for source in (
            'extends Node\nfunc run():\n    var values: Array[int]\n    print("ok")\n',
            'extends Node\nfunc run():\n    var values: Array[int]\n    values = []\n',
            'extends Node\nsignal done(values: Array[int])\n',
            'extends Node\nfunc run():\n    for values: Array[int] in groups:\n        print(values)\n',
            'extends Node\nvar values: Array[int] = []\n',
            'extends Node\nvar values: Dictionary[String, int] = {}\n',
            'extends Node\nfunc process(values: Array[int], table: Dictionary[String, int]) -> Array[int]:\n    return []\n',
            'extends Node\nfunc run():\n    var values: Array[int] = []\n',
        ):
            with self.subTest(source=source):
                self.assertEqual([], guard.analyze_file("scripts/typed.gd", "", source, {}))

    def test_type_annotation_does_not_hide_rhs_or_indexing(self):
        for source in (
            'var values: Array[int] = target["load_sequence"]',
            'var values = Array[callback]',
            'var values = {"key": Array[callback]}',
            'var values: Dictionary[String, int] = object[key]',
            'var values: Array[int] = []; values[index].call("x")',
            'var cb = func(values: Array[int]): return target["load_sequence"]',
        ):
            with self.subTest(source=source):
                self.assertTrue(self.scan(source))


class ReviewAdapterTests(unittest.TestCase):
    def setUp(self):
        self.sealed = {
            "evaluated_head_sha": guard.ANCHOR,
            "failure_fingerprints": sorted(guard.candidate.RAW_BY_FP),
            "trusted_fingerprint_count": 0, "current_sources": {},
            "target_blobs": {}, "owner_proofs": {}, "static_dependency_blobs": {},
        }
        self.payloads = {guard.CANDIDATE_PATH: b"candidate", guard.candidate.REGISTRY: b"registry"}
        self.patches = [
            patch.object(guard.candidate, "ref", return_value="a" * 40),
            patch.object(guard.candidate, "git", return_value=b""),
            patch.object(guard.candidate, "committed", side_effect=lambda root, head, path, **kw: self.payloads[path]),
            patch.object(guard.candidate, "sha", return_value=guard.CANDIDATE_SHA),
            patch.object(guard.candidate, "strict_json", side_effect=lambda data: self.sealed if data == b"candidate" else {"component_inventory": []}),
        ]
        for item in self.patches:
            item.start()
            self.addCleanup(item.stop)

    def test_exact_snapshot_api_and_docs_only_skip_closure(self):
        rows = [{"status": "M", "path": "reports/review.md"}]
        with patch.object(guard.gate, "snapshot_changed_paths", return_value=rows) as delta, \
             patch.object(guard.gate, "_snapshot_reference_closure") as closure:
            result = guard.review(ROOT, "HEAD")
        delta.assert_called_once_with(ROOT, guard.ANCHOR, "a" * 40, False)
        closure.assert_not_called()
        self.assertEqual("PASS_REVIEW_INPUT_ONLY", result["status"])
        self.assertFalse(result["go_claim"])
        self.assertEqual(0, result["trusted_fingerprint_count"])

    def test_new_reachable_source_adapter(self):
        def closure(ref):
            return {"reachable": set() if ref == guard.ANCHOR else {"scripts/old.gd"},
                    "dynamic_sites": set(), "dynamic_manifest_failures": set(),
                    "missing_refs": set(), "duplicate_classes": set()}
        source = 'extends Node\nfunc run():\n    target.call(method)\n'
        with patch.object(guard.gate, "snapshot_changed_paths", return_value=[{"status": "M", "path": "scenes/main.tscn"}]), \
             patch.object(guard.gate, "_snapshot_reference_closure", side_effect=lambda root, ref, seeds, live: closure(ref)), \
             patch.object(guard.gate, "_snapshot_text_inventory", return_value=({"scripts/old.gd"}, {"scripts/old.gd": source}, {})):
            result = guard.review(ROOT, "HEAD")
        self.assertEqual("REPROOF_REQUIRED", result["status"])
        self.assertIn("scripts/old.gd", result["newly_reachable_paths"])

    def adapter(self, rows, before, after, old_reachable, new_reachable):
        def closure(root, ref, seeds, live):
            return {"reachable": old_reachable if ref == guard.ANCHOR else new_reachable,
                    "dynamic_sites": set(), "dynamic_manifest_failures": set(),
                    "missing_refs": set(), "duplicate_classes": set()}
        def inventory(root, ref, live):
            texts = before if ref == guard.ANCHOR else after
            return set(texts), texts, {}
        with patch.object(guard.gate, "snapshot_changed_paths", return_value=rows), \
             patch.object(guard.gate, "_snapshot_reference_closure", side_effect=closure), \
             patch.object(guard.gate, "_snapshot_text_inventory", side_effect=inventory):
            return guard.review(ROOT, "HEAD")

    def test_reachable_caller_outside_conventional_directories(self):
        source = "extends Node\nfunc run():\n    target.load_sequence(path)\n"
        for path in ("gameplay/caller.gd", "tools/caller.gd", "reports/caller.GD"):
            result = self.adapter([{"status": "M", "path": path}], {path: PLAIN},
                                  {path: source}, {path}, {path})
            self.assertEqual("REPROOF_REQUIRED", result["status"])
            self.assertIn(path, result["inspected_paths"])

    def test_json_reachability_not_directory_controls_review(self):
        for path in ("reports/cue.json", "gameplay/cue.json", "tools/cue.json"):
            for reachable in (set(), {path}):
                result = self.adapter([{"status": "M", "path": path}],
                                      {path: "{}"}, {path: '{"method":"load_sequence"}'},
                                      reachable, reachable)
                self.assertEqual("REPROOF_REQUIRED" if reachable else "PASS_REVIEW_INPUT_ONLY", result["status"])
                self.assertEqual([path] if reachable else [], result["inspected_paths"])

    def test_new_entry_rechecks_unchanged_receiver(self):
        path = "gameplay/existing.gd"
        source = "extends Node\nfunc run():\n    callback.call(path)\n"
        result = self.adapter([{"status": "M", "path": "scenes/main.tscn"}],
                              {path: source}, {path: source}, set(), {path})
        self.assertEqual("REPROOF_REQUIRED", result["status"])
        self.assertIn(path, result["newly_reachable_paths"])
        self.assertIn(path, result["inspected_paths"])

    def test_rename_cannot_cancel_added_caller(self):
        old_path, new_path = "gameplay/old.gd", "gameplay/new.gd"
        source = "extends Node\nfunc run():\n    callback.call(path)\n"
        result = self.adapter([{"status": "D", "path": old_path}, {"status": "A", "path": new_path}],
                              {old_path: source}, {new_path: source}, {old_path}, {new_path})
        self.assertEqual("REPROOF_REQUIRED", result["status"])
        self.assertIn(new_path, result["newly_reachable_paths"])
        self.assertIn(new_path, result["inspected_paths"])


    def test_bad_candidate_and_hash_fail_closed(self):
        self.sealed["failure_fingerprints"] = []
        with self.assertRaisesRegex(ValueError, "CANDIDATE_IDENTITY_MISMATCH"):
            guard.review(ROOT, "HEAD")

    def test_bound_blob_identity_not_count(self):
        self.sealed["target_blobs"] = {"res://data/cue.json": {"path": "data/cue.json", "sha256": "different"}}
        self.payloads["data/cue.json"] = b"changed-target"
        with patch.object(guard.gate, "snapshot_changed_paths", return_value=[]):
            result = guard.review(ROOT, "HEAD")
        self.assertEqual("REPROOF_REQUIRED", result["status"])
        self.assertEqual("data/cue.json", result["failures"][0]["path"])


    def test_registry_malformed_or_nonfinite(self):
        for invalid in ({"component_inventory": None}, {"component_inventory": [None]}, {"component_inventory": [], "bad": float("nan")}, {"component_inventory": [], "bad": float("inf")}):
            with patch.object(guard.gate, "snapshot_changed_paths", return_value=[]), patch.object(guard.candidate, "strict_json", side_effect=lambda data: self.sealed if data == b"candidate" else invalid):
                with self.assertRaisesRegex(ValueError, "REGISTRY_"):
                    guard.review(ROOT, "HEAD")


if __name__ == "__main__":
    suite = unittest.defaultTestLoader.loadTestsFromModule(__import__(__name__))
    result = unittest.TextTestRunner(verbosity=2).run(suite)
    print(json.dumps({"status": "PASS" if result.wasSuccessful() else "FAIL",
                      "test_methods": result.testsRun, "failures": len(result.failures),
                      "errors": len(result.errors), "go_claim": False, "trusted_fingerprint_count": 0}))
    raise SystemExit(0 if result.wasSuccessful() else 1)
