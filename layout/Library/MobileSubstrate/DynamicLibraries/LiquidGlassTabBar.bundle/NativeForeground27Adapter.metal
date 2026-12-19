// Append after NativeForeground27.metal and the existing native SDF/vertex.
// P is centered, unscaled logical lens position. Texture affines carry the
// independent conversion from those points to the two full-scene textures.
vertex LG27ForegroundVarying lg27_foreground_vertex(uint id [[vertex_id]],constant LGDemoGeometry &g [[buffer(0)]]){
 float2 uv=float2(id&1,id>>1),point=g.rect.xy+uv*g.rect.zw;
 LG27ForegroundVarying out;out.position=float4(point.x/g.screen.x*2-1,1-point.y/g.screen.y*2,0,1);
 out.p=(uv-.5f)*g.rect.zw/select(float2(1),g.sdfScale,g.sdfScale>0);out.unusedInput=half4(0);return out;
}
fragment half4 lg27_foreground_sdf_field(LGNativeVarying in [[stage_in]],constant LGNativeSDF &sdf [[buffer(1)]]){
 return half4(lg_native_sdf(in.sdf_uv,sdf));
}
