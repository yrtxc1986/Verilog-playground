
module vga_sync (
  input logic clk,rst,
  output logic hsync,vsync,video_on,
  output logic [9:0] pixel_x,pixel_y
);

  localparam [9:0]  H_ACTIVE = 10'd640; //10 0111 1111
  localparam [9:0]  H_FP = 10'd16; //10 1000 1111
  localparam [9:0]  H_SYNC = 10'd96; //10 1110 1111
  localparam [9:0]  H_BP = 10'd48; // 11 0001 1111
  localparam [9:0]  H_TOTAL = H_ACTIVE+H_FP+H_SYNC+H_BP;
  
  localparam [9:0]  V_ACTIVE = 10'd480;  //01 1101 1111
  localparam [9:0]  V_FP = 10'd10;  //01 1110 1001
  localparam [9:0]  V_SYNC = 10'd2;// 01 1110 1011
  localparam [9:0]  V_BP = 10'd33; //10 0000 1100
  localparam [9:0]  V_TOTAL = V_ACTIVE+V_FP+V_SYNC+V_BP;
  
  logic [9:0] h_cnt,v_cnt;
  logic h_active,v_active;
  
  always_comb begin
     pixel_x = h_cnt;
     pixel_y = v_cnt;
     video_on = h_active & v_active;
  end
  
  always_ff @(posedge clk) begin 
    if (rst) begin
      h_cnt <= '0;
      v_cnt <= '0;
      hsync <= '1;
      vsync <= '1;
      h_active <= '1;
      v_active <= '1;
    end else begin
    h_cnt <= h_cnt+1;
    if (h_cnt == H_TOTAL -1) begin
       h_cnt <= '0;
        h_active <= '1;
       v_cnt <= v_cnt+1;
        if (v_cnt == V_TOTAL -1) begin 
            v_cnt <= '0;
            v_active <= '1;
        end
      if(v_cnt == V_ACTIVE -1) v_active <= '0;
      if(v_cnt ==V_ACTIVE+V_FP-1) vsync <= '0;
      if(v_cnt==V_ACTIVE+V_FP+V_SYNC-1) vsync<='1;
    end 
    if(h_cnt == H_ACTIVE -1) h_active <= '0;

    if(h_cnt==H_ACTIVE+H_FP-1) hsync <='0;
    if(h_cnt==H_ACTIVE+H_FP+H_SYNC-1) hsync<='1;
    end
  end
endmodule

