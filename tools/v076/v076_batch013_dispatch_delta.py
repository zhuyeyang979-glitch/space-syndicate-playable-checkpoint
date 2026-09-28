"""Non-authoritative Batch013 incremental dispatch review; never emits trust.

The frozen candidate establishes an anchor, not a permanent source-tree lock.
This deliberately bounded classifier rejects unsupported possible dispatch.
It is not a GDScript interpreter or evidence of a production/human test.
"""
from __future__ import annotations

import argparse
from dataclasses import dataclass
import json
from pathlib import Path, PurePosixPath
import re
from typing import Any

import v076_batch013_dynamic_binding_candidate as candidate
import v076_reuse_point_inertia_gate as gate

CANDIDATE_PATH = "reports/reuse/full_convergence/generation10/dynamic_batch013_binding_proposal_001/dynamic-binding-candidate.json"
CANDIDATE_SHA = "6d4d1030d14a0cb4f967b69665bba5cb0ca1ce9aa0fbb9f80b1aa7db5ffbb5c4"
ANCHOR = "e460096976ab188593ad59048929b2ca35277fc6"
PROTECTED = frozenset(candidate.SOURCES)
METHODS = frozenset(("load_sequence", "load_cue_catalog", "_load_optional_texture"))
REFLECTION = frozenset(("call", "callv", "call_deferred", "call_thread_safe",
                        "call_deferred_thread_group", "call_group", "call_group_flags",
                        "call_deferred_thread_group", "rpc", "rpc_id", "Callable",
                        "get", "get_indexed", "set", "set_indexed", "connect"))
MUTABLE_CONTEXT = frozenset(("set_script", "set_instance_base_type", "set_meta",
                            "take_over_path", "add_user_signal", "set_deferred"))
# Bounded carrier inventory, not a claim of complete Godot callback semantics.
CALLBACK_CARRIERS = frozenset(("map", "filter", "reduce", "any", "all", "sort_custom",
                              "bsearch_custom", "tween_callback", "tween_method",
                              "emit", "emit_signal", "start", "add_task", "add_group_task"))
# Only built-in ancestry, never a variable's type annotation, proves exact self.
BUILTIN_BASES = frozenset(("Node", "Node2D", "Node3D", "Control", "RefCounted",
                          "Resource", "CanvasLayer", "Panel", "VBoxContainer",
                          "HBoxContainer", "Button", "TextureRect", "Object"))
CODE_SUFFIXES = frozenset((".gd", ".tscn", ".scn", ".tres", ".res",
                          ".godot", ".cfg", ".json", ".gdextension"))
PAIRS = {"(": ")", "[": "]", "{": "}"}


@dataclass(frozen=True)
class Token:
    kind: str
    value: str
    offset: int
    raw: str = ""


def tokens(text: str) -> list[Token]:
    """Reuse the Gate lexer, adding delimiter/unterminated-string rejection."""
    spans, code = gate._lex_strings_and_code(text, hash_comments=True)
    result = []
    for start, end, value in spans:
        raw = text[start:end]
        quoted = raw[1:] if raw.startswith("&") else raw
        quote = quoted[:1]
        delimiter = quote * (3 if quoted.startswith(quote * 3) else 1)
        if quote not in ("'", '"') or len(quoted) < 2 * len(delimiter) or not quoted.endswith(delimiter):
            raise ValueError("UNTERMINATED_STRING")
        result.append(Token("string", value, start, raw))
    for match in re.finditer(r"[A-Za-z_][A-Za-z_0-9]*|[0-9]+|[^\s]", code):
        result.append(Token("code", match.group(), match.start()))
    result.sort(key=lambda item: item.offset)
    stack = []
    for item in result:
        if item.kind == "string":
            continue
        if item.value in PAIRS:
            stack.append(PAIRS[item.value])
        elif item.value in PAIRS.values():
            if not stack or stack.pop() != item.value:
                raise ValueError("UNBALANCED_DELIMITER")
    if stack:
        raise ValueError("UNBALANCED_DELIMITER")
    return result


def signature(items: list[Token]) -> tuple:
    # Raw escapes are retained: Gate's decoder is not full GDScript decoding.
    return tuple((t.kind, t.value, t.raw if "\\" in t.raw else "") for t in items)


