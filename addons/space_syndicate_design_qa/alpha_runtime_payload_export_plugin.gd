@tool
extends EditorExportPlugin

# Keep development documentation and tool scenes excluded by the preset.
const RUNTIME_PAYLOAD_PATHS := [
	"res://docs/rules/v075_combat_balance_defaults.json",
	"res://docs/third_party/credits_data.json",
	"res://scenes/tools/commercial_art/components/models/FacilityFactoryBase.tscn",
	"res://scenes/tools/commercial_art/components/models/FacilityMarketBase.tscn",
	"res://scenes/tools/commercial_art/components/models/FacilityStarportBase.tscn",
	"res://scenes/tools/commercial_art/components/models/FacilityWarehouseBase.tscn",
	"res://scenes/tools/commercial_art/components/models/MilitaryTier1.tscn",
	"res://scenes/tools/commercial_art/components/models/MilitaryTier2.tscn",
	"res://scenes/tools/commercial_art/components/models/MilitaryTier3.tscn",
	"res://scenes/tools/commercial_art/components/models/MilitaryTier4.tscn",
	"res://scenes/tools/commercial_art/components/models/ModelPedestal.tscn",
	"res://scenes/tools/commercial_art/components/models/MonsterCommerce.tscn",
	"res://scenes/tools/commercial_art/components/models/MonsterEnergy.tscn",
	"res://scenes/tools/commercial_art/components/models/MonsterIndustry.tscn",
	"res://scenes/tools/commercial_art/components/models/MonsterLife.tscn",
	"res://scenes/tools/commercial_art/components/models/MonsterShipping.tscn",
	"res://scenes/tools/commercial_art/components/models/MonsterTechnology.tscn",
	"res://scenes/tools/commercial_art/components/models/ShippingConvoy.tscn",
	"res://scenes/tools/commercial_art/components/models/ShippingRouteMarker.tscn",
	"res://scenes/tools/commercial_art/components/models/ShippingStarportShowcase.tscn",
]


func _get_name() -> String:
	return "SpaceSyndicateAlphaRuntimePayload"


func _export_begin(features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
	if not features.has("space_syndicate_release") or not features.has("alpha_0_1"):
		return
	for resource_path in RUNTIME_PAYLOAD_PATHS:
		var reader := FileAccess.open(resource_path, FileAccess.READ)
		if reader == null:
			get_export_platform().add_message(
				EditorExportPlatform.EXPORT_MESSAGE_ERROR,
				"Space Syndicate runtime payload",
				"Required runtime file is missing: " + resource_path
			)
			continue
		var expected_bytes := reader.get_length()
		var bytes := reader.get_buffer(expected_bytes)
		reader.close()
		if expected_bytes <= 0 or bytes.size() != expected_bytes:
			get_export_platform().add_message(
				EditorExportPlatform.EXPORT_MESSAGE_ERROR,
				"Space Syndicate runtime payload",
				"Runtime file is empty or incomplete: " + resource_path
			)
			continue
		add_file(resource_path, bytes, false)
