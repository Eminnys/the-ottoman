@tool
class_name GrassField
extends MultiMeshInstance3D
## Rüzgârda sallanan basit çimen öbekleri. Tek bir MultiMesh ile binlerce öbek çizilir.

@export var count: int = 6000
@export var radius: float = 70.0
## Bu yarıçapın içine çimen konmaz (obanın ortası, ocak çevresi).
@export var clear_radius: float = 6.0
@export var seed_value: int = 7

const SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
uniform vec3 base_color : source_color = vec3(0.22, 0.32, 0.1);
uniform vec3 tip_color : source_color = vec3(0.62, 0.68, 0.32);
uniform float wind_strength = 0.12;
varying float h;
void vertex() {
	h = VERTEX.y;
	vec3 world = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float t = TIME * 1.6 + world.x * 0.35 + world.z * 0.27;
	VERTEX.x += sin(t) * wind_strength * h * h;
	VERTEX.z += cos(t * 0.8) * wind_strength * 0.5 * h * h;
}
void fragment() {
	ALBEDO = mix(base_color, tip_color, clamp(h * 2.2, 0.0, 1.0));
	ROUGHNESS = 1.0;
}
"""


func _ready() -> void:
	_build()


func _build() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _blade_mesh()
	mm.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in count:
		var r := sqrt(rng.randf()) * radius
		var a := rng.randf() * TAU
		if r < clear_radius:
			r = clear_radius + rng.randf() * 3.0
		var pos := Vector3(cos(a) * r, 0, sin(a) * r)
		var s := rng.randf_range(0.6, 1.4)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s))
		mm.set_instance_transform(i, Transform3D(basis, pos))
	multimesh = mm
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER
	mat.shader = sh
	material_override = mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Üç yaprağı birbirini kesen küçük bir çimen öbeği.
func _blade_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var ang := k * PI / 3.0
		var d := Vector3(cos(ang), 0, sin(ang)) * 0.09
		var tip := Vector3(randf_range(-0.03, 0.03), 0.42, randf_range(-0.03, 0.03))
		st.set_normal(Vector3.UP)
		st.add_vertex(-d)
		st.add_vertex(d)
		st.add_vertex(tip)
	return st.commit()
