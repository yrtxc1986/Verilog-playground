以 SystemVerilog 撰寫一個未來 CPU 會直接用到的 8-bit 程式計數器模組 pc：

埠定義：
clk（1-bit 輸入）
rst（1-bit 輸入，同步高電位重置）
load（1-bit 輸入，跳轉載入致能）
inc（1-bit 輸入，遞增致能）
addr_in（8-bit 輸入，跳轉目標位址）
pc_out（8-bit 輸出，目前位址）
行為與優先順序（由高到低）：
rst 為 1 時，pc_out 歸零（8'h00）
load 為 1 時，pc_out 載入 addr_in
inc 為 1 時，pc_out 加 1
以上皆為 0 時，保持原值

完成後直接貼上程式碼即可驗收！

module pc (
  input logic clk, rst, load, inc,
  input logic [7:0] addr_in,
  output logic [7:0] pc_out
);
 always_ff @(posedge clk) begin
   if (rst) begin
     pc_out <= '0;
    end else if (load) begin
      pc_out <= addr_in;
    end else if (inc) begin
      pc_out <= pc_out + 8'b1;
    end
 end
endmodule