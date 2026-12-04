shader_type canvas_item;
// A badge that hasn't been earned yet: the same art in grey, flattened and faded, as the badge kit
// describes (greyscale, 75% contrast, 110% brightness). Opacity comes from the node's modulate.

uniform float contrast = 0.75;
uniform float brightness = 1.1;

void fragment() {
	// COLOR already holds the texture times the node's modulate, so work from it directly.
	float grey = dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722));
	grey = ((grey - 0.5) * contrast + 0.5) * brightness;
	COLOR = vec4(vec3(clamp(grey, 0.0, 1.0)), COLOR.a);
}
