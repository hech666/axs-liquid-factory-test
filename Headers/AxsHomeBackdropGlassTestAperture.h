#pragma once
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

// Called by the parent on launch/bundle-load opportunities (at most ten times).
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestInstallApertureHooks(void);
// Recovered _SBGainMapView and transition-shadow hooks; active only for Dynamic Island.
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestInstallApertureGainMapHooks(void);
// Called by the parent after preference changes/activation; no timer is created.
FOUNDATION_EXPORT void AxsHomeBackdropGlassTestRefreshAperture(void);

NS_ASSUME_NONNULL_END
