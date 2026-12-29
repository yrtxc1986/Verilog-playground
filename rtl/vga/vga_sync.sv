輸入：clk、rst（同步高電位重置）
輸出：
hsync、vsync（Active Low）
video_on（有效顯示區為 1，消隱區為 0）
pixel_x（10-bit，輸出當前 h_cnt）
pixel_y（10-bit，輸出當前 v_cnt）
要求：用 localparam 定義各區段常數，遵守可合成寫法，並用 Makefile 執行 make lint TOP=vga_sync 確認無任何警告（-Wall 零錯誤）

module vga_sync (
  input logic clk,rst,
  output logic hsync,vsync,video_on,
  output logic [9:0] pixel_x,pixel_y
);

  localparam int  H_ACTIVE = 640; //10 0111 1111
  localparam int  H_FP = 16; //10 1000 1111
  localparam int  H_SYNC = 96; //10 1110 1111
  localparam int  H_BP = 48; // 11 0001 1111
  localparam int  H_TOTAL = H_ACTIVE+H_FP+H_SYNC+H_BP;
  
  localparam int  V_ACTIVE = 480;  //01 1101 1111
  localparam int  V_FP = 10;  //01 1110 1001
  localparam int  V_SYNC = 2;// 01 1110 1011
  localparam int  V_BP = 33; //10 0000 1100
  localparam int  V_TOTAL = V_ACTIVE+V_FP+V_SYNC+V_BP;
  
  logic [9:0] h_cnt,v_cnt;
  logic h_active,v_active;
  
  always_comb begin
     pixel_x = h_cnt;
     pixel_y = v_cnt;
     video_on = h_active & v_active;
  end
  
  always_ff @(posedge clk) begin 
    if (res) begin
      h_cnt <= '0;
      v_cnt <= '0;
      hsync <= '1;
      vsync <= '1;
      h_active <= '1;
      v_active <= '1;
    end
    h_cnt <= h_cnt+1;
    if (h_cnt == H_TOTAL-1) begin
       h_cnt <= '0;
       v_cnt <= v_cnt+1;
    end 
    if (v_cnt == V_TOTAL -1) begin
      v_cnt <= '0;
    end
    if(h_cnt == '0) h_active <= '1;
    if(v_cnt == '0) v_active <='1;
    if(h_cnt == H_ACTIVE -1) h_active <= '0;
    
    if(h_cnt==H_ACTIVE+H_FP-1) hsunc <='0;
    if(v_cnt ==V_ACTIVE+V_FP-1) vsync <= '0;
  end
endmodule