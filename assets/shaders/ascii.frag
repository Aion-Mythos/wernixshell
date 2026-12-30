// The "ascii" wallpaper transition: the new picture forms out of characters, sparse and then denser, and sharpens into the
// real one. Drawn by modules/wallpaper/AsciiTransition.qml. After a change run compile.sh.
#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float progress;     // 0..1 over the whole transition
    float count;        // number of characters in `glyphs`, from empty to dense
    vec2 cell;          // size of one character
    vec2 size;
};
layout(binding = 1) uniform sampler2D oldPicture;
layout(binding = 2) uniform sampler2D newPicture;
layout(binding = 3) uniform sampler2D glyphs;

float chance(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

void main() {
    vec2 at = qt_TexCoord0 * size;
    vec2 id = floor(at / cell);
    float luck = chance(id);

    // The new picture's colour in this cell: its middle and four points around it.
    vec2 mid = (id + 0.5) * cell / size, off = cell * 0.25 / size;
    vec4 tint = 0.2 * (texture(newPicture, mid) + texture(newPicture, mid + off) + texture(newPicture, mid - off)
                     + texture(newPicture, mid + vec2(off.x, -off.y)) + texture(newPicture, mid + vec2(-off.x, off.y)));
    float light = dot(tint.rgb, vec3(0.299, 0.587, 0.114));

    // Each cell starts at its own moment and climbs the ramp to the character for its brightness; later all get denser.
    float fill = clamp((progress - luck * 0.30) / 0.28, 0.0, 1.0);
    float dense = smoothstep(0.48, 0.80, progress) * tint.a;
    float level = mix((0.12 * tint.a + 0.88 * light) * fill, 1.0, dense * 0.55);
    float glyph = floor(clamp(level, 0.0, 1.0) * (count - 1.0) + 0.5);
    vec2 inCell = at / cell - id;
    float ink = texture(glyphs, vec2((glyph + inCell.x) / count, inCell.y)).a;

    // Characters in the picture's own colour, lifted where it is dark, on a dim ground of the same colour.
    float peak = max(max(tint.r, tint.g), max(tint.b, 0.001));
    vec4 letter = vec4(min(tint.rgb * max(1.15, 0.42 * tint.a / peak), vec3(tint.a)), tint.a);
    float veil = smoothstep(0.0, 1.0, clamp((progress - luck * 0.05) / 0.40, 0.0, 1.0));      // the old picture sinks away evenly
    vec4 ground = vec4(tint.rgb * mix(0.16, 0.62, dense), tint.a);
    vec4 fresh = texture(newPicture, qt_TexCoord0);
    vec4 art = mix(mix(texture(oldPicture, qt_TexCoord0), ground, veil), letter, ink * step(0.5, glyph));

    float sharp = smoothstep(0.0, 1.0, clamp((progress - 0.70 - luck * 0.08) / 0.22, 0.0, 1.0));
    fragColor = mix(art, fresh, sharp) * qt_Opacity;
}
