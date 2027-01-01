// How a long strip of paper lies: it runs over a wide roll, so it falls back from the player at both
// ends, and bows a little sideways (FRONT-06). What lies on it bends with it, and moves along it by
// `strip_place` alone, so its node stays at the strip's own origin.

// Where the middle of the piece lies: across the strip, how far down it, and how high over it.
uniform vec3 strip_place = vec3(0.0);
// The radius of the roll, which a script that slides the strip round it has to share, and how far
// the strip bows sideways STRIP_REACH from its middle.
uniform float strip_radius = 1412.0;
uniform float strip_bow = 4.0;

const float STRIP_REACH = 500.0;

// Lays a vertex and the way it faces on the strip. Returns how far down the strip it is.
float lie_on_the_strip(inout vec3 vertex, inout vec3 normal) {
	float down = strip_place.y - vertex.y;
	float turn = down / strip_radius;
	vec3 up = vec3(0.0, -sin(turn), cos(turn));
	float sideways = strip_bow * (down / STRIP_REACH) * (down / STRIP_REACH);
	vertex = vec3(
		strip_place.x + vertex.x + sideways, up.y * strip_radius, (up.z - 1.0) * strip_radius
	) + up * (strip_place.z + vertex.z);
	normal = vec3(normal.x, normal.y * up.z, normal.y * -up.y) + up * normal.z;
	return down;
}
