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
    vec2 point = (uv - 0.5) * panelSize;
    float radius = min(16.0, min(panelSize.x, panelSize.y) * 0.5);
    vec2 q = abs(point) - panelSize * 0.5 + radius;
    vec2 corner = max(q, 0.0);
    float depth = radius - length(corner) - min(max(q.x, q.y), 0.0);
    vec2 face = q.x > q.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
    vec2 inward = -sign(point) * normalize(corner + 0.001 * face);
    float lip = 1.0 - smoothstep(0.0, 40.0, depth);
    vec2 bend = inward * (32.0 * lip * lip) / panelSize;
    vec2 sampleAt = 0.5 + ((uv - 0.5) * 0.94 + bend) * cropScale;
    vec2 spread = cropScale * 3.5 / panelSize;
    vec3 field = 0.4 * texture(wallpaper, sampleAt).rgb;
    field += 0.15 * texture(wallpaper, sampleAt + spread).rgb;
    field += 0.15 * texture(wallpaper, sampleAt - spread).rgb;
    field += 0.15 * texture(wallpaper, sampleAt + vec2(spread.x, -spread.y)).rgb;
    field += 0.15 * texture(wallpaper, sampleAt + vec2(-spread.x, spread.y)).rgb;

    // Chromatic separation is confined to the lens, leaving the face neutral.
    vec2 dispersion = bend * cropScale * 0.045;
    field.r = mix(field.r, texture(wallpaper, sampleAt + dispersion).r, lip);
    field.b = mix(field.b, texture(wallpaper, sampleAt - dispersion).b, lip);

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
    fragColor = vec4(body, 1.0) * smoothstep(-0.5, 0.5, depth) * qt_Opacity;
}
