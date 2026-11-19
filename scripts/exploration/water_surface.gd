class_name WaterSurface
extends ColorRect
## Superfície de água animada por shader. Só o relógio do material muda a cada
## quadro: o cenário estático continua em cache e nada aqui chama queue_redraw().
const FLOW_SHADER := preload("res://assets/shaders/river_flow.gdshader")
const STILL_SHADER := preload("res://assets/shaders/still_water.gdshader")
const BODY_SHADER := preload("res://assets/shaders/water_body.gdshader")
var flow_time := 0.0
var animated := true

static func create(area: Rect2, shader: Shader, params: Dictionary = {}) -> WaterSurface:
	var surface := WaterSurface.new()
	surface.position = area.position
	surface.size = area.size
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader_material := ShaderMaterial.new()
	shader_material.shader = shader
	surface.material = shader_material
	surface.set_param("size", area.size)
	surface.set_param("origin", area.position)
	for key in params:
		surface.set_param(key, params[key])
	return surface

## Água recortada pelo contorno orgânico de `shape` (máscara cacheada).
static func create_body(shape: WaterShape, params: Dictionary = {}) -> WaterSurface:
	var surface := create(shape.bounds, BODY_SHADER, params)
	surface.set_param("mask", shape.mask())
	return surface

func set_param(param: StringName, value: Variant) -> void:
	(material as ShaderMaterial).set_shader_parameter(param, value)

func get_param(param: StringName) -> Variant:
	return (material as ShaderMaterial).get_shader_parameter(param)

func _process(delta: float) -> void:
	if not animated:
		return
	# Volta a zero a cada hora para manter a precisão dos padrões no shader.
	flow_time = fmod(flow_time + delta, 3600.0)
	set_param("flow_time", flow_time)
