// The halo or shadow around a bar. The same formula as Hyprland's window shadow with
// render_power 3, so bars and windows look alike at the same setting.
#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 colour;
    vec2 full;
    float range;
    float radius;
    float strength;
};
void main() {
    vec2 side = full * 0.5 - range;
    float r = min(radius, min(side.x, side.y));
    vec2 q = abs(qt_TexCoord0 * full - full * 0.5) - side + r;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
    float a = strength * pow(clamp(1.0 - max(d, 0.0) / range, 0.0, 1.0), 3.0) * clamp(d + 0.5, 0.0, 1.0);
    fragColor = vec4(colour.rgb * a, a) * qt_Opacity;
}
