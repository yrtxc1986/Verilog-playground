SystemVerilog 實作題（alu_with_flags）： 撰寫一個模組 alu_with_flags（組合 ALU 與序向旗標暫存器可寫在同一模組內，或拆開實例化皆可）：

埠定義：
輸入：logic clk, logic rst（同步高有效）, logic [7:0] a, b, logic [2:0] op, logic flags_ld
輸出：logic [7:0] y（組合結果）, logic z_flag, c_flag（鎖存後的旗標輸出）
操作碼 op：3'd0: ADD、3'd1: SUB、3'd2: AND、3'd3: OR、3'd4: XOR
要求：
共用單一加法結構完成 ADD 與 SUB（不可直接寫 a - b；可用單一 {add_cout, add_sum} = {1'b0, a} + {1'b0, b_eff} + {8'd0, sub}，或自行串接 1-bit full_adder 皆可）。
邏輯運算時 c_comb = 1'b0；z_comb 判斷 y 是否全為 0。
always_ff @(posedge clk)：rst 時清空 z_flag、c_flag；否則僅在 flags_ld 為 1 時鎖存 z_comb、c_comb。

module alu_with_flags (
  input logic clk,rst,flags_ld,
  input logic [7:0] a,b,
  input logic [2:0] op,
  output logic [7:0] y,
  output logic z_flag,c_flag
);
typedef enum logic[2:0]{
   ADD = 3'b000,
   SUB= 3'b001,
   AND= 3'b010,
   OR= 3'b011,
   XOR= 3'b100
  } op_t;
  logic c_comb,z_comb;
  always_ff @(posedge clk) begin
    if (rst) begin
      z_flag <='0;
      c_flag <='0;
    end else if (flags_ld) begin
      z_flag <= z_comb;
      c_flag <= c_comb;
    end
  end
  always_comb begin
  c_comb ='0;
  y='0;
    if (op == ADD || op == SUB) begin
      {c_comb,y} = {1'b0,a }+ {1'b0,{8{op[0]}}^b} + {8'b0,op[0]};
    end else if (op ==AND) begin
      y = a&b;
    end else if (op ==OR)begin
      y = a|b;
    end else if (op ==XOR)begin
      y=a^b;
    end
    z_comb = ~(|y);
  end

endmodule