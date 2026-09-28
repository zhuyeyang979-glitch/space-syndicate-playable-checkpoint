extends Control
class_name CardUI

signal card_double_clicked(card_data: Dictionary)
signal card_clicked(card_data: Dictionary)

@export var cost_text: String = "3"
@export var card_name: String = "轨道融资"
@export_multiline var effect_text: String = "提升一座城市的现金流。"
@export var card_type: String = "经济"
@export var stats_text: String = "I"
@export var accent_color: Color = Color(0.45, 0.65, 0.95, 1.0)
@export var presentation_mode: String = "full"

const PRESENTATION_MINI_HAND := "mini_hand"
const PRESENTATION_DOCK_MINI := "dock_mini"
const PRESENTATION_INSPECTOR_FULL := "inspector_full"
const PRESENTATION_CODEX_FULL := "codex_full"
const CARD_FEEL_V3_STATE_KEYS := ["hovered", "selected", "dragging", "pressed", "returning", "disabled", "drop_valid", "drop_invalid", "resolving"]
const DEFAULT_CARD_THEME: Theme = preload("res://themes/GameTheme.tres")
const PREMIUM_CARD_THEME: Theme = preload("res://themes/CardUISkinLabTheme.tres")
const PRESENTATION_ASSET_CATALOG: CardIllustrationCatalogResource = preload("res://resources/presentation/alpha01_card_illustration_catalog.tres")
const ALLOWED_ILLUSTRATION_PREFIXES := [
	"res://assets/art/cards/",
	"res://assets/third_party/game_icons_ccby/",
	"res://assets/third_party/superpowers_cc0/",
]

var _card_data: Dictionary = {}
var _interaction_state: Dictionary = {
	"hovered": false,
	"selected": false,
	"dragging": false,
	"pressed": false,
	"returning": false,
	"disabled": false,
	"drop_valid": true,
	"drop_invalid": false,
	"resolving": false,
}

@onready var cost_label: Label = %CostLabel
@onready var name_label: Label = %NameLabel
@onready var commercial_frame_texture: NinePatchRect = get_node_or_null("%CommercialFrameTexture") as NinePatchRect
@onready var commercial_accent_strip: ColorRect = get_node_or_null("%CommercialAccentStrip") as ColorRect
@onready var route_glyph_badge: PanelContainer = get_node_or_null("%RouteGlyphBadge") as PanelContainer
@onready var route_glyph_label: Label = get_node_or_null("%RouteGlyphLabel") as Label
@onready var art_panel: PanelContainer = %ArtPanel
@onready var art_view: Control = get_node_or_null("%ArtView") as Control
@onready var illustration_layer: SpaceSyndicateCardIllustrationLayer = get_node_or_null("%IllustrationLayer") as SpaceSyndicateCardIllustrationLayer
@onready var art_label: Label = %ArtLabel
@onready var keyword_chip_rail: HFlowContainer = %KeywordChipRail
@onready var effect_label: Label = %EffectLabel
@onready var type_label: Label = %TypeLabel
@onready var stat_label: Label = %StatLabel

func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_make_descendants_mouse_transparent()
	_apply_data()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_apply_density_for_size()


func set_card_data(data: Dictionary) -> void:
	_card_data = data.duplicate(true)
	cost_text = str(data.get("cost", data.get("price", data.get("play_cost", cost_text))))
	card_name = str(data.get("name", card_name))
	effect_text = str(data.get("effect", data.get("text", data.get("description", effect_text))))
	card_type = str(data.get("type", data.get("category", card_type)))
	stats_text = str(data.get("rank", data.get("stats", stats_text)))
	presentation_mode = str(data.get("presentation", data.get("display_mode", presentation_mode)))
	if data.has("accent") and data["accent"] is Color:
		accent_color = data["accent"]
	elif data.has("accent") and data["accent"] is String and str(data["accent"]).begins_with("#"):
		accent_color = Color(str(data["accent"]))
	else:
		accent_color = _accent_for_type(card_type)
	_apply_data()


func _make_descendants_mouse_transparent() -> void:
	for child in get_children():
		_set_descendant_mouse_filter_recursive(child)


