#include <metal_stdlib>
using namespace metal;
struct Frame { float2 size; float time, dt; float2 start, end; float gain; };
vertex float4 fullQuad(uint i [[vertex_id]]) {
    return float4(i==1 ? 3. : -1., i==2 ? 3. : -1., 0., 1.);
}
static float grainHash(float2 p) {
    return fract(sin(dot(p, float2(127.1, 311.7))) * 43758.5453);
}

// xy velocity and zw elastic displacement, in short-side units.
constexpr sampler linearEdge(coord::normalized, filter::linear, address::clamp_to_edge);
fragment float4 flow(float4 pos [[position]], constant Frame &f [[buffer(0)]],
                     texture2d<float> prev [[texture(0)]]) {
    if (f.dt < 0.) return 0.;
    float2 uv = pos.xy / float2(prev.get_width(),prev.get_height());
    float2 scale = f.size/min(f.size.x,f.size.y);
    float2 v = prev.sample(linearEdge,uv).xy;
    float2 back = uv - .58*v*f.dt/scale;
    float2 dx = float2(.006,0.)/scale, dy = float2(0.,.006)/scale;
    float4 avg = (prev.sample(linearEdge,back+dx)+prev.sample(linearEdge,back-dx)
                + prev.sample(linearEdge,back+dy)+prev.sample(linearEdge,back-dy))*.25;
    float4 s = mix(prev.sample(linearEdge,back),avg,1.-exp(-22.*f.dt));
    float2 motion = (f.end-f.start)*scale;
    float2 d = (uv-f.start)*scale;
    d -= motion*saturate(dot(d,motion)/max(dot(motion,motion),1e-7));
    float r = dot(d,d);
    float2 impulse = motion*min(1.,.075/max(length(motion),.00001))*f.gain;
    v = (s.xy - s.zw*7.*f.dt)*exp(-4.6*f.dt);
    v += impulse*4.8*(exp(-r*88.)-.18*exp(-r*24.));
    v /= max(1.,length(v)/1.25);
    return float4(v,(s.zw+v*f.dt)*exp(-1.1*f.dt));
}

float band(float x,float width) { return exp(-x*x/(width*width)); }
float3 nacre(float thickness,float tilt) {
    float path = thickness*sqrt(1.-.45*tilt*tilt);
    return .5+.5*cos(18.22*path/float3(640.,535.,450.));
}
fragment float4 paint(float4 pos [[position]],constant Frame &f [[buffer(0)]],
                      texture2d<float> field [[texture(0)]]) {
    float2 uv = pos.xy/f.size;
    float2 p = (uv-.5)*f.size/min(f.size.x,f.size.y);
    float4 wake = field.sample(linearEdge,uv);
    float t = f.time*.19;
    float2 q = p - wake.zw*.55;
    float u = dot(q,float2(.88,-.48)), v = dot(q,float2(.48,.88));
    float a = 3.6*u+1.8*v+t;
    float b = 5.1*v-2.6*u-.63*t;
    float x = v+.052*sin(4.2*u-5.3*v+t*.45)+.105*sin(a)+.055*sin(b)+.035*cos(7.*u+3.*v+t);
    float h = sin(12.*x+.7*sin(4.*u-t))+.34*sin(23.*x+2.3*u+t)
            +.2*cos(34.*v+4.*sin(3.*u+.4*t))+.32*sin(6.*u-4.*v);
    float2 slope = float2(dfdx(h),dfdy(h))*min(f.size.x,f.size.y)*.043;
    float3 n = normalize(float3(-slope,1.));
    float l = dot(n,float3(-.34,-.69,.63));
    float2 inner = p-wake.zw*1.38-wake.xy*.055;
    float m = sin(4.7*inner.x+3.2*inner.y+.95*sin(6.*inner.y-t)+t*.62);
    float k = cos(7.*inner.y-3.*inner.x+1.4*m+t*.43);
    float orient = .52*m+.29*k+.28*n.x+.17*n.y;
    float3 pearl = nacre(500.+64.*k+52.*m+.5*h,orient);
    float3 film = nacre(377.+38.*sin(a+b)+24.*h,1.-n.z);
    float3 ink = float3(.035,.047,.086);
    float3 body = mix(ink,float3(.28,.32,.42),smoothstep(-.8,1.1,l)*(.65+.22*h));
    float depth = smoothstep(-.5,1.25,l+.27*h);
    body += depth*(.14+.48*band(orient-.15,.45))*(.29+.71*pearl);
    float sheen = band(n.y+.36+.20*n.x,.24)*(.46+.26*cos(a));
    float streak = band(n.y+.38+.21*n.x,.052)*band(n.x+.26,.4);
    float rim = band(n.y-.66+.2*n.x,.14);
    body += sheen*(.52+.48*film)+rim*(.08+.26*pearl);
    body += float3(1.,.84,.58)*(.43*streak+.16*depth*depth);
    body *= 1.-.24*dot(p,p);
    float3 hot = max(body-.65,0.);
    body = min(body,.65)+.35*(1.-exp(-hot*2.86));
    body += (grainHash(pos.xy)-.5)*.012;
    return float4(body,1.);
}
