#version 440
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140,binding=0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity; mat4 low; mat4 high;
    vec4 accent; vec2 extent; float density;
};
// The Qt 6 bundle also targets GLSL 100 ES. Use constant matrix indices
// and floating-point modulo on that backend.
float level(mat4 bank, float band) {
    float column = mod(band, 4.);
    vec4 samples = column < 1. ? bank[0] : column < 2. ? bank[1] : column < 3. ? bank[2] : bank[3];
    float row = floor(mod(band, 16.) / 4.);
    return row < 1. ? samples.x : row < 2. ? samples.y : row < 3. ? samples.z : samples.w;
}
void main() {
    float column = min(density-1., floor(qt_TexCoord0.x*density));
    float band = floor(column*32./density);
    float peak = band < 16. ? level(low, band) : level(high, band);
    vec2 p = vec2((fract(qt_TexCoord0.x*density)-0.5)*extent.x/density,(1.-qt_TexCoord0.y)*extent.y);
    float r = min(3.,extent.x/density*0.28);
    float h = r + peak*max(0.,extent.y-2.*r);
    float d = length(vec2(p.x,p.y-clamp(p.y,r,h)));
    fragColor = accent * ((1.-smoothstep(r-0.7,r+0.7,d))*qt_Opacity);
}