def indent_shape(text: str, items: list[Token]) -> tuple[int, ...]:
    """Retain block structure while allowing equivalent tab/space widths."""
    stack, levels, depth, previous_line = [0], [], 0, -1
    for item in items:
        line_start = text.rfind("\n", 0, item.offset) + 1
        if line_start != previous_line and depth == 0:
            prefix = text[line_start:item.offset]
            indent = len(prefix.expandtabs(4)) - len(prefix.expandtabs(4).lstrip())
            if indent > stack[-1]:
                stack.append(indent)
            while indent < stack[-1]:
                stack.pop()
            if indent != stack[-1]:
                raise ValueError("INCONSISTENT_INDENTATION")
            levels.append(len(stack) - 1)
        previous_line = line_start
        if item.kind == "code":
            if item.value in PAIRS:
                depth += 1
            elif item.value in PAIRS.values():
                depth -= 1
    return tuple(levels)


def resource_ancestry(path: str, context: dict[str, str], seen: frozenset[str] = frozenset()) -> bool | None:
    if path.casefold().endswith(".gd"):
        return ancestry(path, context)
    if path in seen:
        return False
    if path not in context:
        return None
    found_unknown = False
    for item in tokens(context[path]):
        if item.kind != "string" or not item.value.startswith("res://"):
            continue
        target = item.value.removeprefix("res://")
        if not target.casefold().endswith((".gd", ".tscn", ".tres", ".scn", ".res")):
            continue
        result = resource_ancestry(target, context, seen | {path})
        if result is True:
            return True
        found_unknown |= result is None
    return None if found_unknown else False


def arguments(items: list[Token], opening: int) -> tuple[list[list[Token]], int]:
    if opening >= len(items) or items[opening].value != "(":
        raise ValueError("MISSING_CALL_ARGUMENTS")
    stack, parts, start = [")"], [], opening + 1
    for index in range(start, len(items)):
        item = items[index]
        if item.kind == "string":
            continue
        if item.value in PAIRS:
            stack.append(PAIRS[item.value])
        elif item.value in PAIRS.values():
            if not stack or stack.pop() != item.value:
                raise ValueError("UNBALANCED_ARGUMENTS")
            if not stack:
                if index > start or parts:
                    parts.append(items[start:index])
                return parts, index
        elif item.value == "," and len(stack) == 1:
            parts.append(items[start:index])
            start = index + 1
    raise ValueError("TRUNCATED_ARGUMENTS")


def literal(items: list[Token]) -> str | None:
    if len(items) == 1 and items[0].kind == "string":
        return None if "\\" in items[0].raw else items[0].value
    if items and items[0].value in ("StringName", "String") and len(items) > 2:
        parts, end = arguments(items, 1)
        if end == len(items) - 1 and len(parts) == 1:
            return literal(parts[0])
    if len(items) >= 3 and len(items) % 2 and all(t.value == "+" for t in items[1::2]):
        values = [literal([t]) for t in items[::2]]
        if all(value is not None for value in values):
            return "".join(values)
    return None


def code_matches(text: str, pattern: str, keyword: str):
    """Regex may capture literal values, but declaration keywords must be code."""
    _, masked = gate._lex_strings_and_code(text, hash_comments=True)
    matches = []
    for match in re.finditer(pattern, text, re.M):
        offset = text.find(keyword, match.start(), match.end())
        if offset >= 0 and masked[offset:offset + len(keyword)] == keyword:
            matches.append(match)
    return matches


def ancestry(path: str, context: dict[str, str], seen: frozenset[str] = frozenset()) -> bool | None:
    """Exact script ancestry only; mutable aliases/nodes remain unknown."""
    if path in PROTECTED:
        return True
    if path in seen or path not in context:
        return None
    clean = gate._gd_comments_masked_preserving_literals(context[path])
    bases = [m.group(1) for m in code_matches(clean, r"^\s*extends\s+([^\r\n]+)", "extends")]
    if len(bases) != 1:
        return None
    base = bases[0].strip()
    if base in BUILTIN_BASES:
        return False
    if re.fullmatch(r'''["']res://[^"']+["']''', base):
        target = base[1:-1].removeprefix("res://")
        return ancestry(target, context, seen | {path})
    paths = [p for p, text in context.items()
             if code_matches(gate._gd_comments_masked_preserving_literals(text),
                             r"^\s*class_name\s+" + re.escape(base) + r"\b", "class_name")]
    return ancestry(paths[0], context, seen | {path}) if len(paths) == 1 else None


