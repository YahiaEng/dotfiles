#version 440
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140,binding=0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity; float phase; float scene; vec2 extent;
    vec4 accent; vec4 highlight; vec4 paper;
};
layout(binding=1) uniform sampler2D glyphs;
float hash(float n) { return fract(sin(n*12.9898)*4375.5453); }
float disc(vec2 p,float r){return 1.-smoothstep(r-.006,r+.006,length(p));}
float box(vec2 p,vec2 size){return 1.-smoothstep(-.005,.005,max(abs(p.x)-size.x,abs(p.y)-size.y));}
void main(){
    vec2 uv=qt_TexCoord0;
    vec3 color=accent.rgb;
    float alpha;
    if(scene<0.5){
        vec2 cell=uv*extent/vec2(12.,17.);
        float column=floor(cell.x), speed=2.+5.*hash(column+4.);
        float y=cell.y-phase*speed;
        float trail=mod(-floor(y)+floor(hash(column)*37.),21.);
        float bright=.12+.88*exp(-trail*.14);
        float id=floor(32.*hash(column*83.+floor(y)*1.3+floor(phase*.65+hash(column))));
        vec2 tile=vec2(mod(id,16.),floor(id/16.));
        vec2 local=vec2(fract(cell.x),fract(y));
        alpha=texture(glyphs,(tile+local)/vec2(16.,2.)).a*bright;
        color=mix(accent.rgb,highlight.rgb,bright*bright);
    }else if(scene<1.5){
        float x=uv.x*2.-1.;
        float ridge=.30-.16*pow(abs(x),.85)+.045*sin(x*8.+phase*.23);
        float depth=max(.008,uv.y-ridge);
        vec2 grid=vec2(x/(depth+.17)*3.7,1.6/(depth+.09)+phase*.90);
        vec2 line=abs(fract(grid-.5)-.5)/max(fwidth(grid),vec2(.001));
        float mesh=(1.-smoothstep(.30,1.15,min(line.x,line.y)))*smoothstep(.0,.065,depth);
        float sun=disc((uv-vec2(.62,.26))*vec2(extent.x/extent.y,1.),.13);
        float floorMask=smoothstep(ridge-.008,ridge+.01,uv.y);
        color=mix(highlight.rgb,mix(paper.rgb,accent.rgb,mesh),floorMask);
        alpha=mix(sun,.09+.90*mesh,floorMask);
    }else{
        vec2 p=vec2((uv.x-.5)*2.65,uv.y);
        p.x-=mix(-1.96,2.76,fract(phase/15.+.39));
        float body=box(p-vec2(.06,.55),vec2(.42,.108))+box(p-vec2(-.38,.48),vec2(.14,.18));
        body*=1.-box(p-vec2(-.38,.415),vec2(.082,.065));
        body+=box(p-vec2(-.38,.285),vec2(.18,.02))+box(p-vec2(.30,.39),vec2(.042,.085))+box(p-vec2(.30,.303),vec2(.065,.018));
        body+=box(p-vec2(-.04,.68),vec2(.54,.025));
        // Tender, coal load, coupling, dome and the pilot ahead of the boiler.
        body+=box(p-vec2(-.89,.60),vec2(.23,.10))+box(p-vec2(-.60,.68),vec2(.1,.012));
        body+=disc((p-vec2(-.88,.52))*vec2(.6,1.),.095);
        body+=disc(p-vec2(.02,.45),.058)+box(p-vec2(.46,.55),vec2(.023,.14));
        float pilot=step(.45,p.x)*step(p.x,.65)*step(.56+(p.x-.45)*.85,p.y)*step(p.y,.73);
        body+=pilot;
        float wheels=0.;
        for(int i=0;i<4;i++){
            vec2 w=p-vec2(-.42+float(i)*.23,.72);
            float ring=disc(w,.091)-disc(w,.066);
            float spoke=box(vec2(dot(w,vec2(cos(phase*5.),sin(phase*5.))),dot(w,vec2(-sin(phase*5.),cos(phase*5.)))),vec2(.012,.08));
            wheels+=ring+spoke;
        }
        wheels+=disc(p-vec2(-1.05,.72),.064)+disc(p-vec2(-.74,.72),.064);
        vec2 crank=.035*vec2(cos(phase*5.),sin(phase*5.));
        wheels+=box(p-vec2(-.075,.72)-crank,vec2(.35,.009));
        float smoke=0.;
        for(int i=0;i<5;i++){
            float age=fract(phase*.6+float(i)/5.);
            smoke+=disc(p-vec2(.30-age*.50,.26-age*.23),.018+age*.057)*(1.-age)*.65;
        }
        float track=box(uv-vec2(.5,.825),vec2(.47,.006));
        color=mix(accent.rgb,highlight.rgb,clamp(wheels+smoke,0.,1.));
        alpha=clamp(body+wheels+smoke+track*.6,0.,1.);
    }
    alpha*=smoothstep(0.,.08,min(uv.x,1.-uv.x))*smoothstep(0.,.08,min(uv.y,1.-uv.y))*qt_Opacity;
    fragColor=vec4(color*alpha,alpha);
}
