extends RefCounted
class_name V075CardCodexProjection

# Public definition projection only. Membership and numbers remain owned by the
# current registries; no game instance, action submission or legacy card catalog.
const Definitions := preload("res://scripts/v075/cards/v075_card_definition_registry.gd")
const Combat := preload("res://scripts/v075/combat/v075_combat_catalog.gd")
const Capabilities := preload("res://scripts/v075/combat/v075_combat_capability_catalog.gd")
const Facilities := preload("res://scripts/v074/facility/v074_facility_runtime_core.gd")
const Warehouse := preload("res://scripts/v074/warehouse/v074_warehouse_runtime_policy.gd")
const Tokens := preload("res://scripts/presentation/card_player_face_public_token_manifest_v1.gd")
const KEY_PREFIX := "current.card."
const FacilityTypes := preload("res://scripts/v074/facility/v074_facility_type_registry.gd")
# Labels translate authority enum values, never select or implement a rule.
const LABELS := {
	"factory": "工厂", "market": "市场", "warehouse": "仓库",
	"BUILD_NEW": "新建设施", "UPGRADE_OWN": "升级自己的设施", "REPAIR_OWN": "修复自己的设施",
	"DEPLOY_NEW": "部署新怪兽", "REFRESH_EXISTING": "刷新现有怪兽",
	"UPGRADE_EXISTING": "升级现有怪兽", "REPLACE_EXISTING": "替换现有怪兽",
	"assault_region": "突击区域", "assault_monster": "突击怪兽",
}


static func project(definition_id: String) -> Dictionary:
	var definition := Definitions.definition(definition_id)
	if definition.is_empty() or definition_id != definition_id.strip_edges():
		return {}
	var card_type := str(definition.card_type)
	var domain := Definitions.card_domain(card_type)
	var category: Dictionary = Tokens.CATEGORY_PRESENTATION.get(domain, {})
	var industry: Dictionary = Tokens.INDUSTRY_PRESENTATION.get(definition.primary_color, {})
	if category.is_empty() or industry.is_empty():
		return {}
	var level := int(definition.level)
	var title := str(LABELS.get(card_type, ""))
	var steps: Array[String] = []
	var modes: Array = []
	var profile: Dictionary = {}
	var authored: Dictionary = {}
	match domain:
		"facility":
			modes = Facilities.contract_snapshot().facility_action_modes
			steps.append("设施等级 %d；耐久上限 %d。" % [level, int((Combat.balance_defaults().facility_combat_max_hp_by_rank as Dictionary).get(str(level), 0))])
			if card_type == "warehouse":
				profile = Warehouse.rank_profile(level)
				steps.append("容量 %d；基础入库吞吐 %d；基础出库吞吐 %d。" % [int(profile.capacity), int(profile.ingress_throughput), int(profile.egress_throughput)])
		"monster":
			var family := Combat.monster_family_id_from_card_type(card_type)
			authored = Combat.monster_family(family)
			title = str(authored.get("legacy_display_name_zh", ""))
			profile = Combat.monster_rank_profile(family, level)
			modes = Capabilities.monster_card_modes()
			steps.append("生命 %d；护甲 %d；基础攻击 %d；侦测范围 %d 跳。" % [int(profile.max_hp), int(profile.armor), int(profile.basic_attack_damage), int(profile.base_detection_range_hops)])
		"military":
			var military := Combat.military_definition_id_from_card_type(card_type)
			authored = Combat.military_definition(military)
			title = str(authored.get("legacy_display_name_zh", ""))
			profile = Combat.military_rank_profile(military, level)
			modes = Capabilities.military_mission_kinds()
			steps.append("区域伤害预算 %d；对怪兽伤害 %d。" % [int(profile.region_damage_budget), int(profile.monster_damage)])
	if title.is_empty() or modes.is_empty():
		return {}
	var mode_labels: Array[String] = []
	for mode in modes:
		if not LABELS.has(mode): return {}
		mode_labels.append(str(LABELS[mode]))
	var action_text := "、".join(mode_labels)
	steps.push_front("类别能力：%s。" % action_text)
	var starter: bool = definition.origin_class == Definitions.ORIGIN_STARTER
	var origin_label := "起始牌" if starter else "标准牌"
	var conditions: Array[String] = ["%s · %s" % [origin_label, str(industry.label)]]
	var acquisition := "轨道获得" if bool(definition.track_spawn_allowed) else "合并升级获得"
	if starter:
		var contract := Definitions.registry_contract()
		if str(contract.starter_creation_phase) != "genesis_only": return {}
		acquisition = "开局配发"
		conditions.append("仅开局配发；不进入轨道。")
		if bool(contract.starter_standard_l1_merge_allowed):
			conditions.append("可与同合并家族的标准一级牌合并。")
		if not bool(contract.starter_zero_cost_privilege_inherited):
			conditions.append("合并后的标准牌不继承起始牌零资源费用。")
	var accent := Color(str(industry.color_value))
	var binding := {"registry_id": Definitions.REGISTRY_ID, "definition": definition, "profile": profile, "authored": authored, "modes": modes}
	var effect := "\n".join(steps)
	return {
		"valid": true, "index": -1, "card_name": definition_id,
		"display_name": "%s · %s %s · %s" % [str(industry.label), title, str(Tokens.RANK_LABEL_BY_RANK[level]), origin_label],
		"family_id": str(definition.merge_family_id), "family_name": title,
		"rank": level, "rank_label": str(Tokens.RANK_LABEL_BY_RANK[level]),
		"category_id": domain, "category_label": "%s · %s" % [str(category.label), origin_label],
		"industry_id": str(definition.primary_color), "industry_label": str(industry.label),
		"icon": str(category.icon_value), "accent": accent,
		"illustration_key": KEY_PREFIX + definition_id,
		"acquisition_cash": -1, "acquisition_cost_text": acquisition,
		"activation_cost_text": "资源费用：%d %s" % [int(definition.primary_asset_cost), str(industry.label)],
		"timing_text": origin_label, "target_text": action_text,
		"condition_texts": conditions, "effect_step_texts": steps,
		"duration_text": "等级 %d" % level,
		"counterability_text": "类别能力：%s" % action_text,
		"information_scope_text": "公开卡牌定义",
		"keyword_chips": [{"text": origin_label, "tooltip": acquisition, "accent": accent}],
		"short_effect_text": action_text, "full_effect_text": effect,
		"semantic_fingerprint": JSON.stringify(binding).sha256_text(),
		"dto_fingerprint": "", "family_ladder": [],
	}


static func illustration_path(definition_id: String) -> String:
	var definition := Definitions.definition(definition_id)
	if definition.is_empty(): return ""
	var domain := Definitions.card_domain(str(definition.card_type))
	if domain == "facility":
		return "res://assets/presentation/current_codex/%s.png" % FacilityTypes.commercial_art_key(str(definition.card_type))
	return str(Definitions.presentation_descriptor(definition_id).get("resource_path", ""))


static func illustration_texture(definition_id: String) -> Texture2D:
	var path := illustration_path(definition_id)
	if path.is_empty() or not ResourceLoader.exists(path, "Texture2D"): return null
	return ResourceLoader.load(path, "Texture2D") as Texture2D
