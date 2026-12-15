# rh25 SpringBoard CAPackage diagnostics

This is a temporary diagnostics build based on rh24. The added diagnostic code does not alter any view/layer property or inspect image pixels. **The existing rh24 CAPackage cleanup remains active**, so this tests/logs the current behavior rather than an untouched stock UI. It records only bounded layer/view metadata (class/name, frame/bounds, hidden/opacity, background color components, contents class, mask and hierarchy). Sampling is limited to 8 visible candidate hosts overall (at most 24 nodes, depth 5, per-host ≥1s), and layer names are truncated at 80 characters.

## Capture

1. Install rh25 and respring.
2. Reproduce the active left/right island icons and leave that state stable for several seconds; then collapse/reopen once. The trace is capped at 24 candidate samples and 36 layer nodes per sample.
3. In a jailbreak terminal, run:

```sh
log show --last 10m --style compact --predicate 'process == "SpringBoard" AND eventMessage CONTAINS "AXS-RH25-DIAG"' > /var/mobile/Media/Downloads/axs-rh25-diagnostic.log
```

If the file path is unavailable, omit `> ...` and paste the command output. Share `axs-rh25-diagnostic.log` here. The key records are `HOOK_INSTALL`, `HOOK_HIT`, `SNAP`, and `layer`.

## Interpretive limits

A successful hook install/hit proves only that the callback ran. It does not by itself prove the logged package layer generated the visible black pod. The report is intended to correlate the active package host, original classification gates, and its layer tree with the stable state in the video. No device behavior is asserted before the trace is reviewed.
