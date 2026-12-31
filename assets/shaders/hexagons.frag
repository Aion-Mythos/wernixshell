// The "hexagons" wallpaper transition: the new picture is stamped over the old one in hexagon tiles, a wave that leaves
// one of the corners. Drawn by modules/wallpaper/HexTransition.qml. After a change run compile.sh.
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;     // 0..1 over the whole transition
    float tile;         // width of a hexagon, flat side to flat side
    float pixel;        // one screen pixel, in the same units as `size`
    vec2 size;
    vec2 corner;        // where the wave starts, in the same units: (0, 0) is the top left
};
layout(binding = 1) uniform sampler2D oldPicture;
layout(binding = 2) uniform sampler2D newPicture;

const float SPREAD = 0.70, SCATTER = 0.10, GROW = 0.20;      // when tiles start (distance + chance) and how long one grows: 1 together

float chance(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

void main() {
    vec2 at = qt_TexCoord0 * size;

    // The centre of the tile this pixel is in: the nearer one of two interleaved grids. Points at the top, as in the Wernix mark.
    vec2 step2 = vec2(1.0, 1.7320508) * tile;
    vec2 a = mod(at, step2) - step2 * 0.5, b = mod(at - step2 * 0.5, step2) - step2 * 0.5;
    vec2 local = dot(a, a) < dot(b, b) ? a : b;
    vec2 centre = at - local;
    vec2 q = abs(local);
    float d = max(q.x, q.x * 0.5 + q.y * 0.8660254);         // 0 in the middle, tile / 2 on every side

    float start = SPREAD * min(length(centre - corner) / length(size), 1.0) + SCATTER * chance(floor(centre / step2 * 2.0 + 0.5));
    float grow = clamp((progress - start) / GROW, 0.0, 1.0);
    float eased = 1.0 - pow(1.0 - grow, 3.0);
    float radius = eased * (tile * 0.5 + 2.0 * pixel);       // a little past the sides, so no seam is left
    float inside = grow > 0.0 ? clamp((radius - d) / pixel, 0.0, 1.0) : 0.0;

    // A fresh tile holds its part of the picture slightly enlarged and lit, brightest along its edge, and settles.
    vec4 fresh = texture(newPicture, (centre + local * mix(0.8, 1.0, eased)) / size);
    float fading = 1.0 - grow;
    float rim = smoothstep(tile * 0.07, 0.0, radius - d);
    fresh.rgb += (fresh.a - fresh.rgb) * fading * (0.18 + 0.45 * rim);

    fragColor = mix(texture(oldPicture, qt_TexCoord0), fresh, inside) * qt_Opacity;
}