def exact_constructor_receiver(items: list[Token], index: int, text: str,
                               context: dict[str, str]) -> bool | None:
    """Resolve immutable preload constants; never infer mutable variable type."""
    prefix = [t.value for t in items[:index]]
    name = None
    if len(prefix) >= 6 and prefix[-5:] == [".", "new", "(", ")", "."]:
        name = prefix[-6]
    elif len(prefix) >= 2 and prefix[-1] == ".":
        name = prefix[-2]
    name_index = len(prefix) - (6 if len(prefix) >= 6 and prefix[-5:] == [".", "new", "(", ")", "."] else 2)
    if name_index > 0 and prefix[name_index - 1] in (".", "$", "%"):
        return None
    if not name or not re.fullmatch(r"[A-Za-z_]\w*", name):
        return None
    # Require exactly one top-level const declaration; no function-local shadow.
    pattern = (r"(?m)^const\s+" + re.escape(name)
               + r'''\s*(?::=|=)\s*preload\(\s*["'](res://[^"']+)["']\s*\)\s*$''')
    bindings = [m.group(1) for m in code_matches(text, pattern, "const")]
    occurrences = re.findall(r"\b(?:var|const)\s+" + re.escape(name) + r"\b", text)
    if len(bindings) == 1 and len(occurrences) == 1:
        # Parameters can shadow constants even without a var declaration.
        if re.search(r"\bfunc\b[^\n]*\([^)]*\b" + re.escape(name) + r"\b", text) or re.search(r"\bfor\s+" + re.escape(name) + r"\b", text):
            return None
        return ancestry(bindings[0].removeprefix("res://"), context)
    return None


def annotation_brackets(text: str, items: list[Token]) -> set[int]:
    """Only declaration types exempt container brackets, never expressions."""
    values = [t.value for t in items]
    exempt: set[int] = set()

    def type_at(start: int) -> tuple[int, set[int]]:
        if start >= len(items) or items[start].kind != "code" or not re.fullmatch(r"[A-Za-z_]\w*", values[start]):
            raise ValueError("NOT_A_TYPE")
        name, end, found = values[start], start + 1, set()
        while end + 1 < len(items) and values[end] == "." and re.fullmatch(r"[A-Za-z_]\w*", values[end + 1]):
            end += 2
        if end < len(items) and values[end] == "[":
            arity = {"Array": 1, "Dictionary": 2}.get(name)
            if arity is None or end != start + 1:
                raise ValueError("NOT_A_CONTAINER_TYPE")
            found.add(end)
            end += 1
            for part in range(arity):
                if part:
                    if end >= len(items) or values[end] != ",":
                        raise ValueError("TYPE_ARITY")
                    end += 1
                end, nested = type_at(end)
                found.update(nested)
            if end >= len(items) or values[end] != "]":
                raise ValueError("TYPE_UNCLOSED")
            end += 1
        return end, found

    starts: list[tuple[int, set[str]]] = []
    for i, item in enumerate(items):
        if item.kind != "code":
            continue
        if item.value in ("var", "const", "for") and i + 2 < len(items) and values[i + 2] == ":":
            starts.append((i + 3, {"=", "in", ";"}))
        if item.value in ("func", "signal"):
            opening = i + 1
            if opening < len(items) and values[opening] != "(":
                opening += 1
            if opening >= len(items) or values[opening] != "(":
                continue
            parts, closing = arguments(items, opening)
            for part in parts:
                if len(part) >= 3 and part[0].kind == "code" and part[1].value == ":":
                    starts.append((items.index(part[2]), {"=", ",", ")"}))
            if values[closing + 1:closing + 3] == ["-", ">"]:
                starts.append((closing + 3, {":"}))
    for start, terminators in starts:
        try:
            end, found = type_at(start)
            # End-of-line declarations are allowed. The caller's later tokens
            # remain fully scanned; a type cannot hide any RHS expression.
            if end == len(items) or values[end] in terminators or (
                    "\n" in text[items[end - 1].offset + len(items[end - 1].raw or items[end - 1].value):items[end].offset]):
                exempt.update(found)
        except ValueError:
            continue
    return exempt


