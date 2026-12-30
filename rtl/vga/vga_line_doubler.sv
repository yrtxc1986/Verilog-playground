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
    
/* verilator lint_off UNUSEDSIGNAL */
    input logic [9:0] pixel_y,  // VGA 垂直座標 0..524
    /* verilator lint_on UNUSEDSIGNAL */
    input logic video_on,  // VGA 640×480 可視區
    // VGA 輸出
    output logic [11:0] vga_rgb  // 輸出給 VGA 的 RGB444（黑邊與 Blanking 必為 12'h000）
);
   logic [11:0] line_buf [0:511]; 
   logic nes_on;
   logic [7:0] nes_x;
  always_ff @(posedge clk) begin
    if(rst) begin
       nes_on <='0;
       nes_x <='0;
    end else begin
       if(ppu_we) begin
          line_buf[{ppu_buf_sel , ppu_x}] <=ppu_rgb;    
       end
       if (pixel_x == 10'd63) nes_on <='1;
       if(pixel_x == 10'd575) nes_on <='0;
       if (nes_on && pixel_x[0] == '1) nes_x <= nes_x+1;
       if(!nes_on) nes_x <='0;
    end
  end
  always_comb begin
    vga_rgb = '0;
    if(video_on & nes_on) begin
       vga_rgb = line_buf[{pixel_y[1],nes_x}];
    end
  end
endmodule
