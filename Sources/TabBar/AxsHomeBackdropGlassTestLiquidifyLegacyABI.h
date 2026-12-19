#pragma once
#include <stddef.h>
#include <stdint.h>

/* Mirrors the Metal structs in the attached original bundle; LGNativeBGSdf is 320 bytes. */
typedef struct __attribute__((aligned(16))) { float arg[4], tr[4], arg2[4]; } AxsLiquidifyNativeSDF;
typedef struct __attribute__((aligned(8))) { uint16_t v[4]; } AxsLiquidifyHalf4;
typedef struct __attribute__((aligned(16))) {
 float displacement_mat[4];
 float inner_refraction_amount, inner_refraction_inv_height;
 float outer_refraction_amount, outer_refraction_inv_height;
 float refraction_threshold0, refraction_threshold1;
 float blur_radius, edge_bleed_blur_radius;
 float edge_bleed_amount, edge_bleed_inv_height;
 float shadow_amount, shadow_inv_height;
 float shadow_offset[2];
 float shadow_blur_radius, shadow_inv_radius;
 AxsLiquidifyHalf4 face_cm0, face_cm1, face_cm2;
 AxsLiquidifyHalf4 bleed_cm0, bleed_cm1, bleed_cm2;
 AxsLiquidifyHalf4 shadow_cm0, shadow_cm1, shadow_cm2;
 float shadow_contribution, shadow_face_opacity;
 float blur_alpha0, blur_alpha1, blur_alpha2, blur_alpha3;
 float blur_dist0, blur_dist1, blur_dist2, blur_dist3;
 float edge_bleed_dist0, edge_bleed_dist1;
 float edge_bleed_opacity, face_opacity;
 float bleed_darken[2];
 float shadow_dist_offset, shadow_opacity, refraction_opacity;
 float holding_tone_opacity, sdr_shadow_dist0, sdr_shadow_dist1;
 float clamp_limit, preserve_hue, sdr_white_value;
 float x86_workaround, complex_refraction;
 uint8_t pad_260[12];
} AxsLiquidifyNativeBG;
typedef struct __attribute__((aligned(16))) {
 AxsLiquidifyNativeSDF sdf;
 AxsLiquidifyNativeBG glass;
} AxsLiquidifyNativeBGSdf;
/* Metal struct is 40 bytes; the original host uploads a 48-byte zero-tailed b0 block. */
typedef struct __attribute__((aligned(16))) {
 float rect[4];
 float screen[2];
 float padding, radius;
 float sdfScale[2];
 uint32_t hostTail[2];
} AxsLiquidifyDemoGeometryUpload;
_Static_assert(sizeof(AxsLiquidifyNativeSDF) == 48, "SDF ABI size");
_Static_assert(sizeof(AxsLiquidifyNativeBG) == 272, "legacy BG ABI size");
_Static_assert(sizeof(AxsLiquidifyNativeBGSdf) == 320, "legacy BGSdf ABI size");
_Static_assert(offsetof(AxsLiquidifyNativeBGSdf, glass) == 48, "glass offset");
_Static_assert(offsetof(AxsLiquidifyNativeBG, face_cm0) == 80, "face matrix offset");
_Static_assert(offsetof(AxsLiquidifyNativeBG, complex_refraction) == 256, "complex refraction offset");
_Static_assert(sizeof(AxsLiquidifyDemoGeometryUpload) == 48, "geometry upload size");
_Static_assert(offsetof(AxsLiquidifyDemoGeometryUpload, sdfScale) == 32, "geometry sdf scale offset");
/* Recipe packer input uses the original legacy filter JSON. */
typedef struct {
 AxsLiquidifyNativeBGSdf b1;
 AxsLiquidifyDemoGeometryUpload b0;
 float edrHeadroomB6;
} AxsLiquidifyLegacyBaseUniforms;

