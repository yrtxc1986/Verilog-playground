#include <cstdio>
#include "Vacc_unit.h"
#include "verilated.h"
#include "verilated_vcd_c.h"

static vluint64_t sim_time = 0;

// 封裝一個完整時脈週期（0 -> 1 觸發 posedge clk）
static void tick(Vacc_unit* dut, VerilatedVcdC* tfp) {
    dut->clk = 0;
    dut->eval();              // 評估組合邏輯
    tfp->dump(sim_time++);    // 記錄低電位半拍波形

    dut->clk = 1;             // 上升緣：觸發 always_ff
    dut->eval();
    tfp->dump(sim_time++);    // 記錄高電位半拍波形
}

int main(int argc, char** argv) {
    Verilated::commandArgs(argc, argv);
    Verilated::traceEverOn(true);

    Vacc_unit* dut = new Vacc_unit;
    VerilatedVcdC* tfp = new VerilatedVcdC;
    dut->trace(tfp, 99);      // 99 = 追蹤的子模組階層深度
    tfp->open("acc.vcd");

//第 1 拍：rst = 1, acc_en = 0, in_val = 0
//第 2 拍：rst = 0, acc_en = 1, in_val = 5
//第 3 拍：rst = 0, acc_en = 0, in_val = 10
//第 4 拍：rst = 0, acc_en = 1, in_val = 7

    // 1. 同步重置
    dut->rst = 1; dut->acc_en = 0; dut->in_val = 0; 
    tick(dut, tfp);
    printf("After rst : acc_out = %u\n", dut->acc_out);

    dut->rst = 0; dut->acc_en = 1; dut->in_val = 5; 
    tick(dut, tfp);
    printf("Step 2 : acc_out = %u\n", dut->acc_out);
    
    dut->rst = 0; dut->acc_en = 0; dut->in_val = 10; 
    tick(dut, tfp);
    printf("Step 3 : acc_out = %u\n", dut->acc_out);
    
    dut->rst = 0; dut->acc_en = 1; dut->in_val = 7; 
    tick(dut, tfp);
    printf("Step 4 : acc_out = %u\n", dut->acc_out);
    
    tfp->close();
    delete tfp;
    delete dut;
    return 0;
}