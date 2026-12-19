// Recovered AIR helper from fixed_frag_lpf_cpf; provenance in reference.
static float4 lg_native_glass_displacement(float4 sdf,float4 params,float4 rotation){
 float v4={};
 float v5={};
 float v6={};
 float v7={};
 float v8={};
 float v9={};
 float v10={};
 float v11={};
 float v12={};
 float v13={};
 float v14={};
 float v15={};
 float v16={};
 bool v17={};
 float v18={};
 float v19={};
 float v20={};
 float v21={};
 bool v22={};
 int v23={};
 float v24={};
 float v25={};
 float v26={};
 float v27={};
 float v28={};
 float v29={};
 float v30={};
 float v31={};
 float v32={};
 float2 v33={};
 float v34={};
 float2 v35={};
 float v36={};
 float v37={};
 float2 v38={};
 float v39={};
 float2 v40={};
 float2 v41={};
 float v42={};
 float2 v43={};
 float v44={};
 float2 v45={};
 float2 v46={};
 float2 v47={};
 float v48={};
 float v49={};
 float v50={};
 float v51={};
 float2 v52={};
 float2 v53={};
 float2 v54={};
 float v55={};
 float v56={};
 float4 v57={};
 float4 v58={};
 float4 v59={};
 int block=0,previous=-1;while(true){switch(block){
 case 0:{
 v4=(sdf)[0];
 v5=(params)[2];
 v6=(v5+v4);
 v7=-(v6);
 v8=(params)[3];
 v9=(v7-v8);
 v10=fwidth(v9);
 v11=fast::max(v10,0x1.a36e2e0000000p-14f);
 v12=(v9/v11);
 v13=(v12+0x1.0000000000000p-1f);
 v14=saturate(v13);
 v15=(sdf)[3];
 v16=(v14*v15);
 v17=(v9<-0x1.4000000000000p+2f);
 v18=(v17?0x0.0p+0f:v16);
 v19=(params)[0];
 v20=(v7/v19);
 v21=saturate(v20);
 v22=(v21<0x1.0000000000000p+0f);
 v23=int(v22);
 v24=float(v23);
 v25=(v24*0x1.2bedfa0000000p-2f);
 v26=(0x1.0000000000000p+0f-v25);
 v27=(0x1.0000000000000p+0f-v21);
 v28=(v27*v27);
 v29=(0x1.0000000000000p+0f-v28);
 v30=fast::sqrt(v29);
 v31=(params)[1];
 v32=mix(v26,v30,v31);
 v33=float2((sdf)[1],(sdf)[2]);
 v34=(rotation)[0];
 v35=float2(0);
 v35[0]=v34;
 v36=(rotation)[1];
 v37=-(v36);
 v38=v35;
 v38[1]=v37;
 v39=dot(v33,v38);
 v40=float2(0);
 v40[0]=v39;
 v41=float2((rotation)[1],(rotation)[0]);
 v42=dot(v33,v41);
 v43=v40;
 v43[1]=v42;
 v44=(0x1.0000000000000p+0f-v32);
 v45=float2(0);
 v45[0]=v44;
 v46=float2((v45)[0],(v45)[0]);
 v47=(v43*v46);
 v48=(v6+v19);
 v49=(v48/v11);
 v50=(v49+0x1.0000000000000p-1f);
 v51=saturate(v50);
 v52=float2(0);
 v52[0]=v51;
 v53=float2((v52)[0],(v52)[0]);
 v54=(v47*v53);
 v55=(v54)[0];
 v56=(v54)[1];
 v57=float4(0,0,0,0x1.0000000000000p+0f);
 v57[0]=v55;
 v58=v57;
 v58[1]=v56;
 v59=v58;
 v59[2]=v18;
 return v59;
 }
 default:return float4(0);
 }}}
struct LTBDisplacementUniforms {LGNativeSDF sdf;float4 parameters;float4 rotation;};
fragment float4 ltb_displacement_field(LGNativeVarying in [[stage_in]],constant LTBDisplacementUniforms&u [[buffer(1)]]) {
 return lg_native_glass_displacement(lg_native_sdf(in.sdf_uv,u.sdf),u.parameters,u.rotation);
}

// Host fusion of the recovered SDF map and displacement_map_lpf AIR.
// Field is signed RG, coverage B. CA sourceScale / textureSize cancels
// the pixel scale here because vertex source UV is in logical points.
// Keep the original uniform ABI for already-loaded older hosts.
struct LTBSampleMapUniforms { LGNativeSDF sdf; float4 parameters; float4 rotation; float4 mat; float2 clamp; float2 offset; };
fragment float4 ltb_sample_map(LGNativeVarying in [[stage_in]],constant LTBSampleMapUniforms &u [[buffer(1)]],texture2d<float> source [[texture(3)]],constant float &edr [[buffer(6)]]) {
 constexpr sampler s(coord::normalized,address::clamp_to_edge,filter::linear);
 float4 mask=lg_native_glass_displacement(lg_native_sdf(in.sdf_uv,u.sdf),u.parameters,u.rotation);
 float2 v=mask.rg-u.offset;
 float2 delta=float2(dot(v,u.mat.xy),dot(v,u.mat.zw));
 // 27.1 displacement_map_lpf rejects coverage below exactly 1/255.
 if(mask.b<1.f/255.f)return float4(0);
 float4 color=source.sample(s,min(u.clamp,in.src_uv+delta))*mask.b;
 color.rgb*=edr;return color;
}

struct LTBPlacedSampleMapUniforms { LGNativeSDF sdf; float4 parameters; float4 rotation; float4 mat; float2 clamp; float2 offset; float4 sourceMap; float clipSource; };
fragment float4 ltb_sample_map_placed(LGNativeVarying in [[stage_in]],constant LTBPlacedSampleMapUniforms &u [[buffer(1)]],texture2d<float> source [[texture(3)]],constant float &edr [[buffer(6)]]) {
 constexpr sampler s(coord::normalized,address::clamp_to_edge,filter::linear);
 float4 mask=lg_native_glass_displacement(lg_native_sdf(in.sdf_uv,u.sdf),u.parameters,u.rotation);
 float2 v=mask.rg-u.offset;
 float2 delta=float2(dot(v,u.mat.xy),dot(v,u.mat.zw));
 // 27.1 displacement_map_lpf rejects coverage below exactly 1/255.
 if(mask.b<1.f/255.f)return float4(0);
 // Host source placement is independent of the recovered displacement field.
 // A cached local glyph image can follow a moving/scaling row on GPU.
 float2 uv=min(u.clamp,in.src_uv+delta)*u.sourceMap.xy+u.sourceMap.zw;
 if(u.clipSource>0&&(any(uv<0)||any(uv>1)))return float4(0);
 float4 color=source.sample(s,uv)*mask.b;
 color.rgb*=edr;return color;
}
