extends Node3D
## A narrow water garden sits beyond the low parapet. Its orthographic
## reflection camera sees only the bank, never its own water or HUD.
const LAMP:=preload("res://rebirth/models/canal_lamp.glb")
const CENTER:=Vector3(758,-26,1069)
var water:=ShaderMaterial.new()
var grass:=ShaderMaterial.new()
var mirror:=SubViewport.new()
var blades:=MultiMeshInstance3D.new()
var lights:=GPUParticles3D.new()
var lamps:=ShaderMaterial.new()
var surface:=MeshInstance3D.new()
var previous:=-1.0

func _ready()->void:
	position=CENTER
	lamps.shader=preload("res://rebirth/fabric.gdshader")
	lamps.set_shader_parameter("grain",preload("res://rebirth/models/fiber.png"))
	lamps.set_shader_parameter("relief",preload("res://rebirth/models/silk_normal.png"))
	for x in [-653,-322,15,348,651]:
		var lantern:=LAMP.instantiate()
		add_child(lantern)
		lantern.position=Vector3(x,-4,-74)
		lantern.scale=Vector3.ONE*.84
		for child in [lantern]+lantern.find_children("*","MeshInstance3D"):
			if child is MeshInstance3D:
				child.layers=3
				child.material_override=lamps
		var point:=OmniLight3D.new()
		point.position=Vector3(x,62,-69)
		point.light_color=Color("ff9359")
		point.omni_range=192
		point.light_energy=2.3
		add_child(point)
	_bank()
	_reflector()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(1524,194)
	plane.subdivide_width=151
	plane.subdivide_depth=24
	surface.mesh=plane
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.shader=preload("res://rebirth/canal.gdshader")
	water.set_shader_parameter("bed",preload("res://rebirth/models/fiber.png"))
	water.set_shader_parameter("planar",mirror.get_texture())
	surface.material_override=water
	add_child(surface)
	_fireflies()

func _reflector()->void:
	mirror.name="BankReflection"
	mirror.size=Vector2i(640,384)
	mirror.render_target_update_mode=SubViewport.UPDATE_ONCE
	mirror.positional_shadow_atlas_size=0
	add_child(mirror)
	var lens:=Camera3D.new()
	mirror.add_child(lens)
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.size=900
	lens.far=3000
	lens.cull_mask=2
	lens.position=CENTER+Vector3(.37118,-.67,.64298).normalized()*1380
	lens.look_at(CENTER,Vector3.DOWN)
	lens.current=true
	lens.environment=Environment.new()
	lens.environment.background_mode=Environment.BG_COLOR
	lens.environment.background_color=Color("122139")
	lens.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	lens.environment.ambient_light_color=Color("606892")
	water.set_shader_parameter("mirror_x",lens.global_basis.x/1500.0)
	water.set_shader_parameter("mirror_y",lens.global_basis.y/900.0)

func _bank()->void:
	var bank:=StandardMaterial3D.new()
	bank.albedo_color=Color("283045")
	for j in [-1,1]:
		var curb:=MeshInstance3D.new()
		var stone:=BoxMesh.new()
		stone.size=Vector3(1542,105,14)
		curb.mesh=stone
		curb.material_override=bank
		curb.position=Vector3(0,-39,j*98)
		curb.layers=3
		add_child(curb)
	# Each reed is a tapered, curved strip. Its root stays fixed in wind.
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		for side in [-1,1]:
			var t:=i*.25
			tool.set_uv(Vector2((side+1)*.5,t))
			tool.add_vertex(Vector3(side*(2.5-2.46*t)+8*t*t,44*t,4*t*t))
	for i in 4:
		for j in [0,2,1,1,2,3]:tool.add_index(i*2+j)
	tool.generate_normals()
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=tool.commit()
	batch.instance_count=475
	var rng:=RandomNumberGenerator.new()
	rng.seed=417
	for i in batch.instance_count:
		var basis:=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.41,1.37))
		batch.set_instance_transform(i,Transform3D(basis,Vector3(rng.randf_range(-745,745),-3,(1 if i%2 else -1)*rng.randf_range(71,92))))
	blades.multimesh=batch
	blades.layers=3
	grass.shader=preload("res://rebirth/reeds.gdshader")
	blades.material_override=grass
	add_child(blades)

func _fireflies()->void:
	var flight:=ParticleProcessMaterial.new()
	flight.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	flight.emission_box_extents=Vector3(720,12,83)
	flight.gravity=Vector3(0,2,0)
	flight.direction=Vector3(.75,.35,.15)
	flight.spread=80
	flight.initial_velocity_min=4
	flight.initial_velocity_max=17
	var fade:=Gradient.new()
	fade.colors=PackedColorArray([Color(1,1,1,0),Color.WHITE,Color("feb562"),Color(1,1,1,0)])
	fade.offsets=PackedFloat32Array([0,.2,.7,1])
	var ramp:=GradientTexture1D.new()
	ramp.gradient=fade
	flight.color_ramp=ramp
	var spark:=SphereMesh.new()
	spark.radius=1.65
	spark.height=3.3
	spark.radial_segments=6
	spark.rings=3
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled=true
	mat.emission=Color("ffc65c")
	mat.emission_energy_multiplier=3
	spark.material=mat
	lights.draw_pass_1=spark
	lights.process_material=flight
	lights.position.y=32
	lights.amount=52
	lights.lifetime=4
	lights.preprocess=2.5
	lights.visibility_aabb=AABB(Vector3(-900,-90,-260),Vector3(1800,300,520))
	add_child(lights)

func sync(t:float,rules:Dictionary)->void:
	lights.emitting=rules.flies>0
	lights.visible=lights.emitting
	blades.visible=rules.reeds>0
	surface.visible=rules.water>0
	grass.set_shader_parameter("time",t)
	grass.set_shader_parameter("breeze",rules.breeze)
	grass.set_shader_parameter("transmit",rules.transmit)
	water.set_shader_parameter("time",t)
	for key in ["wave","sunlace","foam","mirror"]:
		water.set_shader_parameter(key,rules[key])
	# Refresh the small reflected view at 12 Hz while the breeze moves.
	if rules.water and rules.mirror and (previous<0 or t-previous>.083):
		mirror.render_target_update_mode=SubViewport.UPDATE_ONCE
		previous=t
