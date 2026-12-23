#version 440
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140,binding=0) uniform Optics {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 extent;
    vec4 region; // texture origin, reciprocal dimensions
    vec4 profile; // radius, bevel width, displacement, rim width
    vec4 light; // strength, dark theme, elevation, material
    vec4 gesture; // pointer direction, hover and compression
};
layout(binding=1) uniform sampler2D backdrop;
float box(vec2 p,vec2 h,float r){
    vec2 q=abs(p)-h+r;
    return length(max(q,0.))+min(0.,max(q.x,q.y))-r;
}
float bell(float t){return exp(-t*t);}
void main(){
    vec2 raw=(qt_TexCoord0-.5)*(extent+12.);
    float push=gesture.w;
    vec2 p=raw-vec2(0.,push*.75);
    vec2 h=.5*extent*(1.-.016*push);
    float r=min(profile.x,min(h.x,h.y));
    float d=box(p,h,r), aa=max(.25,fwidth(d));
    float coverage=1.-smoothstep(-.58*aa,.58*aa,d);
    float lift=light.z*(1.-push*.78);
    float sd=box(p-vec2(0.,lift),h,r);
    float shadow=(.19+.18*light.y)*(1.-push*.45)*exp(-max(sd,0.)*.64)*(1.-smoothstep(3.,5.,sd));
    vec4 under=vec4(vec3(.015,.029,.064)*shadow,shadow);
    vec2 q=abs(p)-h+r;
    vec2 n=sign(p)*(length(max(q,0.))>.0001?normalize(max(q,0.)):
        (q.x>q.y?vec2(1,0):vec2(0,1)));
    float z=max(0.,-d), bevel=1.-smoothstep(0.,profile.y,z);
    float slope=sqrt(bevel);
    vec2 uv=(region.xy+raw+extent*.5-n*profile.z*slope*(1.-.22*push))*region.zw;
    vec2 margin=.5*region.zw;
    vec3 env=texture(backdrop,clamp(uv,margin,1.-margin)).rgb;
    vec2 t=p/h;
    float k=light.x, warm=gesture.z, dark=light.y;
    float key=max(0.,dot(n,vec2(-.49,-.872)));
    float bounce=max(0.,dot(n,vec2(.55,.835)));
    float wide=bell((t.y+.9+.14*t.x)/.49);
    float face=bell((t.y-.96)/.38);
    float edge=bell((z-.32)/(profile.w*(.48+.26*key)+.09*aa));
    float band=bell((z-profile.y*.54)/(.45*profile.y));
    float spot=warm*bell((t.x-.68*gesture.x)/(.46-.18*push))*max(.0,.48-.45*n.y+.18*gesture.y*n.y);
    float fresnel=pow(slope,4.);
    vec3 c=mix(env,vec3(.65,.75,.89),.15+.055*warm);
    if(light.w==1.){ // cobalt absorption, with a brighter lower caustic
        c=mix(vec3(.009,.295,.785),env,.115);
        c+=vec3(.006,.07,.125)*(1.-t.y)*.46+vec3(.0,.13,.19)*face;
        c+=vec3(.0,.108,.21)*bevel;
        c*=1.-.15*push;
    }else if(light.w==2.)c=mix(env,vec3(.044,.072,.115),.59-.28*bevel);
    else if(light.w==3.)c=mix(env,vec3(.81,.91,1.),.87);
    else c+=mix(vec3(-.055,-.04,-.02),vec3(.03,.039,.052),dark)*(1.+warm*.6);
    c*=1.-(.07+.07*dark)*band*(.45+bounce)-.09*push;
    float spec=.095*wide*(1.-push*.68)+.042*face+.068*key*bevel;
    spec+=edge*(.05+.49*key*key*(.79-.29*t.x)+.27*bounce*bounce)+fresnel*.055;
    spec+=spot*(.33*edge+.21*bevel+.085*wide);
    // Reflected softbox image compressed into the two opposing shoulders.
    float upper=bell((z-.88-.6*bell((t.x+.65)*3.))/.95)*bell((t.x+.68)/.44);
    float lower=bell((z-.72)/.68)*bell((t.x-.59)/.5);
    spec+=.32*upper*key+.24*lower*bounce;
    spec+=.13*bell((t.x+.81+.17*t.y)/.24)*wide*(1.-push);
    spec+=.18*spot*bell((z-1.5)/1.18);
    c=mix(c,vec3(.90,.965,1.),clamp(spec*k,0.,.94));
    c-=vec3(.15,.12,.09)*(1.-dark)*edge*(1.-key);
    fragColor=mix(under,vec4(clamp(c,0.,1.),1.),coverage)*qt_Opacity;
}
