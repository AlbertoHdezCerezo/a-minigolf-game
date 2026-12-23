extends GdUnitTestSuite
## SoundContact: the speed and the sounds of two sources in contact. ARC-09.


func test_the_speed_is_how_fast_the_two_move_against_each_other() -> void:
	var ball: RigidBody3D = auto_free(RigidBody3D.new())
	ball.linear_velocity = Vector3(2.0, 0.0, 0.0)
	var belt: StaticBody3D = auto_free(StaticBody3D.new())
	belt.constant_linear_velocity = Vector3(0.5, 0.0, 0.0)
	var moving: ContactSoundSource = _source_on(ball)

	assert_float(SoundContact.new(moving, _source_on(belt)).get_speed()).is_equal_approx(
		1.5, 0.0001
	)
	assert_float(SoundContact.new(moving, null).get_speed()).is_equal_approx(2.0, 0.0001)


func test_the_sounds_are_the_moving_materials_against_the_other() -> void:
	var on_wood: MaterialContactSounds = MaterialContactSounds.new()
	var on_anything: MaterialContactSounds = MaterialContactSounds.new()
	var wood: SoundMaterial = SoundMaterial.new()
	var moving: ContactSoundSource = _source_on(_body(RigidBody3D.new()))
	moving.material = SoundMaterial.new()
	moving.material.contacts[wood] = on_wood
	moving.material.default_contacts = on_anything
	var wall: ContactSoundSource = _source_on(_body(StaticBody3D.new()))
	wall.material = wood
	var untold: ContactSoundSource = _source_on(_body(StaticBody3D.new()))

	assert_object(SoundContact.new(moving, wall).get_sounds()).is_same(on_wood)
	assert_object(SoundContact.new(moving, untold).get_sounds()).is_same(on_anything)
	assert_object(SoundContact.new(moving, null).get_sounds()).is_same(on_anything)


func test_the_contact_between_two_bodies_is_of_the_sources_on_them() -> void:
	var ball: RigidBody3D = _body(RigidBody3D.new())
	var moving: ContactSoundSource = _source_on(ball)
	var wall: StaticBody3D = _body(StaticBody3D.new())
	var still: ContactSoundSource = _source_on(wall)
	var bare: StaticBody3D = _body(StaticBody3D.new())

	assert_object(SoundContact.between(ball, wall).moving).is_same(moving)
	assert_object(SoundContact.between(ball, wall).still).is_same(still)
	assert_object(SoundContact.between(ball, bare).still).is_null()
	assert_object(SoundContact.between(ball, null).still).is_null()


func test_a_moving_body_with_no_source_makes_no_contact() -> void:
	var bare: RigidBody3D = _body(RigidBody3D.new())

	assert_object(SoundContact.between(bare, _body(StaticBody3D.new()))).is_null()


func test_a_moving_side_with_no_material_has_no_sounds() -> void:
	var untold: ContactSoundSource = _source_on(_body(RigidBody3D.new()))
	var wall: ContactSoundSource = _source_on(_body(StaticBody3D.new()))
	wall.material = SoundMaterial.new()

	assert_object(SoundContact.new(untold, wall).get_sounds()).is_null()


func _body(body: Node) -> Node:
	return auto_free(body)


func _source_on(body: Node) -> ContactSoundSource:
	var source: ContactSoundSource = ContactSoundSource.new()
	body.add_child(source)
	return source