func _set_descendant_mouse_filter_recursive(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_set_descendant_mouse_filter_recursive(child)


func get_card_data() -> Dictionary:
	return _card_data.duplicate(true)


func set_interaction_state(state: Dictionary) -> void:
	_interaction_state = {
		"hovered": bool(state.get("hovered", false)),
		"selected": bool(state.get("selected", false)),
		"dragging": bool(state.get("dragging", false)),
		"pressed": bool(state.get("pressed", false)),
		"returning": bool(state.get("returning", false)),
		"disabled": bool(state.get("disabled", false)),
		"drop_valid": bool(state.get("drop_valid", true)),
		"drop_invalid": bool(state.get("drop_invalid", false)),
		"resolving": bool(state.get("resolving", false)),
		"tokens": state.get("tokens", []),
	}
	set_meta("card_interaction_state", _interaction_state.duplicate(true))
	set_meta("card_visual_state", _card_visual_state_label())
	_apply_frame_style()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			if mouse_event.double_click:
				card_double_clicked.emit(get_card_data())
			else:
				card_clicked.emit(get_card_data())
			accept_event()


func _apply_data() -> void:
	if not is_node_ready():
		return
	theme = PREMIUM_CARD_THEME if _is_premium_skin() else DEFAULT_CARD_THEME
	var display_type := _player_facing_type_label(card_type)
	var hand_mini := _is_mini_hand_card()
	var dock_mini := _is_dock_mini_card()
	var inspector_full := _is_inspector_full_card()
	var type_glyph := _card_type_glyph(display_type)
	# A production hand card has a narrow header. Runtime cost descriptions can
	# be explanatory sentences (for example, "现金 4；打出免费"); putting that
	# whole sentence in the cost badge makes the HBox consume the name column and
	# leaves the card looking blank/garbled. Keep the full source value for the
	# tooltip and inspector, but use one compact, typed token in hand density.
	cost_label.text = _compact_cost_text() if hand_mini else cost_text
	name_label.text = _short_card_text(card_name, 12) if hand_mini else card_name
	effect_label.text = _dock_effect_line() if dock_mini else (_mini_effect_line() if hand_mini else (_inspector_full_effect_text() if inspector_full else effect_text))
	type_label.text = display_type if dock_mini else (_mini_route_text(display_type) if hand_mini else (_inspector_full_route_text(display_type) if inspector_full else display_type))
	type_label.tooltip_text = _mini_route_text(display_type) if hand_mini else display_type
	stat_label.text = _mini_rank_text() if hand_mini else stats_text
	if route_glyph_label != null:
		route_glyph_label.text = type_glyph
		route_glyph_label.tooltip_text = "牌型：%s" % display_type
	if route_glyph_badge != null:
		route_glyph_badge.tooltip_text = "牌型：%s" % display_type
	tooltip_text = "%s\n%s\n%s" % [card_name, display_type, effect_text]
	art_label.text = _mini_status_text() if hand_mini else (_inspector_status_text() if inspector_full else _art_hint_for_type(card_type))
	_apply_card_art(display_type, hand_mini)
	if art_view != null:
		art_label.text = _short_card_text(_mini_status_text(), 10) if hand_mini else ""
	# Dedicated miniature semantics are in the existing rows, not on the art.
	art_label.visible = not dock_mini
	if dock_mini:
		art_label.text = ""
	_render_keyword_chips(hand_mini, inspector_full)
	_make_descendants_mouse_transparent()
	set_meta("card_presentation_spec", _presentation_spec())
	set_meta("card_primary_action_label", _primary_action_label())
	set_meta("card_type_glyph", type_glyph)
	_apply_density_for_size()
	_apply_frame_style()


func _apply_frame_style() -> void:
	if not is_node_ready():
		return
	var state_accent := _interaction_accent()
	var state_border_width := _interaction_border_width()
	var frame := get_node_or_null("CardFrame") as PanelContainer
	if frame != null:
		var frame_style := StyleBoxFlat.new()
		var base_fill := Color("#030914") if _is_premium_skin() else Color("#020617")
		frame_style.bg_color = base_fill.lerp(state_accent, _interaction_fill_weight())
		frame_style.border_color = Color("#334155").lerp(state_accent, _interaction_border_weight())
		frame_style.set_border_width_all(state_border_width)
		frame_style.set_corner_radius_all(9 if _is_premium_skin() else (7 if _is_mini_hand_card() else 8))
		if _is_premium_skin():
			frame_style.shadow_color = Color(0.0, 0.02, 0.06, 0.82)
			frame_style.shadow_size = 12 if _is_mini_hand_card() else 18
			frame_style.shadow_offset = Vector2(0, 8)
		frame.add_theme_stylebox_override("panel", frame_style)
	_apply_commercial_frame_texture()
	var art_style := StyleBoxFlat.new()
	art_style.bg_color = Color(state_accent.r, state_accent.g, state_accent.b, 0.42 if _is_mini_hand_card() else 0.28)
	art_style.border_color = Color(state_accent.r, state_accent.g, state_accent.b, 0.82)
	art_style.border_width_left = 1
	art_style.border_width_top = 1
	art_style.border_width_right = 1
	art_style.border_width_bottom = 1
	art_style.corner_radius_top_left = 8
	art_style.corner_radius_top_right = 8
	art_style.corner_radius_bottom_left = 8
	art_style.corner_radius_bottom_right = 8
	art_panel.add_theme_stylebox_override("panel", art_style)
	var cost_badge := get_node_or_null("CardFrame/CardMargin/CardRows/Header/CostBadge") as PanelContainer
	if cost_badge != null:
		var cost_style := StyleBoxFlat.new()
		cost_style.bg_color = Color("#020617").lerp(state_accent, 0.24)
		cost_style.border_color = state_accent
		cost_style.set_border_width_all(1)
		cost_style.set_corner_radius_all(5)
		cost_badge.add_theme_stylebox_override("panel", cost_style)
	if route_glyph_badge != null:
		var glyph_style := StyleBoxFlat.new()
		glyph_style.bg_color = Color("#020617").lerp(state_accent, 0.34)
		glyph_style.border_color = state_accent.lightened(0.12)
		glyph_style.set_border_width_all(1)
		glyph_style.set_corner_radius_all(6)
		route_glyph_badge.add_theme_stylebox_override("panel", glyph_style)
	modulate = Color(0.58, 0.64, 0.72, 0.82) if bool(_interaction_state.get("disabled", false)) else Color.WHITE


func _apply_commercial_frame_texture() -> void:
	if commercial_frame_texture == null:
		return
	var frame_key := StringName(str(_card_data.get("card_frame_key", "")).strip_edges())
	var texture := PRESENTATION_ASSET_CATALOG.resource_for_asset_key(frame_key) as Texture2D \
		if frame_key != StringName() else null
	commercial_frame_texture.texture = texture
	commercial_frame_texture.visible = texture != null
	commercial_frame_texture.modulate = _commercial_frame_tint(frame_key)
	if commercial_accent_strip != null:
		commercial_accent_strip.visible = frame_key != StringName()
		commercial_accent_strip.color = accent_color
	set_meta("commercial_card_frame_key", str(frame_key))
	set_meta("commercial_card_frame_active", texture != null)


func _commercial_frame_tint(frame_key: StringName) -> Color:
	match frame_key:
		&"card.frame.normal":
			return Color("#263445")
		&"card.frame.commodity":
			return Color("#98a3b3")
		&"card.frame.bound_action":
			return Color("#111c2d")
	return Color.WHITE


func _apply_density_for_size() -> void:
	if not is_node_ready():
		return
	var hand_mini := _is_mini_hand_card()
	var dock_mini := _is_dock_mini_card()
	var inspector_full := _is_inspector_full_card()
	var codex_full := _is_codex_full_card()
	var spacious_full := inspector_full or codex_full
	var is_mini_card := hand_mini or (not spacious_full and (size.x <= 94.0 or size.y <= 118.0))
	var compact := is_mini_card or (not spacious_full and (size.x <= 122.0 or size.y <= 150.0))
	var frame := get_node_or_null("CardFrame") as Control
	if frame != null:
		frame.clip_contents = true
	var margin := get_node_or_null("CardFrame/CardMargin") as MarginContainer
	if margin != null:
		var margin_value := 3 if is_mini_card else (9 if codex_full else (8 if inspector_full else (5 if compact else 8)))
		margin.add_theme_constant_override("margin_left", margin_value)
		margin.add_theme_constant_override("margin_top", margin_value)
		margin.add_theme_constant_override("margin_right", margin_value)
		margin.add_theme_constant_override("margin_bottom", margin_value)
	var rows := get_node_or_null("CardFrame/CardMargin/CardRows") as VBoxContainer
	if rows != null:
		rows.add_theme_constant_override("separation", 2 if is_mini_card else (7 if codex_full else (6 if inspector_full else (3 if compact else 6))))
	var cost_badge := get_node_or_null("CardFrame/CardMargin/CardRows/Header/CostBadge") as Control
	if cost_badge != null:
		cost_badge.custom_minimum_size = Vector2(20, 18) if is_mini_card else (Vector2(22, 20) if compact else Vector2(28, 26))
		cost_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if hand_mini else Control.SIZE_FILL
	var header := get_node_or_null("CardFrame/CardMargin/CardRows/Header") as HBoxContainer
	if header != null:
		header.add_theme_constant_override("separation", 3 if hand_mini else (6 if not compact else 4))
	if name_label != null:
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if route_glyph_badge != null:
		route_glyph_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if hand_mini else Control.SIZE_FILL
	if cost_label != null:
		cost_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if hand_mini else Control.SIZE_FILL
	if route_glyph_label != null:
		route_glyph_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if hand_mini else Control.SIZE_FILL
	if route_glyph_badge != null:
		route_glyph_badge.custom_minimum_size = Vector2(18, 18) if is_mini_card else (Vector2(21, 20) if compact else Vector2(24, 26))
	# dock_mini is the production hand face, not a debug thumbnail.  It must
	# retain a readable art cue and semantic rows without requiring Hover.
	# Keep the smaller hand density for narrow cards, but reserve explicit room
	# for the target/legal chips below the art.
	var dock_art_height := clampf(size.y - 108.0, 12.0, 48.0)
	art_panel.custom_minimum_size = Vector2(0, dock_art_height if dock_mini else (30 if hand_mini else (104 if codex_full else (58 if inspector_full else (28 if is_mini_card else (42 if compact else 70))))))
	if keyword_chip_rail != null:
		# The previous dock_mini branch hid every chip, making target and
		# legality hover-only.  Keep a compact two-chip rail; the helper below
		# prioritizes target and state entries from the existing semantic payload.
		keyword_chip_rail.visible = true
		keyword_chip_rail.custom_minimum_size = Vector2(0, 18 if dock_mini else (18 if hand_mini else (22 if compact else 24)))
		keyword_chip_rail.add_theme_constant_override("h_separation", 3 if hand_mini else 4)
		keyword_chip_rail.add_theme_constant_override("v_separation", 1 if hand_mini else 2)
	effect_label.custom_minimum_size = Vector2(0, 16 if dock_mini else (34 if hand_mini else (96 if codex_full else (92 if inspector_full else (34 if is_mini_card else (42 if compact else 58))))))
	effect_label.max_lines_visible = 1 if dock_mini else (3 if hand_mini else (5 if codex_full else (7 if inspector_full else (3 if is_mini_card else (3 if compact else 4)))))
	effect_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effect_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	stat_label.custom_minimum_size = Vector2(22, 0) if is_mini_card else (Vector2(26, 0) if compact else Vector2(36, 0))
	var font_size := 10 if hand_mini else (12 if spacious_full else (10 if is_mini_card else (11 if compact else 15)))
	cost_label.add_theme_font_size_override("font_size", font_size)
	if route_glyph_label != null:
		route_glyph_label.add_theme_font_size_override("font_size", font_size)
	name_label.add_theme_font_size_override("font_size", font_size + (2 if dock_mini else (1 if hand_mini else 0)))
	art_label.add_theme_font_size_override("font_size", 8 if hand_mini else font_size)
	effect_label.add_theme_font_size_override("font_size", font_size)
	type_label.add_theme_font_size_override("font_size", font_size)
	type_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if dock_mini else TextServer.OVERRUN_NO_TRIMMING
	stat_label.add_theme_font_size_override("font_size", font_size)


func _compact_cost_text() -> String:
	var clean := cost_text.strip_edges()
	if clean.is_empty():
		return "—"
	if clean.contains("免费") and not clean.contains("0"):
		return "免费"
	var digits := RegEx.new()
	if digits.compile("\\d+(?:\\.\\d+)?") == OK:
		var match := digits.search(clean)
		if match != null:
			return match.get_string()
	return _short_card_text(clean, 2)


func _art_hint_for_type(value: String) -> String:
	return _player_facing_type_label(value)


func _apply_card_art(display_type: String, hand_mini: bool) -> void:
	_apply_external_illustration()
	if art_view == null or not art_view.has_method("set_card"):
		return
	var kind := str(_card_data.get("kind", _card_data.get("card_kind", card_type))).strip_edges()
	if kind == "":
		kind = card_type
	var route := str(_card_data.get("route", _card_data.get("family", display_type))).strip_edges()
	art_view.call("set_card", card_name, kind, route, accent_color, _rank_number(), hand_mini, _art_stats_text(display_type), not _is_dock_mini_card())
	art_view.set_meta("card_face_visual_anchor", true)


func _apply_external_illustration() -> void:
	if illustration_layer == null:
		return
	set_meta("external_illustration_active", false)
	set_meta("authored_illustration_active", false)
	set_meta("illustration_fallback_reason", "no_external_asset")
	set_meta("illustration_visual_source_id", "")
	set_meta("illustration_source_type", "")
	illustration_layer.clear_illustration()
	if art_view != null:
		art_view.visible = true
	var illustration_key := StringName(str(_card_data.get("illustration_key", "")).strip_edges())
	if illustration_key != StringName():
		var activated := illustration_layer.set_illustration_key(illustration_key, accent_color)
		if not activated:
			set_meta("illustration_fallback_reason", "key_unavailable")
			_warn_illustration_fallback("CardUI could not resolve an approved illustration key; semantic art remains active.")
			return
		illustration_layer.visible = true
		if art_view != null:
			art_view.visible = false
		set_meta("external_illustration_active", true)
		set_meta("authored_illustration_active", illustration_layer.is_authored_key(illustration_key))
		set_meta("illustration_fallback_reason", "")
		return
	var illustration_path := str(_card_data.get("illustration_path", "")).strip_edges()
	if illustration_path == "":
		return
	var profile_variant: Variant = _card_data.get("illustration_profile", {})
	var profile: Dictionary = profile_variant if profile_variant is Dictionary else {}
	if not _is_allowed_illustration_path(illustration_path, profile):
		set_meta("illustration_fallback_reason", "path_not_allowed")
		_warn_illustration_fallback("CardUI rejected an illustration outside the approved card-art sources.")
		return
	if not ResourceLoader.exists(illustration_path, "Texture2D"):
		set_meta("illustration_fallback_reason", "missing_texture")
		_warn_illustration_fallback("CardUI could not load an approved card illustration; procedural art remains active.")
		return
	var texture_resource := load(illustration_path) as Texture2D
	if texture_resource == null:
		set_meta("illustration_fallback_reason", "invalid_texture")
		_warn_illustration_fallback("CardUI received an invalid approved card illustration; procedural art remains active.")
		return
	illustration_layer.set_illustration(texture_resource, accent_color, profile)
	illustration_layer.visible = true
	if art_view != null:
		art_view.visible = false
	set_meta("external_illustration_active", true)
	set_meta("authored_illustration_active", true)
	set_meta("illustration_fallback_reason", "")
	set_meta("illustration_visual_source_id", str(profile.get("visual_source_id", "")))
	set_meta("illustration_source_type", str(profile.get("source_type", "")))


func _is_allowed_illustration_path(path: String, profile: Dictionary) -> bool:
	if not path.begins_with("res://") or path.contains("\\"):
		return false
	for segment_variant in path.trim_prefix("res://").split("/"):
		var segment := str(segment_variant)
		if segment == "." or segment == "..":
			return false
	var prefix_allowed := false
	for prefix_variant in ALLOWED_ILLUSTRATION_PREFIXES:
		if path.begins_with(str(prefix_variant)):
			prefix_allowed = true
			break
	if not prefix_allowed:
		return false
	if path.begins_with("res://assets/third_party/"):
		return str(profile.get("source_type", "")) == "open_source_placeholder" and str(profile.get("visual_source_id", "")).strip_edges() != ""
	return true


func _warn_illustration_fallback(message: String) -> void:
	if bool(_card_data.get("illustration_silent_fallback", false)):
		return
	push_warning(message)


func _rank_number() -> int:
	var rank := stats_text.strip_edges().to_upper()
	match rank:
		"I":
			return 1
		"II":
			return 2
		"III":
			return 3
		"IV":
			return 4
	var parsed := int(rank)
	return maxi(1, parsed)


func _art_stats_text(display_type: String) -> String:
	var chips := _card_keyword_entries()
	var parts: Array[String] = [display_type]
	for entry_variant in chips:
		var entry: Dictionary = entry_variant if entry_variant is Dictionary else {}
		var text := str(entry.get("text", "")).strip_edges()
		if text != "":
			parts.append(text)
		if parts.size() >= 4:
			break
	return "｜".join(parts)


func _player_facing_type_label(value: String) -> String:
	var trimmed := value.strip_edges()
	if trimmed.is_empty():
		return "行动"
	match trimmed:
		"怪兽", "怪兽牌", "怪兽与军队单位牌":
			return "怪兽"
		"设施", "公共设施", "设施牌", "公共设施牌":
			return "公共设施"
		"订单", "订单牌":
			return "订单"
		"供货", "供货牌":
			return "供货"
		"反制", "反制牌", "玩家互动与反制牌":
			return "反制"
		"商品牌":
			return "商品"
		"条件式供需牌":
			return "供需"
		"金融":
			return "金融"
		"经济":
			return "经济"
		"情报":
			return "情报"
		"军队":
			return "军队"
		"合约":
			return "合约"
		"商品":
			return "商品"
		"天气":
			return "天气"
		"商路":
			return "商路"
		"互动":
			return "互动"
		"行动":
			return "行动"
	var normalized := trimmed.to_lower()
	match normalized:
		"monster", "monster_bound_action":
			return "怪兽"
		"facility", "public_facility", "infrastructure":
			return "公共设施"
		"order", "demand_order":
			return "订单"
		"supply", "global_supply":
			return "供货"
		"counter", "counterplay", "reaction":
			return "反制"
		"finance", "financial", "futures":
			return "金融"
		"economy", "economic":
			return "经济"
		"intel", "intelligence", "intel_supply":
			return "情报"
		"military", "force", "military_force", "military_command":
			return "军队"
		"contract", "pact", "contract_route":
			return "合约"
		"goods", "product", "commodity":
			return "商品"
		"weather", "weather_control":
			return "天气"
		"route", "trade", "trade_route":
			return "商路"
		"interaction", "direct_interaction":
			return "互动"
		"action", "card", "skill":
			return "行动"
	if _contains_cjk(trimmed):
		return trimmed
	return "行动"


func _card_type_glyph(display_type: String) -> String:
	match display_type:
		"怪兽":
			return "兽"
		"公共设施":
			return "站"
		"订单":
			return "需"
		"供货":
			return "供"
		"反制":
			return "反"
		"供需":
			return "流"
		"金融":
			return "¥"
		"经济":
			return "城"
		"情报":
			return "讯"
		"军队":
			return "军"
		"合约":
			return "约"
		"商品":
			return "货"
		"天气":
			return "气"
		"商路":
			return "路"
		"互动":
			return "拆"
	return "行"


func _contains_cjk(value: String) -> bool:
	for index in range(value.length()):
		var code := value.unicode_at(index)
		if code >= 0x4e00 and code <= 0x9fff:
			return true
	return false


func _is_mini_hand_card() -> bool:
	var normalized := presentation_mode.strip_edges().to_lower()
	return normalized == PRESENTATION_DOCK_MINI \
		or normalized == "mini_hand" or normalized == "hand_mini" or normalized == "mini"


func _is_dock_mini_card() -> bool:
	return presentation_mode.strip_edges().to_lower() == PRESENTATION_DOCK_MINI


func _is_inspector_full_card() -> bool:
	var normalized := presentation_mode.strip_edges().to_lower()
	return normalized == PRESENTATION_INSPECTOR_FULL or normalized == "full_inspector" or normalized == "inspector"


func _is_codex_full_card() -> bool:
	var normalized := presentation_mode.strip_edges().to_lower()
	return normalized == PRESENTATION_CODEX_FULL or normalized == "codex"


func _presentation_spec() -> String:
	if _is_mini_hand_card():
		return "MiniCard"
	if _is_inspector_full_card():
		return "inspector_full"
	if _is_codex_full_card():
		return "codex_full"
	return "full"


func _dock_effect_line() -> String:
	# Preserve every clause of the existing short effect and the original full
	# tooltip. Do not prepend another type/use-case label inside this small row.
	var line := str(_card_data.get("summary", _card_data.get("short_effect", effect_text))).replace("\n", " ").strip_edges()
	return _short_card_text(line, 48) if not line.is_empty() else _card_use_case_text()


func _mini_effect_line() -> String:
	var explicit := str(_card_data.get("summary", _card_data.get("short_effect", ""))).strip_edges()
	var use_case := _card_use_case_text()
	if explicit != "":
		return _short_card_text(_effect_with_use_case_prefix(use_case, explicit), 48)
	var effect := effect_text.replace("\n", " ").strip_edges()
	if effect == "":
		return _short_card_text("%s｜点选查看详情" % use_case, 48) if use_case != "" else "点选查看详情"
	return _short_card_text(_effect_with_use_case_prefix(use_case, effect), 48)


func _render_keyword_chips(hand_mini: bool, inspector_full: bool) -> void:
	if keyword_chip_rail == null:
		return
	_clear_children(keyword_chip_rail)
	var entries := _card_keyword_entries()
	var dock_mini := _is_dock_mini_card()
	if dock_mini:
		# Match the two semantic roles separately. A use-case containing
		# "目标" must not displace the actual target or legality state.
		var prioritized: Array = []
		for field in ["target_type", "legality_state"]:
			var expected := str(_card_data.get(field, "")).strip_edges()
			if expected.is_empty():
				continue
			for entry_variant in entries:
				if entry_variant is Dictionary and str((entry_variant as Dictionary).get("text", "")).strip_edges() == expected:
					_append_keyword_entry_if_new(prioritized, entry_variant as Dictionary)
					break
		if not prioritized.is_empty():
			entries = prioritized
		else:
			entries = entries.slice(0, 2)
	var limit := 2 if dock_mini else (4 if hand_mini else (8 if inspector_full else 6))
	for index in range(mini(limit, entries.size())):
		var entry := entries[index] as Dictionary
		_add_keyword_chip(entry, hand_mini)
	set_meta("card_keyword_chip_count", mini(limit, entries.size()))


func _card_keyword_entries() -> Array:
	var entries: Array = []
	var provided: Variant = _card_data.get("keywords", _card_data.get("keyword_chips", _card_data.get("chips", [])))
	if bool(_card_data.get("keywords_authoritative", false)):
		var explanations: Dictionary = _card_data.get("keyword_explanations", {}) if _card_data.get("keyword_explanations", {}) is Dictionary else {}
		if provided is Array:
			for entry_variant in provided:
				var entry := _normalize_keyword_entry(entry_variant)
				var keyword_text := str(entry.get("text", "")).strip_edges()
				if keyword_text != "" and str(entry.get("tooltip", "")).strip_edges() == "":
					entry["tooltip"] = str(explanations.get(keyword_text, ""))
				if not entry.is_empty():
					_append_keyword_entry_if_new(entries, entry)
		return entries
	var use_case := _card_use_case_text()
	if use_case != "":
		_append_keyword_entry_if_new(entries, {"text": "◎%s" % _short_card_text(use_case, 4), "tooltip": "用途：%s" % use_case, "accent": Color("#fde68a")})
	var target := str(_card_data.get("target", _card_data.get("target_type", ""))).strip_edges()
	if target != "":
		_append_keyword_entry_if_new(entries, {"text": _keyword_target_text(target), "tooltip": "目标：%s" % target, "accent": Color("#bfdbfe")})
	var flow_required := int(_card_data.get("required_city_flow", _card_data.get("flow_required", _card_data.get("required_flow", 0))))
	var product := str(_card_data.get("required_product", _card_data.get("product", ""))).strip_edges()
	if flow_required > 0:
		_append_keyword_entry_if_new(entries, {"text": "◇%s %d" % [_short_card_text(product if product != "" else "流动", 4), flow_required], "tooltip": "打出门槛：需要对应商品流动，商品不消耗。", "accent": Color("#86efac")})
	else:
		_append_keyword_entry_if_new(entries, {"text": "免门槛", "tooltip": "打出时不需要商品流动。", "accent": Color("#cbd5e1")})
	var duration := int(_card_data.get("seconds", _card_data.get("duration_seconds", 0)))
	if duration > 0:
		_append_keyword_entry_if_new(entries, {"text": "%ds" % duration, "tooltip": "按秒生效或观察，不按回合结算。", "accent": Color("#fde68a")})
	var persistent := bool(_card_data.get("persistent", _card_data.get("reusable", false)))
	_append_keyword_entry_if_new(entries, {"text": "固定" if persistent else "一次", "tooltip": "固定技能可重复使用；一次性牌结算后离手。", "accent": Color("#fef3c7") if persistent else Color("#94a3b8")})
	if provided is Array:
		for entry_variant in provided:
			var entry := _normalize_keyword_entry(entry_variant)
			if not entry.is_empty():
				_append_keyword_entry_if_new(entries, entry)
	return entries


func _append_keyword_entry_if_new(entries: Array, entry: Dictionary) -> void:
	var text := str(entry.get("text", "")).strip_edges()
	if text == "":
		return
	for existing in entries:
		if existing is Dictionary and str((existing as Dictionary).get("text", "")).strip_edges() == text:
			return
	entries.append(entry)


func _normalize_keyword_entry(entry_variant: Variant) -> Dictionary:
	if entry_variant is Dictionary:
		var entry: Dictionary = entry_variant
		var entry_text := str(entry.get("text", entry.get("label", ""))).strip_edges()
		if entry_text == "":
			return {}
		return {
			"text": entry_text,
			"tooltip": str(entry.get("tooltip", entry.get("tip", ""))),
			"accent": _variant_color(entry.get("accent", entry.get("fg", Color("#cbd5e1"))), Color("#cbd5e1")),
		}
	var text := str(entry_variant).strip_edges()
	if text == "":
		return {}
	return {"text": text, "tooltip": "", "accent": Color("#cbd5e1")}


func _keyword_target_text(target: String) -> String:
	if target.contains("怪兽"):
		return "◆怪兽"
	if target.contains("玩家"):
		return "◎玩家"
	if target.contains("区") or target.contains("城市"):
		return "▣区域"
	return _short_card_text(target, 5)


func _add_keyword_chip(entry: Dictionary, hand_mini: bool) -> void:
	var dock_mini := _is_dock_mini_card()
	var text := str(entry.get("text", "")).strip_edges()
	if dock_mini:
		text = _short_card_text(text, 5)
	if text == "":
		return
	var accent := _variant_color(entry.get("accent", Color("#cbd5e1")), Color("#cbd5e1"))
	var chip := PanelContainer.new()
	chip.name = "CardFaceKeywordChip"
	chip.custom_minimum_size = Vector2(clampf(float(text.length()) * (9.0 if dock_mini else (8.0 if hand_mini else 9.0)) + (8.0 if dock_mini else 14.0), 28.0, 82.0), 18 if dock_mini else (16 if hand_mini else 18))
	chip.tooltip_text = str(entry.get("tooltip", ""))
	chip.add_theme_stylebox_override("panel", _keyword_chip_style(accent))
	keyword_chip_rail.add_child(chip)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 3 if dock_mini else 5)
	margin.add_theme_constant_override("margin_top", 1)
	margin.add_theme_constant_override("margin_right", 3 if dock_mini else 5)
	margin.add_theme_constant_override("margin_bottom", 1)
	chip.add_child(margin)
	var label := Label.new()
	label.name = "CardFaceKeywordChipLabel"
	label.text = _short_card_text(text, 8 if hand_mini else 10)
	label.tooltip_text = chip.tooltip_text
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override("font_size", 9 if dock_mini else (7 if hand_mini else 8))
	label.add_theme_color_override("font_color", accent.lightened(0.18))
	margin.add_child(label)


