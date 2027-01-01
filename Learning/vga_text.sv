/*
Part B：概念實作題 — Learning/vga_text.sv

設計一個可合成的 80×60、8×8 文字模式顯示模組 vga_text，需通過 verilator --lint-only -Wall Learning/vga_text.sv：

參數：parameter string FONT_FILE = ""（用 $readmemh 初始化 1024 × 8-bit Font ROM；未指定時先清零）
介面埠：
input logic clk, rst
CPU 寫入埠：input logic cpu_we, input logic [12:0] cpu_addr, input logic [6:0] cpu_wdata（7-bit ASCII 0..127，位址採 Stride = 128：{row[5:0], col[6:0]}）
VGA 座標埠：input logic [9:0] pixel_x, pixel_y, input logic video_on
顏色設定：input logic [11:0] fg_rgb, bg_rgb
輸出：output logic [11:0] vga_rgb

功能要求：
內部實作 Simple Dual-Port Text VRAM（8192 × 7-bit：CPU 同步寫、VGA 非同步讀）與 Font ROM（1024 × 8-bit：非同步讀，MSB 為最左像素）。
以位元切分計算 col、row、font_x、font_y，不可使用 *、/、%。
video_on == 0 必輸出 12'h000；video_on == 1 依字型點陣 bit 輸出 fg_rgb 或 bg_rgb。
符合 Verilator -Wall 零警告（留意 pixel_y[9] 或 rst 是否未使用的警告處理）。
*/
module vga_text #(
    parameter string FONT_FILE = ""
) (
    input logic clk,
    /* verilator lint_off UNUSEDSIGNAL */
    input logic rst,
    /* verilator lint_on UNUSEDSIGNAL */
    input logic cpu_we,
    input logic [12:0] cpu_addr,
    input logic [6:0] cpu_wdata,//（7-bit ASCII 0..127，位址採 Stride = 128：{row[5:0], col[6:0]}）
    /* verilator lint_off UNUSEDSIGNAL */
    input logic [9:0] pixel_x,
    pixel_y,
    /* verilator lint_on UNUSEDSIGNAL */
    input logic video_on,

    input  logic [11:0] fg_rgb,
    bg_rgb,
    output logic [11:0] vga_rgb
);
  logic [7:0] char_rom[0:1023];
  logic [6:0] vRam[0:8191];
  logic [7:0] charLine;
  logic [6:0] askii;
  initial begin
    for (int i = 0; i < 1024; i++) char_rom[i] = 8'h00;  // 先清零防未初始化雜值
    if (FONT_FILE != "") begin
      $readmemh(FONT_FILE, char_rom);
    end
  end
  always_ff @(posedge clk) begin
    if (cpu_we) begin
      vRam[cpu_addr] <= cpu_wdata;
    end
  end
  always_comb begin
    askii = vRam[{pixel_y[8:3], pixel_x[9:3]}];
    charLine = char_rom[{askii, pixel_y[2:0]}];
    if (video_on & charLine[~pixel_x[2:0]]) begin
      vga_rgb = fg_rgb;
    end else if (video_on) begin
      vga_rgb = bg_rgb;
    end else begin
      vga_rgb = 12'h000;
    end
  end
endmodule

