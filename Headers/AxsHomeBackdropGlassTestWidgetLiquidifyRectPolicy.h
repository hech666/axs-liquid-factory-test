#ifndef AXS_HOME_BACKDROP_GLASS_TEST_WIDGET_LIQUIDIFY_RECT_POLICY_H
#define AXS_HOME_BACKDROP_GLASS_TEST_WIDGET_LIQUIDIFY_RECT_POLICY_H

#include <math.h>
#include <stdbool.h>

/* Exact observed Liquidify 1.4.0 policy after the per-display qualification
 * and >150pt width/height checks. ordinal is 1-based among qualifying shapes. */
static inline bool AxsHomeBackdropGlassTestWidgetLiquidifyRectIsLarge(
        double width, double height) {
    return isfinite(width) && isfinite(height) && width > 150.0 && height > 150.0;
}

static inline bool AxsHomeBackdropGlassTestWidgetLiquidifyRectShouldZero(
        int majorVersion, unsigned ordinal) {
    if (ordinal == 0) return false;
    if (majorVersion >= 17) return ordinal == 1 || ordinal >= 3;
    if (majorVersion >= 16) return ordinal >= 2;
    return true;
}

#endif
