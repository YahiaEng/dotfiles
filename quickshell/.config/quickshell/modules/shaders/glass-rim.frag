#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float cornerRadius;
    float intensity;
    vec2 sizePx;
    vec2 lightPx;
};

void main() {
    vec2 point = qt_TexCoord0 * sizePx;
    vec2 centered = point - sizePx * 0.5;
    float radius = min(cornerRadius, min(sizePx.x, sizePx.y) * 0.5);
    vec2 q = abs(centered) - sizePx * 0.5 + radius;
    vec2 corner = max(q, 0.0);
    float depth = radius - length(corner) - min(max(q.x, q.y), 0.0);
    vec2 face = q.x > q.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
    vec2 normal = sign(centered) * normalize(corner + 0.001 * face);
    vec2 lightDir = normalize(lightPx - sizePx * 0.5 + vec2(0.01));
    float lit = dot(normal, lightDir);
    float highlight = 0.19 + 0.65 * pow(max(lit, 0.0), 2.0) + 0.28 * pow(max(-lit, 0.0), 5.0);
    float coverage = smoothstep(-0.5, 0.5, depth);
    float rim = 1.0 - smoothstep(0.6, 1.8, depth);
    float bevel = exp(-max(depth, 0.0) / 4.0);
    float shadow = 0.19 * exp(-abs(depth - 2.8) / 1.25);
    float shine = highlight * (rim + 0.22 * bevel);
    float alpha = clamp(shine + shadow, 0.0, 1.0);
    fragColor = vec4(vec3(min(shine, alpha)), alpha) * coverage * intensity * qt_Opacity;
}
