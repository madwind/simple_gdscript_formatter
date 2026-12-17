// Godot 4.7 shader syntax catalogue. One formatting pass must change nothing.
// Set FIXTURE_MODE to 0=spatial, 1=canvas_item, 2=particles, 3=sky, or 4=fog.
#define FIXTURE_MODE 0
#if FIXTURE_MODE == 1
shader_type canvas_item;
render_mode blend_mix;
#elif FIXTURE_MODE == 2
shader_type particles;
render_mode keep_data;
#elif FIXTURE_MODE == 3
shader_type sky;
render_mode use_half_res_pass;
#elif FIXTURE_MODE == 4
shader_type fog;
#else
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;
#endif

// Object macros, function macros, token concatenation, and continued directives.
#define ENABLE_SYNTAX
#define SCALE(value) ((value) * 0.5)
#define JOIN(left, right) left##right
#define MULTILINE_SCALE(value) \
	((value) * 0.5)
#define TEMPORARY_VALUE 1
#undef TEMPORARY_VALUE
#ifndef TEMPORARY_VALUE
#define TEMPORARY_VALUE 2
#endif
#ifdef ENABLE_SYNTAX
const float MACRO_VALUE = SCALE(1.0);
#endif

// Includes need another resource; these directives are formatting examples only.
#if 0
#include "res://test/example.gdshaderinc"
#error Example diagnostic
#pragma disable_preprocessor
#endif
// The pragma is inactive because disabling preprocessing excludes macro examples.

/*
Block comments retain punctuation, such as { } // "quotes", as literal text.
The active spatial variant needs no textures or external include files to parse.
*/

group_uniforms Syntax;
group_uniforms Syntax.Values;
/** A documented uniform with a hint and a default value. */
uniform lowp vec4 base_color : source_color = vec4(0.8, 0.35, 0.1, 1.0);
uniform float amount : hint_range(0.0, 1.0, 0.01) = 0.25;
uniform int choice : hint_enum("First", "Second", "Third") = 0;
uniform bool enabled = true;
uniform vec3 positions[2];
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform isampler2D signed_texture;
uniform usampler2D unsigned_texture;
uniform sampler2DArray layered_texture;
uniform isampler2DArray signed_layers;
uniform usampler2DArray unsigned_layers;
uniform sampler3D volume_texture;
uniform isampler3D signed_volume;
uniform usampler3D unsigned_volume;
uniform samplerCube environment_texture;
uniform samplerCubeArray environment_layers;
#ifdef USE_ANDROID_EXTERNAL_TEXTURE
uniform samplerExternalOES external_texture;
#endif
group_uniforms;

// Project-global uniforms require a matching Project Settings entry.
#ifdef USE_PROJECT_GLOBALS
global uniform vec4 project_tint;
#endif
#if FIXTURE_MODE == 0
instance uniform vec4 instance_tint : source_color, instance_index(0) = vec4(1.0);
#endif
#if FIXTURE_MODE == 0 || FIXTURE_MODE == 1
varying flat vec3 flat_color;
varying smooth vec3 smooth_color;
varying float samples[2];
#endif

const float MIN_BRIGHTNESS = 0.15, MAX_BRIGHTNESS = 1.0;
const float WEIGHTS[3] = float[3](0.2, 0.3, 0.5);
const vec2 OFFSETS[] = {
	vec2(0.0),
	vec2(1.0)
};

struct Sample {
	vec3 color;
	float weight;
};

struct Pair {
	Sample values[2];
};

float overloaded(float value) {
	return value * 2.0;
}

vec3 overloaded(vec3 value) {
	return value * 2.0;
}

void parameters(const in float source, out float destination, inout float accumulator) {
	destination = source;
	accumulator += source;
}

float[2] array_result(float values[2]) {
	return values;
}

Sample structure_result(Sample value) {
	return Sample(value.color.rgb, value.weight);
}

