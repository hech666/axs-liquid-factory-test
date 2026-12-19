#include "../Sources/TabBar/AxsHomeBackdropGlassTestLiquidifyFrameGate.h"
#include <assert.h>
#include <stdio.h>

int main(void) {
    AxsLiquidifyFrameGate gate={0};
    AxsLiquidifyFrameGateReset(&gate);
    uint64_t epoch=gate.generation;
    uint64_t first=AxsLiquidifyFrameGateSubmit(&gate);
    uint64_t second=AxsLiquidifyFrameGateSubmit(&gate);
    assert(first==1 && second==2 && !gate.ready);
    assert(!AxsLiquidifyFrameGateComplete(&gate,epoch,0,true));
    assert(!AxsLiquidifyFrameGateComplete(&gate,epoch,3,true));
    assert(AxsLiquidifyFrameGateComplete(&gate,epoch,second,true));
    assert(gate.ready && !gate.failed && gate.accepted==2);
    assert(!AxsLiquidifyFrameGateComplete(&gate,epoch,first,true));
    /* Older failed command in the SAME epoch must still revoke readiness. */
    assert(AxsLiquidifyFrameGateComplete(&gate,epoch,first,false));
    assert(!gate.ready && gate.failed);
    assert(!AxsLiquidifyFrameGateSubmit(&gate));
    assert(!AxsLiquidifyFrameGateComplete(&gate,epoch,second,true));
    AxsLiquidifyFrameGateReset(&gate);
    assert(!gate.ready && !gate.failed);
    assert(!AxsLiquidifyFrameGateComplete(&gate,epoch,second,true));
    assert(!AxsLiquidifyFrameGateComplete(&gate,epoch,first,false));
    for(unsigned i=0;i<10000;i++) {
        epoch=gate.generation;
        first=AxsLiquidifyFrameGateSubmit(&gate);
        assert(AxsLiquidifyFrameGateComplete(&gate,epoch,first,true));
        assert(gate.ready);
        second=AxsLiquidifyFrameGateSubmit(&gate);
        AxsLiquidifyFrameGateReset(&gate); /* resize/source change/detach */
        assert(!gate.ready);
        assert(!AxsLiquidifyFrameGateComplete(&gate,epoch,second,(i%2)==0));
        assert(!gate.ready && !gate.failed);
        first=AxsLiquidifyFrameGateSubmit(&gate);
        AxsLiquidifyFrameGateFail(&gate); /* encoder failure before commit */
        assert(!AxsLiquidifyFrameGateComplete(&gate,gate.generation,first,true));
        assert(!gate.ready && gate.failed);
        AxsLiquidifyFrameGateReset(&gate);
    }
    puts("PASS: first completion, stale epochs, out-of-order success/failure, latched errors, 10000 resets");
    return 0;
}
