extends GdUnitTestSuite
## ContactSoundSource: found on a body, tells the body's material and movement, and refuses
## a parent that is no physics body. ARC-09.


func test_a_bodys_source_is_found_and_a_body_without_one_has_none() -> void:
	var body: StaticBody3D = auto_free(StaticBody3D.new())
	var bare: StaticBody3D = auto_free(StaticBody3D.new())
	var source: ContactSoundSource = _source_on(body)

	assert_object(ContactSoundSource.of(body)).is_same(source)
	assert_object(ContactSoundSource.of(bare)).is_null()
	assert_object(ContactSoundSource.of(null)).is_null()


func test_a_source_tells_how_its_body_moves() -> void:
	var ball: RigidBody3D = auto_free(RigidBody3D.new())
	ball.linear_velocity = Vector3(2.0, 0.0, 0.0)
	var belt: StaticBody3D = auto_free(StaticBody3D.new())
	belt.constant_linear_velocity = Vector3(0.5, 0.0, 0.0)
	var floor_body: StaticBody3D = auto_free(StaticBody3D.new())

	assert_vector(_source_on(ball).get_velocity()).is_equal(Vector3(2.0, 0.0, 0.0))
	assert_vector(_source_on(belt).get_velocity()).is_equal(Vector3(0.5, 0.0, 0.0))
	assert_vector(_source_on(floor_body).get_velocity()).is_equal(Vector3.ZERO)


func test_a_source_warns_when_its_parent_is_no_physics_body() -> void:
	var misplaced: ContactSoundSource = ContactSoundSource.new()
	var plain: Node3D = auto_free(Node3D.new())
	plain.add_child(misplaced)
	var placed: ContactSoundSource = _source_on(_body(StaticBody3D.new()))

	assert_array(misplaced._get_configuration_warnings()).has_size(1)
	assert_array(placed._get_configuration_warnings()).is_empty()


func _body(body: Node) -> Node:
	return auto_free(body)


func _source_on(body: Node) -> ContactSoundSource:
	var source: ContactSoundSource = ContactSoundSource.new()
	body.add_child(source)
	return source