vec3 type_and_array_syntax() {
	bool boolean_value = true;
	bvec2 boolean_pair = bvec2(true, false);
	bvec3 boolean_triple = bvec3(true);
	bvec4 boolean_quad = bvec4(false);
	int integer_value = 0x10;
	ivec2 integer_pair = ivec2(1, 2);
	ivec3 integer_triple = ivec3(3);
	ivec4 integer_quad = ivec4(4);
	uint unsigned_value = 1u;
	uint hexadecimal_value = 0xFFu;
	uvec2 unsigned_pair = uvec2(1u, 2u);
	uvec3 unsigned_triple = uvec3(3u);
	uvec4 unsigned_quad = uvec4(4u);
	lowp float low_precision = 0.25;
	mediump float medium_precision = 1.0f;
	highp float high_precision = 2.5e-2;
	float leading_dot = .5, trailing_dot = 1.;
	vec2 vector_pair = vec2(1.0, 2.0);
	vec3 vector_triple = vec3(vector_pair, 3.0);
	vec4 vector_quad = vec4(vector_triple, 1.0);
	mat2 matrix_pair = mat2(1.0);
	mat3 matrix_triple = mat3(1.0);
	mat4 matrix_quad = mat4(1.0);
	float explicit_array[2] = float[2](1.0, 2.0);
	int inferred_constructor[2] = int[](1, 2);
	vec2 brace_array[2] = {
		vec2(0.0),
		vec2(1.0)
	};
	bool inferred_array[] = {
		true,
		false
	};
	float first[1], second[2];
	first[0] = explicit_array[0];
	second = array_result(explicit_array);
	int length = inferred_array.length();
	Sample sample_value = Sample(vector_triple, low_precision);
	Pair pair_value = Pair(Sample[2](sample_value, structure_result(sample_value)));
	vector_quad.rg = vector_pair.xy;
	vector_quad.ba = vector_pair.st;
	return (matrix_quad * vector_quad).xyz + pair_value.values[0].color * float(length);
}

int operator_syntax(int a, int b) {
	int value = +a + -b * 2 / 1 % 3;
	value += b;
	value -= b;
	value *= 2;
	value /= 2;
	value %= 7;
	value <<= 1;
	value >>= 1;
	value &= 15;
	value ^= 3;
	value |= 1;
	value = (a << 1) | (b >> 1) ^ (a & b);
	value = ~value;
	++value;
	value++;
	--value;
	value--;
	bool result = !(a == b) && (a != b || a < b);
	result = result || (a > b && a <= b && a >= b);
	return result ? value : -value;
}

float control_flow(int limit) {
	float result = 0.0;
	for (int index = 0; index < limit; index++) {
		if (index == 0) {
			continue;
		} else if (index > 8) {
			break;
		} else {
			result += float(index);
		}
	}
	int remaining = 2;
	while (remaining > 0) {
		result += 1.0;
		remaining--;
	}
	do {
		result -= 0.5;
	} while (result > 10.0);
	switch (limit) {
		case 0:
			result = 0.0;
			break;
		case 1:
		case 2:
			result += 0.5;
			break;
		default:
			result += 1.0;
			break;
	}
	float output_value;
	parameters(1.0, output_value, result);
	return result + output_value;
}

// Each shader category has its own entry points and built-in variables.
#if FIXTURE_MODE == 1
void vertex() {
	flat_color = vec3(0.5);
	smooth_color = vec3(1.0);
	samples[0] = 0.25;
	samples[1] = 0.75;
	VERTEX += vec2(0.0);
}

void fragment() {
	COLOR = base_color;
	if (!enabled) {
		discard;
	}
}

void light() {
	LIGHT = LIGHT_COLOR;
}
#elif FIXTURE_MODE == 2
void start() {
	COLOR = base_color;
}

void process() {
	VELOCITY += vec3(0.0);
}
#elif FIXTURE_MODE == 3
void sky() {
	COLOR = base_color.rgb;
}
#elif FIXTURE_MODE == 4
void fog() {
	DENSITY = amount;
	ALBEDO = base_color.rgb;
}
#else
void vertex() {
	flat_color = base_color.rgb;
	smooth_color = base_color.rgb;
	samples[0] = 0.25;
	samples[1] = 0.75;
	VERTEX += NORMAL * 0.0;
}

void fragment() {
	vec3 color = overloaded(base_color.rgb);
	float factor = clamp(control_flow(2), MIN_BRIGHTNESS, MAX_BRIGHTNESS);
	ALBEDO = color * factor;
	ROUGHNESS = 0.35;
	ALPHA = base_color.a;
	if (ALPHA < 0.05) {
		discard;
	}
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION;
}
#endif
