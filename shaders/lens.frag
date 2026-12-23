#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform Params {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 extent;
    vec2 cursor;
    float radius;
    float blurPx;
    float bend;
    float dark;
    float hover;
    float paddingPx;
    float tint;
    float cheap;
};
layout(binding = 1) uniform sampler2D scene;

float roundedBox(vec2 p, vec2 halfSize, float r) {
    vec2 q = abs(p) - halfSize + r;
    return length(max(q, 0.0)) + min(max(q.x,q.y), 0.0) - r;
}

vec3 blurAt(vec2 uv, vec2 stepSize) {
    vec3 c = texture(scene,uv).rgb;
    if (blurPx < .1) return c;
    // 两个错开的采样环，低档仅使用第一环。场景纹理已按质量档降采样。
    vec3 sum = c * 2.;
    for (int k = 0; k < 8; ++k) {
        float a = float(k) * .78539816;
        sum += texture(scene,uv + vec2(cos(a),sin(a)) * stepSize * .47).rgb;
        if (cheap < .5) {
            a += .39269908;
            sum += .55 * texture(scene,uv + vec2(cos(a),sin(a)) * stepSize).rgb;
        }
    }
    return sum / (cheap > .5 ? 10. : 14.4);
}

void main() {
    vec2 size = extent + 2. * paddingPx;
    vec2 p = (qt_TexCoord0 - .5) * size;
    vec2 h = extent * .5;
    float r = min(radius, min(h.x,h.y));
    float d = roundedBox(p,h,r);
    float aa = max(fwidth(d),.25);
    float inside = 1. - smoothstep(-aa*.62,aa*.62,d);
    float shade = roundedBox(p-vec2(0.,6.),h,r);
    float shadow = .29 * exp(-max(shade,0.)*.185) * (1.-smoothstep(14.,21.,shade));
    vec4 under = vec4(vec3(.026,.031,.08)*shadow, shadow);
    if (inside <= 0.) { fragColor = under*qt_Opacity; return; }

    vec2 q = abs(p) - h + r;
    vec2 n = sign(p) * normalize(max(q,vec2(.0001)));
    float depth = max(0.,-d);
    float lip = pow(1.-smoothstep(0.,min(29.,r),depth),2.);
    float lens = step(.01,bend);
    // 法线内移形成局部放大，向中心平滑归零，色散限制在边缘。
    vec2 uv = qt_TexCoord0 - n * bend * lip / size;
    vec3 c = blurAt(uv, vec2(blurPx)*(1.-.84*lip*lens)/size);
    if (lens > 0. && lip > .04) {
        vec2 shift = n * lip * 1.25 / size;
        c.r = mix(c.r,texture(scene,uv+shift).r,.48*lip);
        c.b = mix(c.b,texture(scene,uv-shift).b,.48*lip);
    }
    vec3 dye = mix(vec3(.97,.985,1.),vec3(.025,.05,.125),dark);
    c = mix(c, dye, (tint + .08*dark + .09*hover) * (1.-.62*lip*lens));
    float light = dot(n,vec2(-.53,-.848));
    float shine = exp(-length(p+h-cursor)/95.);
    float rim = 1.-smoothstep(.45,1.55,depth);
    float bevel = exp(-abs(depth-3.)*.6);
    c *= 1. - lens*.24*(1.-light)*.5*exp(-depth*.17);
    c += vec3(.91,.96,1.) * (rim*(.21+lens*(.18+.43*abs(light)+shine))
        + lens*(bevel*.18*max(light,0.) + shine*(.13+.43*lip)
        + .095*pow(abs(light),4.)*lip));
    fragColor = mix(under,vec4(c,1.),inside)*qt_Opacity;
}
