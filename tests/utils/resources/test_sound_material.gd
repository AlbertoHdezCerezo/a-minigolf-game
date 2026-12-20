extends GdUnitTestSuite
## SoundMaterial: the sounds it gives against another material. ARC-09.


func test_a_material_sounds_its_own_way_against_one_it_knows_and_the_default_way_otherwise(
) -> void:
	var ball: SoundMaterial = SoundMaterial.new()
	var wood: SoundMaterial = SoundMaterial.new()
	var felt: SoundMaterial = SoundMaterial.new()
	var on_wood: MaterialContactSounds = MaterialContactSounds.new()
	var on_anything: MaterialContactSounds = MaterialContactSounds.new()
	ball.contacts[wood] = on_wood
	ball.default_contacts = on_anything

	assert_object(ball.sounds_against(wood)).is_same(on_wood)
	assert_object(ball.sounds_against(felt)).is_same(on_anything)
	assert_object(ball.sounds_against(null)).is_same(on_anything)


func test_a_material_with_nothing_set_has_no_sounds() -> void:
	assert_object(SoundMaterial.new().sounds_against(SoundMaterial.new())).is_null()
