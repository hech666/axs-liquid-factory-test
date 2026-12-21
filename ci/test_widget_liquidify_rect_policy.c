#include <assert.h>
#include <math.h>
#include <stdio.h>
#include "../Headers/AxsHomeBackdropGlassTestWidgetLiquidifyRectPolicy.h"

int main(void) {
    assert(!AxsHomeBackdropGlassTestWidgetLiquidifyRectIsLarge(150.0, 200.0));
    assert(!AxsHomeBackdropGlassTestWidgetLiquidifyRectIsLarge(200.0, 150.0));
    assert(AxsHomeBackdropGlassTestWidgetLiquidifyRectIsLarge(150.001, 150.001));
    assert(!AxsHomeBackdropGlassTestWidgetLiquidifyRectIsLarge(NAN, 200.0));
    assert(!AxsHomeBackdropGlassTestWidgetLiquidifyRectIsLarge(INFINITY, 200.0));

    assert(!AxsHomeBackdropGlassTestWidgetLiquidifyRectShouldZero(15, 0));
    assert(AxsHomeBackdropGlassTestWidgetLiquidifyRectShouldZero(15, 1));
    assert(AxsHomeBackdropGlassTestWidgetLiquidifyRectShouldZero(15, 2));

    assert(!AxsHomeBackdropGlassTestWidgetLiquidifyRectShouldZero(16, 0));
    assert(!AxsHomeBackdropGlassTestWidgetLiquidifyRectShouldZero(16, 1));
    assert(AxsHomeBackdropGlassTestWidgetLiquidifyRectShouldZero(16, 2));
    assert(AxsHomeBackdropGlassTestWidgetLiquidifyRectShouldZero(16, 3));

    assert(!AxsHomeBackdropGlassTestWidgetLiquidifyRectShouldZero(17, 0));
    assert(!AxsHomeBackdropGlassTestWidgetLiquidifyRectShouldZero(17, 1));
    assert(AxsHomeBackdropGlassTestWidgetLiquidifyRectShouldZero(17, 2));
    assert(!AxsHomeBackdropGlassTestWidgetLiquidifyRectShouldZero(17, 3));
    assert(AxsHomeBackdropGlassTestWidgetLiquidifyRectShouldZero(17, 4));
    assert(AxsHomeBackdropGlassTestWidgetLiquidifyRectShouldZero(18, 5));

    puts("PASS: >150pt gate and RWB-compatible iOS15/16/17 RBShape policy");
    return 0;
}
