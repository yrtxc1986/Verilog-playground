撰寫一個組合邏輯模組 bus_mux，輸入為 logic [1:0] sel 與四個 8-bit 來源（pc_out、acc_out、alu_out、mem_out），輸出為 logic [7:0] bus_data。
規則：2'd0 選 pc_out、2'd1 選 acc_out、2'd2 選 alu_out、2'd3 選 mem_out（請遵循模組二學過的 always_comb 防 Latch 習慣）。
附問：若要在下一拍把 alu_out 經由共用匯流排存進 ACC（寫入致能為 acc_ld），在 posedge clk 到來前，控制單元應將 sel 與 acc_ld 分別設為何值？

module mux4 #(
  parameter int WIDTH =8
)(
  input logic [WIDTH-1:0] a,b,c,d,
  input logic [1:0] sel,
  output logic [WIDTH-1:0] o
);
  always_comb begin
    o = a;
    case (sel) 
      2'b00: o=a;
      2'b01: o=b;
      2'b10: o=c;
      2'b11: o=d;
      default: o =a;
    endcase
  end
endmodule

module bus_mux #(
  parameter int  DATA_W=8
)(
  input logic [DATA_W-1:0] pc_out,acc_out,alu_out,mem_out,
  input logic [1:0] sel,
  output logic [DATA_W-1:0] bus_data
);
  
  mux4 #(.WIDTH(DATA_W)) u_bus_mux (
    .sel(sel),
    .o(bus_data),
    .a(pc_out),
    .b(acc_out),
    .c(alu_out),
    .d(mem_out)
  );
  
endmodule
