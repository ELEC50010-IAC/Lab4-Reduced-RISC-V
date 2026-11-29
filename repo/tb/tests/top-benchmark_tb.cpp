/*
 *  Benchmark: cycles until a0 first holds its final value
 *  (evidence table in docs/plan/phase2/README.md)
 */

#include <iostream>

#include "cpu_testbench.h"

#define CYCLES 1000000

class BenchmarkTestbench : public CpuTestbench
{
protected:
    // run the program and return the cycle a0 last changed
    int cyclesToResult()
    {
        int lastChange = 0;
        uint32_t last = top_->a0;
        for (int i = 1; i <= CYCLES; i++)
        {
            runSimulation(1);
            if (top_->a0 != last)
            {
                last = top_->a0;
                lastChange = i;
            }
        }
        return lastChange;
    }
};

TEST_F(BenchmarkTestbench, AddiBne)
{
    setupTest("1_addi_bne");
    initSimulation();
    int cycles = cyclesToResult();
    std::cout << "BENCH 1_addi_bne " << cycles << " cycles" << std::endl;
    EXPECT_EQ(top_->a0, 254u);
}

TEST_F(BenchmarkTestbench, PdfGaussian)
{
    setupTest("5_pdf");
    setData("reference/gaussian.mem");
    initSimulation();
    int cycles = cyclesToResult();
    std::cout << "BENCH 5_pdf gaussian " << cycles << " cycles" << std::endl;
    EXPECT_EQ(top_->a0, 15363u);
}

TEST_F(BenchmarkTestbench, PdfTriangle)
{
    setupTest("5_pdf");
    setData("reference/triangle.mem");
    initSimulation();
    int cycles = cyclesToResult();
    std::cout << "BENCH 5_pdf triangle " << cycles << " cycles" << std::endl;
    EXPECT_EQ(top_->a0, 39404u);
}