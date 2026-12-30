module vga_top (
    input  logic        clk,
    input  logic        rst,
    // PPU 寫入端
    input  logic        ppu_we,
    input  logic [7:0]  ppu_x,
    input  logic        ppu_buf_sel,
    input  logic [11:0] ppu_rgb,
    // VGA 時序狀態（供 PPU 同步與 Testbench 觀測）
    output logic [9:0]  pixel_x,
    output logic [9:0]  pixel_y,
    output logic        video_on,
    // VGA 輸出訊號
    output logic        hsync,
    output logic        vsync,
    output logic [11:0] vga_rgb
);
  vga_sync u_sync (
      .clk     (clk),
      .rst     (rst),
      .hsync   (hsync),
      .vsync   (vsync),
      .video_on(video_on),
      .pixel_x (pixel_x),
      .pixel_y (pixel_y)
  );

  vga_line_doubler u_doubler (
      .clk        (clk),
      .rst        (rst),
      .ppu_we     (ppu_we),
      .ppu_x      (ppu_x),
      .ppu_buf_sel(ppu_buf_sel),
      .ppu_rgb    (ppu_rgb),
      .pixel_x    (pixel_x),
      .pixel_y    (pixel_y),
      .video_on   (video_on),
      .vga_rgb    (vga_rgb)
  );
endmodule
