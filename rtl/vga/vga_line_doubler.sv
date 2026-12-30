module vga_line_doubler (
    input logic clk,
    input logic rst,
    // PPU 寫入端（同步寫入）
    input logic ppu_we,  // 1 = 寫入目前緩衝區
    input logic [7:0] ppu_x,  // NES 水平座標 0..255
    input logic ppu_buf_sel,  // 寫入哪一條 Line Buffer（0 或 1，接 PPU 的 nes_y[0]）
    input logic [11:0] ppu_rgb,  // PPU 像素顏色（RGB444）
    // VGA 讀取端（接自 vga_sync）
    input logic [9:0] pixel_x,  // VGA 水平座標 0..799
    input logic [9:0] pixel_y,  // VGA 垂直座標 0..524
    input logic video_on,  // VGA 640×480 可視區
    // VGA 輸出
    output logic [11:0] vga_rgb  // 輸出給 VGA 的 RGB444（黑邊與 Blanking 必為 12'h000）
);
  always_ff @(posedge clk) begin
    if(rst) begin

    end else begin

    end
  end
endmodule
