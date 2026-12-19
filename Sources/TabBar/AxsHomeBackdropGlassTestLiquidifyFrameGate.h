#pragma once
#include <stdbool.h>
#include <stdint.h>

/* Main-thread only. Completion handlers must hop to main before touching it.
 * A completed command is NOT evidence of nonempty/correct background pixels. */
typedef struct {
    uint64_t generation;
    uint64_t submitted;
    uint64_t accepted;
    bool ready;
    bool failed;
} AxsLiquidifyFrameGate;

static inline void AxsLiquidifyFrameGateReset(AxsLiquidifyFrameGate *gate) {
    ++gate->generation;
    gate->submitted=0;
    gate->accepted=0;
    gate->ready=false;
    gate->failed=false;
}
static inline uint64_t AxsLiquidifyFrameGateSubmit(AxsLiquidifyFrameGate *gate) {
    return gate->failed ? 0 : ++gate->submitted;
}
static inline void AxsLiquidifyFrameGateFail(AxsLiquidifyFrameGate *gate) {
    gate->ready=false;
    gate->failed=true;
}
static inline bool AxsLiquidifyFrameGateComplete(AxsLiquidifyFrameGate *gate,
        uint64_t generation, uint64_t serial, bool completed) {
    if(generation!=gate->generation || !serial || serial>gate->submitted || gate->failed)
        return false;
    /* Any current-epoch GPU failure latches, even if a newer success arrived. */
    if(!completed){AxsLiquidifyFrameGateFail(gate);return true;}
    if(serial<=gate->accepted)return false;
    gate->accepted=serial;
    gate->ready=true;
    return true;
}
