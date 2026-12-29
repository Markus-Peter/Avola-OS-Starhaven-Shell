// Accent wallpaper (format accent-layer-1): picture = base + accent x layer.
#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 accent;
};
layout(binding = 1) uniform sampler2D baseImage;
layout(binding = 2) uniform sampler2D accentLayer;
void main() {
    vec3 b = texture(baseImage, qt_TexCoord0).rgb;
    float l = texture(accentLayer, qt_TexCoord0).r;
    fragColor = vec4(min(b + accent.rgb * l, vec3(1.0)), 1.0) * qt_Opacity;
}