def analyze_file(path: str, before: str | None, after: str | None,
                 context: dict[str, str], *, newly_reachable: bool = False) -> list[dict[str, Any]]:
    failures: list[dict[str, Any]] = []

    def reject(code: str, detail: str, offset: int = 0) -> None:
        line, column = gate._source_line_column(after or "", offset)
        row = {"path": path, "line": line, "column": column, "code": code, "detail": detail}
        if row not in failures:
            failures.append(row)

    if after is None:  # Bound source/target deletion is checked by byte bindings.
        return failures
    if PurePosixPath(path).suffix.casefold() not in CODE_SUFFIXES:
        return failures
    try:
        if "\ufffd" in after or "\x00" in after:
            raise ValueError("INVALID_TEXT_ENCODING")
        new = tokens(after)
        old = tokens(before or "")
        if not newly_reachable and signature(new) == signature(old) and (not path.casefold().endswith(".gd") or indent_shape(after, new) == indent_shape(before or "", old)):
            return failures
    except ValueError as exc:
        reject("UNRESOLVED_PROTECTED_DISPATCH", str(exc))
        return failures
    for item in new:
        if item.kind == "string" and item.value.startswith("uid://"):
            reject("UNRESOLVED_PROTECTED_DISPATCH", "UID_RECEIVER_BINDING_REQUIRES_PROOF", item.offset)
    values = [t.value for t in new]
    if path == "project.godot":
        if gate._project_runtime_text(before or "") != gate._project_runtime_text(after):
            reject("AFFECTED_BINDING_REPROOF_REQUIRED", "PRODUCTION_ENTRYPOINT_CONTEXT_CHANGED")
        return failures
    if not path.casefold().endswith(".gd"):
        if "\ufffd" in after or after.startswith("RSRC"):
            reject("UNRESOLVED_PROTECTED_DISPATCH", "OPAQUE_RESOURCE")
            return failures
        # Scene/resource methods and script links are dispatch carriers, not prose.
        for item in new:
            if item.kind == "string" and (item.value in METHODS or
                    item.value.removeprefix("res://") in PROTECTED):
                reject("AFFECTED_BINDING_REPROOF_REQUIRED", "RESOURCE_DISPATCH_CARRIER", item.offset)
        for item in new:
            if item.kind == "string" and item.value.startswith("res://") and item.value.casefold().endswith((".gd", ".tscn", ".tres", ".scn", ".res")):
                if resource_ancestry(item.value.removeprefix("res://"), context) is not False:
                    reject("AFFECTED_BINDING_REPROOF_REQUIRED", "INDIRECT_RESOURCE_RECEIVER_CONTEXT", item.offset)
        if re.search(r'(?i)(?:method|callable|script/source|gdscript)\s*["\']?\s*[=:]', after):
            reject("UNRESOLVED_PROTECTED_DISPATCH", "RESOURCE_METHOD_CARRIER_REQUIRES_REVIEW")
        return failures

    self_state = ancestry(path, {**context, path: after})
    local_methods = {m.group(1) for m in code_matches(after, r"^func\s+([A-Za-z_]\w*)\s*\(", "func")}
    if self_state is True and path not in PROTECTED:
        reject("AFFECTED_BINDING_REPROOF_REQUIRED", "NEW_OR_CHANGED_PROTECTED_SUBCLASS")
    type_brackets = annotation_brackets(after, new)
    for index, item in enumerate(new):
        if item.kind == "string":
            # Loading a protected implementation changes the receiver graph.
            if item.value.removeprefix("res://") in PROTECTED:
                reject("AFFECTED_BINDING_REPROOF_REQUIRED", "PROTECTED_SCRIPT_REFERENCE", item.offset)
            continue
        word = item.value
        previous = values[index - 1] if index else ""
        following = values[index + 1] if index + 1 < len(new) else ""
        if previous in ("func", "signal"):
            continue
        if word in CALLBACK_CARRIERS and following == "(":
            reject("UNRESOLVED_PROTECTED_DISPATCH", "CALLBACK_CARRIER_REQUIRES_REVIEW:" + word, item.offset)
        if word in MUTABLE_CONTEXT and following == "(":
            reject("UNRESOLVED_PROTECTED_DISPATCH", "MUTABLE_RECEIVER_CONTEXT:" + word, item.offset)
        if word in METHODS:
            # Member extraction is as relevant as an immediate invocation.
            bare = previous != "."
            own = bare or (index >= 2 and values[index - 2] in ("self", "super"))
            different = own and self_state is False and word in local_methods
            if not different and exact_constructor_receiver(new, index, after, context) is not False:
                reject("AFFECTED_BINDING_REPROOF_REQUIRED", "PROTECTED_METHOD_REFERENCE:" + word, item.offset)
        if word in REFLECTION and following == "(":
            try:
                parts, _ = arguments(new, index + 1)
                position = {"Callable": 1, "call_group": 1, "call_group_flags": 2,
                            "rpc_id": 1}.get(word, 0)
                name = literal(parts[position]) if len(parts) > position else None
                own_receiver = previous != "." or (index >= 2 and values[index - 2] in ("self", "super"))
                receiver_state = self_state if own_receiver else exact_constructor_receiver(new, index, after, context)
                ambiguous_call = word in ("call", "callv", "call_deferred", "rpc", "rpc_id") and receiver_state is None
                if ambiguous_call:
                    reject("UNRESOLVED_PROTECTED_DISPATCH", "OBJECT_OR_CALLABLE_RECEIVER_UNKNOWN:" + word, item.offset)
                if word == "connect":
                    # Callable/member arguments are scanned themselves. Unknown
                    # stored callback wiring cannot be certified by signal name.
                    reject("UNRESOLVED_PROTECTED_DISPATCH", "SIGNAL_CALLBACK_REQUIRES_REVIEW", item.offset)
                elif name is None or name in METHODS | REFLECTION | MUTABLE_CONTEXT:
                    different = exact_constructor_receiver(new, index, after, context) is False
                    # Constructor resolution does not resolve Callable(target, name).
                    if not different or word == "Callable":
                        reject("UNRESOLVED_PROTECTED_DISPATCH", "REFLECTIVE_TARGET:" + word, item.offset)
            except ValueError as exc:
                reject("UNRESOLVED_PROTECTED_DISPATCH", str(exc), item.offset)
        if word == "[" and index not in type_brackets and index and (re.fullmatch(r"[A-Za-z_]\w*", previous) or previous in (")", "]")) and previous not in ("return", "in", "if", "elif", "while", "match", "const", "var"):
            reject("UNRESOLVED_PROTECTED_DISPATCH", "INDEXED_MEMBER_OR_CALLABLE_EXTRACTION", item.offset)
        if word == "]" and following == "(":
            reject("UNRESOLVED_PROTECTED_DISPATCH", "INDEXED_CALLABLE_INVOCATION", item.offset)
    return failures


