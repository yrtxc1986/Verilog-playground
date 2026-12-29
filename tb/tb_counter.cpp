#include "Vcounter.h"
#include "verilated.h"
#include "verilated_vcd_c.h"
#include <cassert>
#include <iostream>
#include <memory>

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Verilated::traceEverOn(true);

    auto top = std::make_unique<Vcounter>();
    auto tfp = std::make_unique<VerilatedVcdC>();
    top->trace(tfp.get(), 99);
    tfp->open("sim/counter.vcd");

    vluint64_t sim_time = 0;
    top->clk = 0;
    top->rst_n = 0;
    top->en = 0;

    for (int cycle = 0; cycle < 20; ++cycle) {
        if (cycle == 2) top->rst_n = 1;
        if (cycle == 3) top->en = 1;

        for (int half = 0; half < 2; ++half) {
            top->clk = !top->clk;
            top->eval();
            tfp->dump(sim_time++);
        }

        if (cycle == 19) {
            assert(top->count == 17);
        }
    }

    std::cout << "Simulation PASSED! Final count = " << static_cast<int>(top->count) << std::endl;
    tfp->close();
    top->final();
    return 0;
}
