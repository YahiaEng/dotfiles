#version 440
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140,binding=0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity; float phase; float scene; vec2 extent;
    vec4 accent; vec4 highlight; vec4 paper; float localHour;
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
    }else if(scene<2.5){
        // A square sprite pixel retains its aspect as the viewport widens.
        float unit=max(1.,floor(extent.y/44.));
        vec2 px=floor(uv*extent/unit);
        vec2 span=extent/unit;
        float ground=floor(span.y*.8);
        vec2 p=vec2(px.x-floor(mix(-12.,span.x+76.,fract(phase/15.+.48))), ground-px.y);
        float hill=ground-8.-floor(4.*sin(px.x*.07)+2.*cos(px.x*.11));
        color=mix(paper.rgb,accent.rgb,.35);
        alpha=px.y>=hill ? .48 : 0.;
        if(px.y==ground+1. || (px.y==ground+2. && mod(px.x,5.)<3.)){
            color=accent.rgb; alpha=.8;
        }
        bool boiler=p.x>=-13. && p.x<=5. && p.y>=4. && p.y<=10.;
        bool cab=p.x>=-22. && p.x<=-14. && p.y>=3. && p.y<=14.;
        bool roof=p.x>=-23. && p.x<=-13. && p.y==15.;
        bool chimney=p.x>=1. && p.x<=3. && p.y>=10. && p.y<=14.;
        bool chassis=p.x>=-68. && p.x<=6. && p.y==3.;
        float coachX=mod(-p.x-25.,22.);
        bool coach=p.x<=-25. && p.x>=-68. && coachX<20. && p.y>=4. && p.y<=12.;
        bool window=(coach && mod(coachX,5.)<3. && p.y>=8. && p.y<=10.)
            || (cab && p.x>=-20. && p.x<=-17. && p.y>=10. && p.y<=13.);
        if(boiler || cab || roof || chimney || chassis || coach){
            color=window ? highlight.rgb : accent.rgb; alpha=1.;
        }
        if(p.x>=-67. && p.x<=5. && length(vec2(mod(p.x+2.,7.)-3.,p.y-2.))<2.4){
            color=highlight.rgb; alpha=1.;
        }
        for(int i=0;i<4;i++){
            float age=fract(phase*.48+float(i)*.25);
            if(length(p-floor(vec2(2.-age*12.,16.+age*9.)))<1.+age*2.){
                color=highlight.rgb; alpha=.75*(1.-age);
            }
        }
    }else{
        float daylight=smoothstep(5.,8.,localHour)*(1.-smoothstep(17.,20.,localHour));
        float twilight=max(0.,1.-abs(localHour-6.5)/2.)+max(0.,1.-abs(localHour-18.5)/2.);
        color=mix(paper.rgb,mix(accent.rgb,highlight.rgb,twilight),.12+uv.y*(.25+.35*daylight));
        float x=uv.x*extent.x/max(1.,extent.y);
        vec2 orb=vec2((uv.x-.72)*extent.x/extent.y,uv.y-.23);
        if(length(orb)<.075) color=highlight.rgb;
        for(int i=0;i<2;i++){
            float column=x*(7.+float(i)*3.)+float(i)*19.;
            float top=.72-.30*hash(floor(column))+.19*float(i);
            if(uv.y>top){
                color=mix(paper.rgb,accent.rgb,.36-.23*float(i));
                if(fract(column*4.)<.27 && fract(uv.y*30.)<.35)
                    color=mix(color,highlight.rgb,.65*(1.-daylight));
            }
        }
        alpha=1.;
    }
    alpha*=qt_Opacity;
    fragColor=vec4(color*alpha,alpha);
}
