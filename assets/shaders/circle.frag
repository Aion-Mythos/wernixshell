// The "circle" wallpaper transition: the new picture opens over the old one in a growing circle with a soft lit rim.
// Drawn by modules/wallpaper/CircleTransition.qml. After a change run compile.sh.
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;     // 0..1 over the whole transition
    float rim;          // how far the light of the rim reaches inwards
    float pixel;        // one screen pixel, in the same units as `size`
    vec2 size;
    vec2 origin;        // the middle of the circle, in the same units: (0, 0) is the top left
};
layout(binding = 1) uniform sampler2D oldPicture;
layout(binding = 2) uniform sampler2D newPicture;

void main() {
    vec2 at = qt_TexCoord0 * size;
    float d = length(at - origin);
    float reach = length(max(origin, size - origin)) + rim;          // past the farthest corner, the rim too
    float eased = progress * progress * (3.0 - 2.0 * progress);
    float radius = reach * mix(eased, progress, 0.35);
    float inside = clamp((radius - d) / pixel, 0.0, 1.0);

    // As with the hexagons, the fresh part is slightly enlarged and lit, brightest along its edge, and settles. The enlargement
    // is a shift from the resting place, so that nothing at all is left of it at the end.
    float fading = 1.0 - eased;
    vec4 fresh = texture(newPicture, qt_TexCoord0 + (origin / size - qt_TexCoord0) * 0.10 * fading);
    float light = smoothstep(rim, 0.0, radius - d);
    float line = smoothstep(rim * 0.10, 0.0, radius - d);
    fresh.rgb += (fresh.a - fresh.rgb) * (0.10 * fading + 0.28 * light * light + 0.30 * line);

    fragColor = mix(texture(oldPicture, qt_TexCoord0), fresh, inside) * qt_Opacity;
}
