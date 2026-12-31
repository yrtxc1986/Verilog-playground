請撰寫兩個模組，組合出一個迷你的 8-bit 累加器單元：

子模組 reg_n（參數化暫存器）：

參數：WIDTH（int，預設值 8）
埠：clk、rst（同步高電位歸零）、en（寫入致能）、d（WIDTH-bit 輸入）、q（WIDTH-bit 輸出）
行為：rst 為 1 時 q 歸零；否則 en 為 1 時寫入 d；其餘保持原值。

頂層模組 acc_unit：

埠：clk、rst、acc_en、in_val（8-bit 輸入）、acc_out（8-bit 輸出）
內部宣告一個 localparam int DATA_W = 8; 與一條內部連線 next_val（寬度用 DATA_W 定義）。
用組合邏輯計算 next_val = acc_out + in_val。
實例化 reg_n（實例名自訂，例如 u_acc），以具名參數傳入 DATA_W，以具名埠連接將 next_val 接到 d、acc_en 接到 en、acc_out 接到 q。

module reg_n #(
  parameter int WIDTH =8
)(
  input logic clk,rst,en,
  input logic [WIDTH-1:0] d,
  output logic [WIDTH-1:0] q
);
  always_ff @(posedge clk) begin
    if (rst) begin
      q <= '0;
    end else if (en) begin
      q <= d;
    end
  end
endmodule

module acc_unit (
  input logic clk,rst,acc_en,
  input logic [7:0] in_val,
  output logic [7:0] acc_out
);
  localparam int  DATA_W=8;
  logic [DATA_W-1:0] next_val;
  reg_n #(.WIDTH(DATA_W)) u_reg_a (
    .clk(clk),
    .rst(rst),
    .d(next_val),
    .q(acc_out),
    .en(acc_en)
  );
  assign next_val = acc_out + in_val;
endmodule