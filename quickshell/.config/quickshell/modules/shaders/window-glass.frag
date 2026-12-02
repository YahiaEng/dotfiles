#version 440
// Bake with: qsb --qt6 -o window-glass.frag.qsb window-glass.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 panelSize;
    vec2 cropScale;
    vec4 tint;
    vec2 lumaRange;
};
layout(binding = 1) uniform sampler2D wallpaper;

// Roll highlights off gradually so bright skies retain detail on dark themes.
// Applying the same curve to distance from white protects dark text on light themes.
float shoulder(float value, float limit) {
    float knee = 0.65 * limit;
    float excess = max(0.0, value - knee);
    return min(value, knee) + excess / (1.0 + excess / max(limit - knee, 0.00001));
}

void main() {
    vec2 uv = qt_TexCoord0;
    vec2 edge = min(uv, 1.0 - uv) * panelSize;
    float distance = min(edge.x, edge.y);
    vec2 side = sign(0.5 - uv);
    vec2 normal = side * vec2(1.0 - smoothstep(-7.0, 7.0, edge.x - edge.y),
                              smoothstep(-7.0, 7.0, edge.x - edge.y));

    // A rounded lip bends the image most strongly just inside the rim.
    float lip = 1.0 - smoothstep(0.0, 54.0, distance);
    vec2 bend = normal * (43.0 * lip * lip) / panelSize;
    vec2 sampleAt = 0.5 + ((uv - 0.5) * 0.92 + bend) * cropScale;
    vec2 spread = cropScale * 3.5 / panelSize;
    vec3 field = 0.4 * texture(wallpaper, sampleAt).rgb;
    field += 0.15 * texture(wallpaper, sampleAt + spread).rgb;
    field += 0.15 * texture(wallpaper, sampleAt - spread).rgb;
    field += 0.15 * texture(wallpaper, sampleAt + vec2(spread.x, -spread.y)).rgb;
    field += 0.15 * texture(wallpaper, sampleAt + vec2(-spread.x, spread.y)).rgb;

    // Leave the center quiet behind text. Light catches the top and left bevels.
    vec3 body = mix(tint.rgb, field, 0.76 + 0.18 * lip);
    vec3 linearBody = mix(body / 12.92, pow((body + 0.055) / 1.055, vec3(2.4)), step(0.04045, body));
    float luma = dot(linearBody, vec3(0.2126, 0.7152, 0.0722));
    if (lumaRange.y < 1.0) {
        linearBody *= shoulder(luma, lumaRange.y) / max(luma, 0.00001);
    } else {
        float whiteDistance = 1.0 - luma;
        linearBody = 1.0 - (1.0 - linearBody) * shoulder(whiteDistance, 1.0 - lumaRange.x) / max(whiteDistance, 0.00001);
    }
    body = mix(12.92 * linearBody, 1.055 * pow(linearBody, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, linearBody));
    float glint = (1.0 - smoothstep(0.0, 2.4, distance)) * (0.18 + 0.16 * dot(normal, vec2(0.5)));
    // A broad reflection across the curved upper face stays visible even
    // when the wallpaper itself has little contrast.
    float shine = 1.0 - smoothstep(0.02, 0.28, abs(uv.x * 0.43 + uv.y - 0.29));
    body = mix(body, mix(vec3(0.69, 0.86, 0.92), tint.rgb, 0.28), 0.20 * shine * shine);
    fragColor = vec4(mix(body, vec3(1.0), glint + 0.12 * lip * lip), 1.0) * qt_Opacity;
}
