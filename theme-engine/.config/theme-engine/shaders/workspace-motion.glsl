// Adapters provide atlasOutgoing/atlasIncoming with top-left UVs and
// premultiplied RGBA. The size is the transformed logical output size.
const int atlasSplit = 0;
const int atlasPush = 1;
const int atlasGlide = 2;
const int atlasRedraw = 3;
const int atlasSheet = 4;
const int atlasTiles = 5;

float atlasCubic(float t, vec2 control) {
    float u = 1.0 - t;
    return 3.0 * u * t * (u * control.x + t * control.y) + t * t * t;
}

float atlasEase(float p, vec4 control) {
    float lo = 0.0;
    float hi = 1.0;
    for (int i = 0; i < 14; ++i) {
        float mid = (lo + hi) * 0.5;
        if (atlasCubic(mid, control.xz) < p) lo = mid;
        else hi = mid;
    }
    return atlasCubic((lo + hi) * 0.5, control.yw);
}

vec4 atlasWorkspace(int effect, vec2 uv, vec2 size, float progress, float direction) {
    if (progress <= 0.0) return atlasOutgoing(uv);
    if (progress >= 1.0) return atlasIncoming(uv);

    float signX = direction < 0.0 ? -1.0 : 1.0;
    if (effect == atlasSplit) {
        float p = progress * progress * (3.0 - 2.0 * progress);
        float offset = p * 0.5;
        if (uv.y < 0.5 - offset) return atlasOutgoing(uv + vec2(0.0, offset));
        if (uv.y >= 0.5 + offset) return atlasOutgoing(uv - vec2(0.0, offset));
        return atlasIncoming(uv);
    }
    if (effect == atlasPush) {
        float p = 1.0 - pow(1.0 - progress, 3.0);
        vec2 push = vec2(signX * 0.08, 0.0);
        return mix(atlasOutgoing(clamp(uv + push * p, 0.0, 1.0)),
                   atlasIncoming(clamp(uv - push * (1.0 - p), 0.0, 1.0)), p);
    }
    if (effect == atlasGlide || effect == atlasSheet) {
        float p = effect == atlasGlide
            ? atlasEase(progress, vec4(0.36, 0.0, 0.18, 1.0))
            : atlasEase(progress, vec4(0.32, 0.0, 0.20, 1.0));
        float edgeDistance = (signX > 0.0 ? 1.0 - uv.x : uv.x) - p;
        vec2 source = uv + vec2(signX * p, 0.0);
        if (edgeDistance > 0.0) return atlasOutgoing(source);
        if (effect == atlasGlide) return atlasIncoming(source - vec2(signX, 0.0));

        vec4 paper = atlasIncoming(uv);
        float shadow = 1.0 - smoothstep(0.0, 12.0, -edgeDistance * size.x);
        paper.rgb *= 1.0 - 0.22 * shadow;
        return paper;
    }
    if (effect == atlasRedraw) {
        float y = signX > 0.0 ? uv.y : 1.0 - uv.y;
        float delta = (y - progress) * size.y;
        vec4 scene = delta <= 0.0 ? atlasIncoming(uv) : atlasOutgoing(uv);
        float line = 1.0 - smoothstep(0.4, 1.4, abs(delta));
        scene.rgb = mix(scene.rgb, vec3(0.46, 0.48, 0.42) * scene.a, 0.35 * line);
        return scene;
    }

    vec2 tileCount = max(vec2(1.0), ceil(size / 16.0));
    vec2 tile = min(floor(uv * size / 16.0), tileCount - 1.0);
    if (signX < 0.0) tile = tileCount - 1.0 - tile;
    float diagonal = (tile.x + tile.y + 0.5) / max(1.0, tileCount.x + tileCount.y - 1.0);
    float beat = floor(progress * 8.0) / 8.0;
    return diagonal < beat ? atlasIncoming(uv) : atlasOutgoing(uv);
}
