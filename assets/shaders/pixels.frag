// The "pixels" wallpaper transition: the old picture breaks up into blocks that grow, the blocks turn into the new picture,
// and shrink until it is sharp. Drawn by modules/wallpaper/PixelTransition.qml. After a change run compile.sh.
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;     // 0..1 over the whole transition
    float steps;        // how often the blocks double in size: the biggest is 2^steps screen pixels
    float pixel;        // one screen pixel, in the same units as `size`
    vec2 size;
};
layout(binding = 1) uniform sampler2D oldPicture;
layout(binding = 2) uniform sampler2D newPicture;

float chance(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

// The colour of a block: the mean of nine points in it.
vec4 mean(sampler2D picture, vec2 mid, vec2 off) {
    vec4 sum = texture(picture, mid);
    sum += texture(picture, mid + vec2(off.x, 0.0)) + texture(picture, mid - vec2(off.x, 0.0));
    sum += texture(picture, mid + vec2(0.0, off.y)) + texture(picture, mid - vec2(0.0, off.y));
    sum += texture(picture, mid + off) + texture(picture, mid - off);
    sum += texture(picture, mid + vec2(off.x, -off.y)) + texture(picture, mid + vec2(-off.x, off.y));
    return sum / 9.0;
}

void main() {
    vec2 at = qt_TexCoord0 * size;
    float biggest = pixel * exp2(steps);
    float luck = chance(floor(at / biggest));                        // one for all the small blocks in a biggest one

    // Doubling keeps the small blocks inside the big ones, so nothing swims. Each big one is a little early or late.
    float own = clamp(progress * 1.16 - luck * 0.16, 0.0, 1.0);
    float level = floor(min(1.0, (1.0 - abs(own * 2.0 - 1.0)) * 1.5) * steps + 0.001);
    vec2 block = vec2(pixel * exp2(level));
    vec2 mid = (floor(at / block) + 0.5) * block / size, off = block * 0.33 / size;

    // A block turns while it is at its biggest, with a short flash.
    float turned = smoothstep(0.42, 0.58, own);
    vec4 from = level < 0.5 ? texture(oldPicture, qt_TexCoord0) : mean(oldPicture, mid, off);
    vec4 to = level < 0.5 ? texture(newPicture, qt_TexCoord0) : mean(newPicture, mid, off);
    vec4 colour = mix(from, to, turned);
    colour.rgb += (colour.a - colour.rgb) * 0.22 * smoothstep(0.42, 0.52, own) * (1.0 - smoothstep(0.52, 0.72, own));
    fragColor = colour * qt_Opacity;
}
