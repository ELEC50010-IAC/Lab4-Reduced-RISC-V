/*
 *  Tests for A's hazard_unit: forwarding, load-use stall, mispredict flush,
 *  memory stall and their priority order. Written by C (test cycle C -> A).
 */

#include "base_testbench.h"

unsigned int ticks = 0;

class HazardUnitTestbench : public BaseTestbench
{
protected:
    // every input starts at 0: no hazards, nothing to forward
    void initializeInputs() override
    {
        top->Rs1D = 0;
        top->Rs2D = 0;
        top->Rs1E = 0;
        top->Rs2E = 0;
        top->RdE = 0;
        top->MemReadE = 0;
        top->RdM = 0;
        top->RegWriteM = 0;
        top->RdW = 0;
        top->RegWriteW = 0;
        top->MispredictE = 0;
        top->MemBusyM = 0;
    }
};

TEST_F(HazardUnitTestbench, ForwardFromMem)
{
    // the instruction in MEM writes x5, the instruction in EX reads x5 as rs1
    top->RegWriteM = 1;
    top->RdM = 5;
    top->Rs1E = 5;
    top->eval();
    EXPECT_EQ(top->ForwardAE, 0b10);   // 2-bit code, write it like 0b00

    // same again, but MEM writes x0 and EX reads x0: x0 is never forwarded
    top->RdM = 0;
    top->Rs1E = 0;
    top->eval();
    EXPECT_EQ(top->ForwardAE, 0b00);
}

TEST_F(HazardUnitTestbench, ForwardFromWbAndMemWins)
{
    // the instruction in WB writes x7, EX reads x7 as rs1, MEM is not writing
    top->RegWriteW = 1;
    top->RdW = 7;
    top->Rs1E = 7;
    top->eval();
    EXPECT_EQ(top->ForwardAE, 0b01);

    // now MEM ALSO writes x7: two older instructions both wrote x7
    top->RegWriteM = 1;
    top->RdM = 7;
    top->eval();
    EXPECT_EQ(top->ForwardAE, 0b10);   // which one is the newer x7?
}

TEST_F(HazardUnitTestbench, NoRegWriteAndRs2)
{
    // MEM's instruction is a store (sw): its rd field happens to be 9, but it writes no register
    top->RegWriteM = 0;
    top->RdM = 9;
    top->Rs1E = 9;
    top->eval();
    EXPECT_EQ(top->ForwardAE, 0b00);

    // now MEM really writes x9, and EX reads x9 as rs2 (not rs1)
    top->RegWriteM = 1;
    top->Rs1E = 0;
    top->Rs2E = 9;
    top->eval();
    EXPECT_EQ(top->ForwardAE, 0b00);
    EXPECT_EQ(top->ForwardBE, 0b10);
}