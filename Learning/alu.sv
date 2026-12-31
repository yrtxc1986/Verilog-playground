手寫一個極簡組合邏輯模組 mini_alu：

輸入：a、b（8-bit logic）、op（2-bit logic）
輸出：y（8-bit logic）、cout（1-bit logic）、zero（1-bit logic）
要求：
使用 typedef enum logic [1:0] 定義四種運算：OP_ADD（a + b）、OP_SUB（a + ~b + 1）、OP_AND（a & b）、OP_XOR（a ^ b）。
使用 always_comb 計算 y 與 cout（位運算時 cout 須為 0，注意對齊 9-bit 寬度與防 Latch）。
使用 assign 產生 zero 旗標（y 全為 0 時輸出 1）。

module mini_alu (
  input logic [7:0] a,b,
  input logic [1:0] op,
  output logic [7:0] y,
  output logic cout,
  output logic zero
);
  typedef enum logic[1:0]{
    OP_ADD = 2'b00,
    OP_SUB = 2'b01,
    OP_AND = 2'b10,
    OP_XOR = 2'b11
  } op_t;
  
  always_comb begin
    y = '0;
    cout='0;
    case (op)
      OP_ADD: {cout,y} = {1'b0,a}+{1'b0,b};
      OP_SUB: {cout,y} = {1'b0,a}+{1'b0,~b}+9'b1;
      OP_AND: y= a&b;
      OP_XOR: y=a^b;
      default: y='0;
    endcase
  end
  assign zero = ~(|y);
endmodule 