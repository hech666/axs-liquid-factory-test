#pragma once
#include <stdbool.h>
#include <math.h>
#include "AxsHomeBackdropGlassTestLiquidifyLegacyABI.h"

/* Original 0x3b6e8..0x3b758: renderer y=-32, height=barHeight+64;
 * glassRect=CGRectOffset(platter.frame,0,32). Units are logical POINTS. */
#define AxsLiquidifyCaptureMargin 32.0
typedef struct { double x,y,width,height; } AxsLiquidifyLogicalRect;
typedef struct {
    AxsLiquidifyLogicalRect canvas;
    AxsLiquidifyLogicalRect glass;
} AxsLiquidifyBaseLayout;

static inline bool AxsLiquidifyOriginalBaseLayout(double barWidth, double barHeight,
        AxsLiquidifyLogicalRect platter, AxsLiquidifyBaseLayout *out) {
    if(!out || !isfinite(barWidth) || !isfinite(barHeight) ||
       !isfinite(platter.x) || !isfinite(platter.y) ||
       !isfinite(platter.width) || !isfinite(platter.height) ||
       barWidth<=1 || barHeight<=1 || platter.width<=1 || platter.height<=1)return false;
    out->canvas=(AxsLiquidifyLogicalRect){0,-AxsLiquidifyCaptureMargin,
        barWidth,barHeight+2*AxsLiquidifyCaptureMargin};
    out->glass=platter;
    out->glass.y+=AxsLiquidifyCaptureMargin;
    return true;
}

/* 0x2f37c stores renderer.bounds.size, passed at 0x2f588. 0x25b30..0x25bc0
 * packs those POINT dimensions, not drawable pixels, alongside expanded rect. */
static inline bool AxsLiquidifyPackLogicalGeometry(AxsLiquidifyLogicalRect glass,
        double logicalWidth, double logicalHeight, AxsLiquidifyDemoGeometryUpload *out) {
    if(!out || !isfinite(logicalWidth) || !isfinite(logicalHeight) ||
       logicalWidth<=1 || logicalHeight<=1 || !isfinite(glass.x) ||
       !isfinite(glass.y) || !isfinite(glass.width) || !isfinite(glass.height) ||
       glass.width<=1 || glass.height<=1)return false;
    *out=(AxsLiquidifyDemoGeometryUpload){0};
    out->rect[0]=(float)(glass.x-AxsLiquidifyCaptureMargin);
    out->rect[1]=(float)(glass.y-AxsLiquidifyCaptureMargin);
    out->rect[2]=(float)(glass.width+2*AxsLiquidifyCaptureMargin);
    out->rect[3]=(float)(glass.height+2*AxsLiquidifyCaptureMargin);
    out->screen[0]=(float)logicalWidth;out->screen[1]=(float)logicalHeight;
    out->radius=(float)AxsLiquidifyCaptureMargin;
    out->sdfScale[0]=1;out->sdfScale[1]=1;
    return true;
}
