shader_type canvas_item;
// esconde o que fica abaixo da cintura (player sentado na canoa)
uniform float corte = 4.0;
varying float y_local;

void vertex() {
	y_local = VERTEX.y;
}

void fragment() {
	if (y_local > corte) {
		discard;
	}
}