def review(root: Path, head: str, *, include_worktree: bool = False) -> dict[str, Any]:
    head = candidate.ref(root, head)
    candidate.git(root, "merge-base", "--is-ancestor", ANCHOR, head)
    raw = candidate.committed(root, head, CANDIDATE_PATH, live=True)
    candidate.require(candidate.sha(raw) == CANDIDATE_SHA, "FROZEN_CANDIDATE_HASH_MISMATCH")
    sealed = candidate.strict_json(raw)
    candidate.require(sealed["evaluated_head_sha"] == ANCHOR and
                      sealed["failure_fingerprints"] == sorted(candidate.RAW_BY_FP) and
                      sealed["trusted_fingerprint_count"] == 0, "CANDIDATE_IDENTITY_MISMATCH")
    failures = []

    def payload(path: str) -> bytes:
        if include_worktree:
            local = root / path
            candidate.require(local.resolve().is_relative_to(root.resolve()) and
                              not local.is_symlink(), "PATH_ALIAS:" + path)
            return local.read_bytes()
        return candidate.committed(root, head, path)

    rows = gate.snapshot_changed_paths(root, ANCHOR, head, include_worktree)
    bound = list(sealed["current_sources"].values()) + list(sealed["target_blobs"].values())
    bound += [p["source_blob"] for p in sealed["owner_proofs"].values()]
    bound += list(sealed["static_dependency_blobs"].values())
    for row in bound:
        try:
            candidate.require(candidate.sha(payload(row["path"])) == row["sha256"],
                              "BOUND_BLOB_CHANGED")
        except (OSError, ValueError) as exc:
            failures.append({"path": row["path"], "code": "AFFECTED_BINDING_REPROOF_REQUIRED", "detail": str(exc)})
    registry = candidate.strict_json(payload(candidate.REGISTRY))
    candidate.require(isinstance(registry, dict) and isinstance(registry.get("component_inventory"), list) and
                      all(isinstance(row, dict) for row in registry["component_inventory"]), "REGISTRY_CONTAINER_INVALID")
    import math
    def finite(value):
        if isinstance(value, float):
            return math.isfinite(value)
        if isinstance(value, dict):
            return all(finite(v) for v in value.values())
        if isinstance(value, list):
            return all(finite(v) for v in value)
        return True
    candidate.require(finite(registry), "REGISTRY_NONFINITE_NUMBER")
    for path, source in sealed["current_sources"].items():
        matches = [r for r in registry["component_inventory"]
                   if r.get("path") == path or r.get("component_id") == source["registry_row"]["component_id"]]
        candidate.require(matches == [source["registry_row"]], "CONSUMER_IDENTITY_CHANGED:" + path)
        owner = source["registry_row"]["owner_component_id"]
        actual = candidate.validate_owner_rows(registry, matches[0], owner)
        candidate.require(actual == sealed["owner_proofs"][owner]["registry_row"], "OWNER_ROW_CHANGED")
    graph_rows = [row for row in rows
                  if PurePosixPath(row["path"]).suffix.casefold() in CODE_SUFFIXES]
    inspected: list[str] = []
    newly: list[str] = []
    if graph_rows:
        # Resource reachability is reused, not misrepresented as a method graph.
        seeds = ("project.godot", *PROTECTED, *candidate.WIRING)
        old_closure = gate._snapshot_reference_closure(root, ANCHOR, seeds, False)
        new_closure = gate._snapshot_reference_closure(root, head, seeds, include_worktree)
        _, old_texts, _ = gate._snapshot_text_inventory(root, ANCHOR, False)
        _, new_texts, _ = gate._snapshot_text_inventory(root, head, include_worktree)
        newly = sorted(new_closure["reachable"] - old_closure["reachable"])
        # Folder names never prove irrelevance. Consult both exact closures.
        reachable = old_closure["reachable"] | new_closure["reachable"]
        paths = {row["path"] for row in graph_rows if row["path"] in reachable} | set(newly)
        for field in ("dynamic_sites", "dynamic_manifest_failures", "missing_refs", "duplicate_classes"):
            for value in sorted(new_closure[field] - old_closure[field]):
                failures.append({"path": "production-reference-closure", "code": "REFERENCE_CONTEXT_REPROOF_REQUIRED",
                                 "detail": repr(value), "field": field})
        for path in sorted(paths):
            if path not in new_texts and path in new_closure["reachable"]:
                failures.append({"path": path, "code": "UNRESOLVED_PROTECTED_DISPATCH", "detail": "MISSING_OR_OPAQUE_NEW_SOURCE"})
                continue
            failures.extend(analyze_file(path, old_texts.get(path), new_texts.get(path),
                                         new_texts, newly_reachable=path in newly))
            inspected.append(path)
    return {"schema_version": "space_syndicate.v076.batch013.dispatch_delta_review.v1",
            "status": "PASS_REVIEW_INPUT_ONLY" if not failures else "REPROOF_REQUIRED",
            "anchor_head": ANCHOR, "evaluated_head_sha": head,
            "evaluated_tree_sha": candidate.ref(root, head + "^{tree}"),
            "include_worktree": include_worktree, "candidate_sha256": CANDIDATE_SHA,
            "exact_changed_paths": rows, "inspected_paths": inspected, "newly_reachable_paths": newly,
            "bound_blob_count": len(bound), "failures": failures,
            "go_claim": False, "trusted_fingerprint_count": 0, "formal_execution_count": 0,
            "limitations": ["Not integrated into Required Gate; grants no correction authority.",
                            "Changed dispatch-bearing files conservatively require local reproof.",
                            "Mutable aliases, arbitrary expressions and complex callbacks remain unknown.",
                            "Frozen anchor census is not a whole-program reflection-completeness proof."]}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project", type=Path, default=Path("."))
    parser.add_argument("--head", default="HEAD")
    parser.add_argument("--include-worktree", action="store_true")
    args = parser.parse_args()
    try:
        result = review(args.project.resolve(), args.head, include_worktree=args.include_worktree)
    except (OSError, ValueError, KeyError, UnicodeError) as exc:
        result = {"status": "REPROOF_REQUIRED", "failures": [str(exc)],
                  "go_claim": False, "trusted_fingerprint_count": 0, "formal_execution_count": 0}
    print(json.dumps(result, sort_keys=True, ensure_ascii=False))
    return 0 if result["status"] == "PASS_REVIEW_INPUT_ONLY" else 1


if __name__ == "__main__":
    raise SystemExit(main())
