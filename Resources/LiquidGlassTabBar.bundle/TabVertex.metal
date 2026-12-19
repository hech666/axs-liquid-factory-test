// Logical points -> screen UV. Source image stays fixed when a glass moves.
struct LGDemoGeometry{float4 rect;float2 screen;float padding;float radius;float2 sdfScale;};
vertex LGNativeVarying lg_demo_vertex(uint id [[vertex_id]],constant LGDemoGeometry &g [[buffer(0)]]){
 float2 uv=float2(id&1,id>>1);float2 point=g.rect.xy+uv*g.rect.zw;
 LGNativeVarying o;o.position=float4(point.x/g.screen.x*2-1,1-point.y/g.screen.y*2,0,1);
 o.sdf_uv=(uv-.5)*g.rect.zw/select(float2(1),g.sdfScale,g.sdfScale>0);o.src_uv=point/g.screen;return o;
}
// Preserve the original entry point for already-loaded older hosts.
fragment float4 lg_demo_source(LGNativeVarying in [[stage_in]],texture2d<float> source [[texture(3)]]){
 constexpr sampler s(coord::normalized,address::clamp_to_edge,filter::linear);return source.sample(s,in.src_uv);
}
struct LTBSourceSampleUniforms{float4 map;float opacity;};
fragment float4 lg_demo_source_placed(LGNativeVarying in [[stage_in]],constant LTBSourceSampleUniforms &u [[buffer(0)]],texture2d<float> source [[texture(3)]]){
 constexpr sampler s(coord::normalized,address::clamp_to_edge,filter::linear);
 float2 uv=in.src_uv*u.map.xy+u.map.zw;if(any(uv<0)||any(uv>1))return float4(0);
 return source.sample(s,uv)*u.opacity;
}
struct LGDemoHighlightUniforms{LGNativeSDF sdf;float4 key,fill,shape,keyColor,fillColor;};
fragment float4 lg_demo_highlight(LGNativeVarying in [[stage_in]],constant LGDemoHighlightUniforms &u [[buffer(1)]]){
 return lg_native_key_fill(lg_native_sdf(in.sdf_uv,u.sdf),u.key,u.fill,u.shape,u.keyColor,u.fillColor);
}

// Host adapter: apply the separately recovered pocket to the live page texture
// on GPU before the original material graph samples it. Optical helpers above
// and in NativeOptics remain unchanged.
fragment float4 ltb_pocket_background(LGNativeVarying in [[stage_in]],constant float4 &rect [[buffer(0)]],texture2d<float> source [[texture(3)]],texture2d<float> pocket [[texture(4)]]){
 constexpr sampler s(coord::normalized,address::clamp_to_edge,filter::linear);
 float4 color=source.sample(s,in.src_uv);float2 uv=(in.src_uv-rect.xy)/rect.zw;
 if(all(uv>=0)&&all(uv<=1)){float4 overlay=pocket.sample(s,uv);color=overlay+color*(1-overlay.a);}
 return color;
}
