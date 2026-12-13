#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float diameter;
    float travel;
    float winding;
    vec2 sizePx;
    vec4 paperColor;
    vec4 coreColor;
};
layout(binding = 1) uniform sampler2D stockTexture;

float coverage(float distance) {
    float feather = max(fwidth(distance) * 0.65, 0.001);
    return 1.0 - smoothstep(-feather, feather, distance);
}

vec4 over(vec4 back, vec3 color, float opacity) {
    return vec4(color * opacity, opacity) + back * (1.0 - opacity);
}

void main() {
    const float tau = 6.2831853;
    // Coordinates in diameters. Light falls across the width of the sheet.
    vec2 px = qt_TexCoord0 * sizePx;
    vec2 p = px / max(diameter, 0.5) - vec2(0.0, 0.54);
    float fromEnd = min(p.x, sizePx.x / max(diameter, 0.5) - p.x);
    float y = p.y * 2.0 - 1.0;
    float shadowMask = smoothstep(0.04, 0.32, fromEnd);
    float shadow = 0.32 * exp(-abs(p.y - 0.025) * 8.0)
        + 0.19 * exp(-abs(p.y - 0.94) * 13.0);
    vec4 result = over(vec4(0.0), coreColor.rgb * 0.44, shadow * shadowMask);

    // Project the paper texture around the cylinder instead of sliding a flat strip.
    float across = clamp(y, -1.0, 1.0);
    float toward = sqrt(max(0.0, 1.0 - across * across));
    float angle = asin(across);
    vec2 stockUv = fract(vec2(px.x, travel + angle * diameter * 0.5) / 384.0);
    vec4 fibers = texture(stockTexture, stockUv);
    vec3 paper = paperColor.rgb * (1.0 - fibers.a) + fibers.rgb;
    float diffuse = max(0.0, dot(vec2(across, toward), vec2(-0.61, 0.79)));
    float bounce = 0.12 * smoothstep(0.5, 1.0, across);
    float wrapLight = 0.66 + 0.44 * diffuse + bounce;
    float seam = 1.0 - smoothstep(0.0, 0.085, p.y);
    float body = coverage(max(abs(y) * 0.5 - 0.5, 0.26 - fromEnd));
    result = over(result, paper * (wrapLight - 0.12 * seam), body);

    // The winding phase rotates the spiral visible on each cut end of the roll.
    vec2 cap = vec2((fromEnd - 0.29) / 0.265, y);
    float radius = length(cap);
    float theta = atan(cap.y, cap.x + 0.00001);
    float spiral = (0.5 + 0.5 * cos(radius * 3.4 * tau - theta + winding));
    float grooves = pow(spiral, 5.0) * smoothstep(0.26, 0.47, radius);
    float edge = smoothstep(0.79, 0.99, radius);
    float hub = 1.0 - smoothstep(0.20, 0.28, radius);
    vec3 endPaper = paperColor.rgb * (0.84 - 0.19 * grooves - 0.13 * edge - 0.09 * cap.y);
    vec3 endFace = mix(endPaper, coreColor.rgb * (0.99 - 0.14 * cap.y), hub);
    result = over(result, endFace, coverage(radius - 1.0));
    fragColor = result * qt_Opacity;
}