func _keyword_chip_style(accent: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#020617").lerp(accent, 0.18)
	style.border_color = accent.darkened(0.08)
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	return style


func _variant_color(value: Variant, fallback: Color) -> Color:
	if value is Color:
		return value as Color
	if value is String and str(value).begins_with("#"):
		return Color(str(value))
	return fallback


func _clear_children(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func _mini_status_text() -> String:
	for key in ["play_state", "action_state", "state", "status", "verdict"]:
		var value := str(_card_data.get(key, "")).strip_edges()
		if value != "":
			return _short_card_text(value, 10)
	return "点选详情"


func _mini_route_text(display_type: String) -> String:
	for key in ["route", "lane", "family", "target", "district"]:
		var value := str(_card_data.get(key, "")).strip_edges()
		if value != "":
			var route := _short_card_text(value, 4)
			return _short_card_text("%s｜%s" % [display_type, route], 10)
	return _short_card_text(display_type, 10)


func _mini_rank_text() -> String:
	var rank := stats_text.strip_edges()
	if rank == "":
		rank = str(_card_data.get("tier", _card_data.get("level", ""))).strip_edges()
	if rank == "":
		rank = str(_card_data.get("speed", _card_data.get("timing", ""))).strip_edges()
	return _short_card_text(rank, 5) if rank != "" else "I"


func _inspector_full_effect_text() -> String:
	var lines: Array[String] = []
	var use_case := _card_use_case_text()
	var target := str(_card_data.get("target", _card_data.get("target_type", ""))).strip_edges()
	var requirement := str(_card_data.get("requirement", _card_data.get("play_requirement", _card_data.get("condition", "")))).strip_edges()
	var disabled_reason := str(_card_data.get("disabled_reason", _card_data.get("block_reason", ""))).strip_edges()
	var primary_action := _primary_action_label()
	if use_case != "":
		lines.append("用途｜%s" % use_case)
	if target != "":
		lines.append("目标｜%s" % target)
	if requirement != "":
		lines.append("条件｜%s" % requirement)
	if effect_text.strip_edges() != "":
		lines.append("效果｜%s" % effect_text.strip_edges())
	if primary_action != "":
		lines.append("主动作｜%s" % primary_action)
	if disabled_reason != "":
		lines.append("暂不可用｜%s" % disabled_reason)
	if lines.is_empty():
		lines.append("点选手牌后在这里查看完整说明。")
	return "\n".join(lines)


func _card_use_case_text() -> String:
	for key in ["use_case", "table_use", "when_to_use", "purpose", "route", "lane", "family"]:
		var value := str(_card_data.get(key, "")).strip_edges()
		if value != "":
			return _short_card_text(value, 10)
	var lower_type := "%s %s" % [card_type.to_lower(), str(_card_data.get("kind", "")).to_lower()]
	if lower_type.contains("monster") or card_type.contains("怪兽"):
		return "制造地图压力"
	if lower_type.contains("military") or card_type.contains("军"):
		return "指挥军队"
	if lower_type.contains("contract") or card_type.contains("合约"):
		return "连接供需"
	if lower_type.contains("intel") or card_type.contains("情报"):
		return "获取线索"
	if lower_type.contains("weather") or card_type.contains("天气"):
		return "改变天气"
	if lower_type.contains("finance") or lower_type.contains("gdp") or card_type.contains("金融"):
		return "押注涨跌"
	if lower_type.contains("product") or card_type.contains("商品"):
		return "操盘商品"
	if lower_type.contains("route") or card_type.contains("商路"):
		return "改写商路"
	if lower_type.contains("direct") or card_type.contains("互动"):
		return "干扰对手"
	if card_type.contains("经济"):
		return "提升现金流"
	return _short_card_text(_player_facing_type_label(card_type), 10)


func _effect_with_use_case_prefix(use_case: String, effect: String) -> String:
	var clean_effect := effect.strip_edges()
	if use_case == "" or clean_effect == "":
		return clean_effect
	if clean_effect.begins_with(use_case) or clean_effect.begins_with("用途｜"):
		return clean_effect
	return "%s｜%s" % [_short_card_text(use_case, 6), clean_effect]


func _inspector_full_route_text(display_type: String) -> String:
	var route := str(_card_data.get("route", _card_data.get("family", ""))).strip_edges()
	if route != "":
		return "%s｜%s" % [display_type, _short_card_text(route, 12)]
	return display_type


func _inspector_status_text() -> String:
	var state := _mini_status_text()
	if state != "":
		return state
	return "完整说明"


func _primary_action_label() -> String:
	var actions: Array = _card_data.get("actions", []) if _card_data.get("actions", []) is Array else []
	for action_variant in actions:
		if not (action_variant is Dictionary):
			continue
		var action: Dictionary = action_variant
		if bool(action.get("disabled", false)):
			continue
		var label := str(action.get("label", "")).strip_edges()
		if label != "":
			return label
		push_warning("CardUI action is missing a localized label; the internal action id was not shown.")
	return ""


func _card_visual_state_label() -> String:
	if bool(_interaction_state.get("resolving", false)):
		return "resolving"
	if bool(_interaction_state.get("disabled", false)):
		return "disabled"
	if bool(_interaction_state.get("drop_invalid", false)):
		return "invalid_drop"
	if bool(_interaction_state.get("dragging", false)) and bool(_interaction_state.get("drop_valid", false)):
		return "valid_drop"
	if bool(_interaction_state.get("dragging", false)):
		return "dragging"
	if bool(_interaction_state.get("pressed", false)):
		return "pressed"
	if bool(_interaction_state.get("returning", false)):
		return "returning"
	if bool(_interaction_state.get("hovered", false)):
		return "hovered"
	if bool(_interaction_state.get("selected", false)):
		return "selected"
	return "idle"


func _interaction_accent() -> Color:
	if bool(_interaction_state.get("resolving", false)):
		return Color("#fbbf24")
	if bool(_interaction_state.get("disabled", false)):
		return Color("#64748b")
	if bool(_interaction_state.get("drop_invalid", false)):
		return Color("#fb7185")
	if bool(_interaction_state.get("dragging", false)) and bool(_interaction_state.get("drop_valid", false)):
		return Color("#2dd4bf")
	if bool(_interaction_state.get("dragging", false)):
		return Color("#38bdf8")
	if bool(_interaction_state.get("selected", false)):
		return Color("#facc15")
	if bool(_interaction_state.get("hovered", false)):
		return accent_color.lightened(0.16)
	return accent_color


func _interaction_border_width() -> int:
	if bool(_interaction_state.get("resolving", false)):
		return 3
	if bool(_interaction_state.get("drop_invalid", false)) or bool(_interaction_state.get("dragging", false)):
		return 3
	if bool(_interaction_state.get("selected", false)) or bool(_interaction_state.get("hovered", false)):
		return 2
	return 1


func _interaction_fill_weight() -> float:
	if bool(_interaction_state.get("resolving", false)):
		return 0.24
	if bool(_interaction_state.get("disabled", false)):
		return 0.05
	if bool(_interaction_state.get("drop_invalid", false)):
		return 0.20
	if bool(_interaction_state.get("dragging", false)):
		return 0.18
	if bool(_interaction_state.get("selected", false)):
		return 0.16
	if _is_mini_hand_card():
		return 0.10
	return 0.07


func _interaction_border_weight() -> float:
	if bool(_interaction_state.get("resolving", false)):
		return 0.98
	if bool(_interaction_state.get("disabled", false)):
		return 0.34
	if bool(_interaction_state.get("drop_invalid", false)) or bool(_interaction_state.get("dragging", false)):
		return 0.92
	if bool(_interaction_state.get("selected", false)) or bool(_interaction_state.get("hovered", false)):
		return 0.82
	return 0.72 if _is_mini_hand_card() else 0.48


func _short_card_text(value: String, limit: int) -> String:
	var text := value.strip_edges()
	if text.length() <= limit:
		return text
	return "%s..." % text.left(maxi(1, limit - 3))


func _accent_for_type(value: String) -> Color:
	match _player_facing_type_label(value):
		"怪兽":
			return Color("#fb7185")
		"公共设施":
			return Color("#22d3ee")
		"订单":
			return Color("#f59e0b")
		"供货":
			return Color("#34d399")
		"反制":
			return Color("#a78bfa")
		"供需":
			return Color("#34d399")
		"金融":
			return Color("#facc15")
		"经济":
			return Color("#22c55e")
		"情报":
			return Color("#c084fc")
		"军队":
			return Color("#93c5fd")
		"合约":
			return Color("#f472b6")
		"商品":
			return Color("#fb923c")
		"天气":
			return Color("#38bdf8")
		"商路":
			return Color("#a3e635")
		"互动":
			return Color("#818cf8")
	return accent_color


func _is_premium_skin() -> bool:
	return str(_card_data.get("skin_variant", "")).strip_edges().to_lower() == "orbital_table_premium"
