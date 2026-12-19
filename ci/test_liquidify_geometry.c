#include "../Sources/TabBar/AxsHomeBackdropGlassTestLiquidifyGeometry.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>
static void near(double a,double b){assert(fabs(a-b)<1e-4);}
int main(void){
    const double widths[]={320,375,390,430,844};
    const double heights[]={49,83,100};
    for(unsigned w=0;w<sizeof(widths)/sizeof(*widths);w++){
        for(unsigned h=0;h<sizeof(heights)/sizeof(*heights);h++){
            AxsLiquidifyLogicalRect platter={(widths[w]-274)/2,-8,274,62};
            AxsLiquidifyBaseLayout layout;
            assert(AxsLiquidifyOriginalBaseLayout(widths[w],heights[h],platter,&layout));
            near(layout.canvas.y,-32);near(layout.canvas.height,heights[h]+64);
            near(layout.glass.y,platter.y+32);
            /* Moving into renderer coordinates must leave visible glass unchanged. */
            near(layout.canvas.x+layout.glass.x,platter.x);
            near(layout.canvas.y+layout.glass.y,platter.y);
            AxsLiquidifyDemoGeometryUpload baseline;
            assert(AxsLiquidifyPackLogicalGeometry(layout.glass,widths[w],layout.canvas.height,&baseline));
            near(baseline.rect[0],platter.x-32);near(baseline.rect[1],platter.y);
            near(baseline.rect[2],338);near(baseline.rect[3],126);
            near(baseline.screen[0],widths[w]);near(baseline.screen[1],layout.canvas.height);
            for(int scale=1;scale<=3;scale++){
                AxsLiquidifyDemoGeometryUpload actual;
                /* drawable pixels vary with scale; b0 normalization stays in points. */
                double pixelWidth=widths[w]*scale;
                assert(AxsLiquidifyPackLogicalGeometry(layout.glass,pixelWidth/scale,layout.canvas.height,&actual));
                assert(memcmp(&actual,&baseline,sizeof(actual))==0);
                double center=(actual.rect[0]+actual.rect[2]*.5)/actual.screen[0]*2-1;
                near(center,0);
            }
        }
    }
    AxsLiquidifyBaseLayout layout;
    AxsLiquidifyLogicalRect rect={0,0,274,62};
    assert(!AxsLiquidifyOriginalBaseLayout(NAN,83,rect,&layout));
    assert(!AxsLiquidifyOriginalBaseLayout(390,0,rect,&layout));
    assert(!AxsLiquidifyPackLogicalGeometry(rect,INFINITY,147,0));
    AxsLiquidifyDemoGeometryUpload out;
    assert(!AxsLiquidifyPackLogicalGeometry(rect,INFINITY,147,&out));
    puts("PASS: 15 base layouts, 1x/2x/3x logical geometry, offset cancellation, invalid inputs");
    return 0;
}
