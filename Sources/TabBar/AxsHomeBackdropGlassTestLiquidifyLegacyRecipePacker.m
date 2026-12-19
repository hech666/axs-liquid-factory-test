#import "AxsHomeBackdropGlassTestLiquidifyLegacyRecipePacker.h"
#import "AxsHomeBackdropGlassTestLiquidifyGeometry.h"
#include <math.h>
#include <string.h>

static float AxsLiquidifyNumber(NSDictionary *d, NSString *key, float fallback) {
    id value=d[key];
    if (![value isKindOfClass:NSNumber.class]) return fallback;
    double v=[value doubleValue];
    return isfinite(v)?(float)v:fallback;
}
static float AxsLiquidifyInv(NSDictionary *d, NSString *key, float fallback) {
    float v=AxsLiquidifyNumber(d,key,0);
    return isfinite(v)&&fabsf(v)>1e-6f ? 1.0f/v : fallback;
}
static uint16_t AxsLiquidifyHalf(float f) {
    _Float16 h=(_Float16)f;
    uint16_t bits=0;
    memcpy(&bits,&h,sizeof(bits));
    return bits;
}
static void AxsLiquidifyHalfRow(AxsLiquidifyHalf4 *r, float a,float b,float c,float d) {
    r->v[0]=AxsLiquidifyHalf(a); r->v[1]=AxsLiquidifyHalf(b);
    r->v[2]=AxsLiquidifyHalf(c); r->v[3]=AxsLiquidifyHalf(d);
}
static void AxsLiquidifyColorMatrix(NSDictionary *filter, NSString *prefix,
                                    AxsLiquidifyHalf4 *r0,AxsLiquidifyHalf4 *r1,AxsLiquidifyHalf4 *r2) {
    NSString *key=[prefix stringByAppendingString:@"Saturation"];
    float sat=AxsLiquidifyNumber(filter,key,1.0f);
    key=[prefix stringByAppendingString:@"Black"];
    float black=AxsLiquidifyNumber(filter,key,0.0f);
    key=[prefix stringByAppendingString:@"White"];
    float white=AxsLiquidifyNumber(filter,key,1.0f);
    float scale=white-black, inv=1.0f-sat;
    NSArray *fill=filter[[prefix stringByAppendingString:@"FillColor"]];
    float fc[4]={0,0,0,0};
    if ([fill isKindOfClass:NSArray.class] && fill.count>=4)
        for (NSUInteger i=0;i<4;i++) if ([fill[i] respondsToSelector:@selector(doubleValue)]) fc[i]=(float)[fill[i] doubleValue];
    /* Affine RGB+constant approximation of the recovered CoreImage matrix chain.
       Pseudo-code confirms the 3xhalf4 ABI but the original helper matrix constants
       are not fully semantically labeled; keep this isolated for later exact parity. */
    float lr=.2126f,lg=.7152f,lb=.0722f;
    float rr=(lr*inv+sat)*scale, rg=lg*inv*scale, rb=lb*inv*scale;
    float gr=lr*inv*scale, gg=(lg*inv+sat)*scale, gb=lb*inv*scale;
    float br=lr*inv*scale, bg=lg*inv*scale, bb=(lb*inv+sat)*scale;
    AxsLiquidifyHalfRow(r0,rr,rg,rb,black+fc[0]*(1.0f-white));
    AxsLiquidifyHalfRow(r1,gr,gg,gb,black+fc[1]*(1.0f-white));
    AxsLiquidifyHalfRow(r2,br,bg,bb,black+fc[2]*(1.0f-white));
}
NSDictionary *AxsHomeBackdropGlassTestLiquidifyLegacyBaseRecipe(NSBundle *bundle,NSError **error) {
    if(error)*error=nil;
    NSURL *url=[bundle URLForResource:@"NativeTabRecipe" withExtension:@"json"];
    if(!url){if(error)*error=[NSError errorWithDomain:@"com.axs.liquidify.recipe" code:1 userInfo:@{NSLocalizedDescriptionKey:@"NativeTabRecipe.json missing"}];return nil;}
    NSData *data=[NSData dataWithContentsOfURL:url options:0 error:error];
    if(!data)return nil;
    id root=[NSJSONSerialization JSONObjectWithData:data options:0 error:error];
    if(![root isKindOfClass:NSDictionary.class]||![root[@"filter"] isKindOfClass:NSDictionary.class]){
        if(error&&!*error)*error=[NSError errorWithDomain:@"com.axs.liquidify.recipe" code:2 userInfo:@{NSLocalizedDescriptionKey:@"Recipe has no filter dictionary"}];
        return nil;
    }
    return root;
}
BOOL AxsHomeBackdropGlassTestLiquidifyPackLegacyBase(NSDictionary *recipe,CGRect frame,CGSize screen,CGFloat pixelScale,AxsLiquidifyLegacyBaseUniforms *out) {
    if(!out||!isfinite(frame.origin.x)||!isfinite(frame.origin.y)||!isfinite(frame.size.width)||!isfinite(frame.size.height)||frame.size.width<=1||frame.size.height<=1||screen.width<=1||screen.height<=1)return NO;
    NSDictionary *f=recipe[@"filter"];
    if(![f isKindOfClass:NSDictionary.class])return NO;
    memset(out,0,sizeof(*out));
    AxsLiquidifyNativeBG *g=&out->b1.glass;
    g->displacement_mat[0]=1;g->displacement_mat[3]=1;
    g->inner_refraction_amount=AxsLiquidifyNumber(f,@"inputInnerRefractionAmount",-150);
    g->inner_refraction_inv_height=AxsLiquidifyInv(f,@"inputInnerRefractionHeight",1.0f/60.0f);
    g->outer_refraction_amount=AxsLiquidifyNumber(f,@"inputOuterRefractionAmount",100);
    g->outer_refraction_inv_height=AxsLiquidifyInv(f,@"inputOuterRefractionHeight",1.0f/50.0f);
    g->refraction_threshold0=AxsLiquidifyNumber(f,@"inputRefractionDistance0",-11);
    g->refraction_threshold1=AxsLiquidifyNumber(f,@"inputRefractionDistance1",-3);
    float px=(float)(isfinite(pixelScale)&&pixelScale>0?pixelScale:1);
    g->blur_radius=AxsLiquidifyNumber(f,@"inputBlurRadius",30)*px;
    g->edge_bleed_blur_radius=AxsLiquidifyNumber(f,@"inputBleedBlurRadius",g->blur_radius/px)*px;
    g->edge_bleed_amount=AxsLiquidifyNumber(f,@"inputBleedAmount",400);
    g->edge_bleed_inv_height=AxsLiquidifyInv(f,@"inputBleedHeight",1.0f/21.7f);
    g->shadow_amount=AxsLiquidifyNumber(f,@"inputShadowAmount",200);
    g->shadow_inv_height=AxsLiquidifyInv(f,@"inputShadowHeight",1.0f/24.8f);
    NSArray *offset=f[@"inputShadowOffset"];
    if([offset isKindOfClass:NSArray.class]&&offset.count>=2){g->shadow_offset[0]=-(float)[offset[0] doubleValue];g->shadow_offset[1]=-(float)[offset[1] doubleValue];}
    g->shadow_blur_radius=AxsLiquidifyNumber(f,@"inputShadowBlurRadius",0)*px;
    g->shadow_inv_radius=AxsLiquidifyInv(f,@"inputShadowRadius",1.0f/25.0f);
    AxsLiquidifyColorMatrix(f,@"inputFaceColorMatrix",&g->face_cm0,&g->face_cm1,&g->face_cm2);
    AxsLiquidifyColorMatrix(f,@"inputBleedColorMatrix",&g->bleed_cm0,&g->bleed_cm1,&g->bleed_cm2);
    AxsLiquidifyColorMatrix(f,@"inputShadowColorMatrix",&g->shadow_cm0,&g->shadow_cm1,&g->shadow_cm2);
    g->shadow_contribution=AxsLiquidifyNumber(f,@"inputShadowVibrancyContribution",1);
    g->shadow_face_opacity=AxsLiquidifyNumber(f,@"inputSDRShadowOpacity",1);
    float a0=AxsLiquidifyNumber(f,@"inputBlurOpacity0",1),a1=AxsLiquidifyNumber(f,@"inputBlurOpacity1",.1f),a2=AxsLiquidifyNumber(f,@"inputBlurOpacity2",.4f),a3=AxsLiquidifyNumber(f,@"inputBlurOpacity3",.97f);
    g->blur_alpha0=a0;g->blur_alpha1=a0-a1;g->blur_alpha2=a1-a2;g->blur_alpha3=a2-a3;
    g->blur_dist0=AxsLiquidifyNumber(f,@"inputBlurDistance0",-450);g->blur_dist1=AxsLiquidifyNumber(f,@"inputBlurDistance1",-3);g->blur_dist2=AxsLiquidifyNumber(f,@"inputBlurDistance2",0);g->blur_dist3=AxsLiquidifyNumber(f,@"inputBlurDistance3",0);
    g->edge_bleed_dist0=AxsLiquidifyNumber(f,@"inputBleedDistance0",-400);g->edge_bleed_dist1=AxsLiquidifyNumber(f,@"inputBleedDistance1",-42);
    g->edge_bleed_opacity=fminf(1,fmaxf(0,AxsLiquidifyNumber(f,@"inputBleedOpacity",0)));
    g->face_opacity=fminf(1,fmaxf(0,AxsLiquidifyNumber(f,@"inputFaceOpacity",1)));
    float dark=AxsLiquidifyNumber(f,@"inputBleedDarkenBlend",0);g->bleed_darken[0]=dark==0?-1:1;g->bleed_darken[1]=dark==0?1:0;
    g->shadow_dist_offset=AxsLiquidifyNumber(f,@"inputShadowDistanceOffset",-50);
    g->shadow_opacity=fminf(1,fmaxf(0,AxsLiquidifyNumber(f,@"inputShadowOpacity",1)));
    g->refraction_opacity=AxsLiquidifyNumber(f,@"inputRefractionOpacity",.75f);
    g->holding_tone_opacity=AxsLiquidifyNumber(f,@"inputSDRHoldingToneEnabled",0)?1.0f:0.0f;
    g->sdr_shadow_dist0=AxsLiquidifyNumber(f,@"inputSDRGradientDistance0",-2.5f);g->sdr_shadow_dist1=AxsLiquidifyNumber(f,@"inputSDRGradientDistance1",-1.5f);
    g->clamp_limit=AxsLiquidifyNumber(f,@"inputClamp",0);g->preserve_hue=AxsLiquidifyNumber(f,@"inputClampPreserveHue",0);g->sdr_white_value=AxsLiquidifyNumber(f,@"inputSDRHoldingToneWhite",1.2f);
    g->complex_refraction=1.0f;
    AxsLiquidifyNativeSDF *s=&out->b1.sdf;
    float sx=1,sy=1,hw=(float)frame.size.width/(2*sx),hh=(float)frame.size.height/(2*sy);
    s->arg[0]=hw;s->arg[1]=hh;s->arg[2]=4;s->arg[3]=0;
    s->tr[0]=1;s->tr[1]=0;s->tr[2]=0;s->tr[3]=1;
    s->arg2[0]=1;s->arg2[1]=1;s->arg2[2]=.5f*fminf(hw*2,hh*2);s->arg2[3]=0;
    AxsLiquidifyLogicalRect logicalFrame={frame.origin.x,frame.origin.y,frame.size.width,frame.size.height};
    if(!AxsLiquidifyPackLogicalGeometry(logicalFrame,screen.width,screen.height,&out->b0))return NO;
    out->edrHeadroomB6=1.0f;
    return YES;
}
