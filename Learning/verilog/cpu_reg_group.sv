SystemVerilog 實作題（cpu_reg_group）： 撰寫一個 8-bit 暫存器組模組 cpu_reg_group，讓 MAR、IR、PC 共用同一條輸入資料匯流排 bus_data：

輸入：logic clk, logic rst（同步高有效）, logic [7:0] bus_data, logic mar_ld, logic ir_ld, logic pc_ld, logic pc_inc
輸出：logic [7:0] mar_out, logic [7:0] ir_out, logic [7:0] pc_out
行為：
rst == 1 時三個暫存器同步歸零。
mar 與 ir 在各自 *_ld == 1 時於 posedge clk 載入 bus_data，否則保持。
pc 優先順序為 rst > pc_ld（載入 bus_data）> pc_inc（pc_out + 8'd1）> 保持。 (可直接寫在一個或多個 always_ff 中，也可自行實例化子模組。)

module reg_n #( 
  parameter int WIDTH =8
)(
   input logic clk,rst,ld,
   input logic [WIDTH-1:0] d,
   output logic [WIDTH-1:0] q
);
  always_ff @(posedge clk) begin
    if (rst) begin
      q <= '0;
    end else if(ld) begin
      q <= d;
    end
  end
endmodule

module pc_reg #( 
  parameter int WIDTH =8
)(
   input logic clk,rst,ld,inc,
   input logic [WIDTH-1:0] d,
   output logic [WIDTH-1:0] q
 );
 logic [WIDTH-1:0] inc_reg;
 reg_n #(.WIDTH(WIDTH)) u_reg_n (
    .clk,.rst,.ld(ld|inc),.d(inc_reg),.q
 );
 always_comb begin
   if (ld) begin
     inc_reg = d;
   end else begin
    inc_reg = q + {{(WIDTH-1){1'b0}}, inc};
    end
 end
endmodule
 
module cpu_reg_group (
  input logic clk,rst,mar_ld,ir_ld,pc_ld, pc_inc,
  input logic [7:0] bus_data,
  output logic [7:0] mar_out,ir_out,pc_out
);
  localparam int DATA_W =8;
  reg_n #(.WIDTH(DATA_W)) u_mar (
    .clk,.rst,.ld(mar_ld),.d(bus_data),.q(mar_out)
 );
reg_n #(.WIDTH(DATA_W)) u_ir (
    .clk,.rst,.ld(ir_ld),.d(bus_data),.q(ir_out)
 );
 pc_reg u_pc (
    .clk,.rst,.ld(pc_ld),.d(bus_data),.q(pc_out),.inc(pc_inc)
 );
endmodule