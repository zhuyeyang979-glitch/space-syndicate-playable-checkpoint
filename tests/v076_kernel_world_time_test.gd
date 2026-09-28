extends SceneTree

const Bench := preload("res://scenes/bench/V076KernelWorldTimeBench.tscn")

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	root.add_child(Bench.instantiate())
