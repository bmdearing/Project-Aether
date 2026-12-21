// First-person viewmodel projection for custom spatial shaders: the same
// job BaseMaterial3D's fov_override / z_clip_scale do for standard
// materials. ViewmodelMaterials sets the uniforms on viewmodel copies;
// at the defaults (fov 0, z clip 1) nothing changes, so world copies of a
// shader are untouched. Call viewmodel_projection(PROJECTION_MATRIX) first
// thing in vertex().

uniform float viewmodel_fov = 0.0;
uniform float viewmodel_z_clip = 1.0;

void viewmodel_projection(inout mat4 proj) {
	if (viewmodel_fov > 0.0) {
		// Vertical FOV (Camera3D keeps height); aspect and jitter terms stay.
		float f = 1.0 / tan(radians(viewmodel_fov) * 0.5);
		float aspect = abs(proj[1][1] / proj[0][0]);
		proj[1][1] = f * sign(proj[1][1]);
		proj[0][0] = f / aspect * sign(proj[0][0]);
	}
	if (viewmodel_z_clip < 1.0) {
		// Reverse-Z: pull clip z toward w (the near plane), keeping order.
		for (int c = 0; c < 4; c++) {
			proj[c][2] = mix(proj[c][3], proj[c][2], viewmodel_z_clip);
		}
	}
}
