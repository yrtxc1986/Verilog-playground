module vga_sync (
  input logic clk,rst,
  output logic hsync,vsync,video_on,
  output logic [9:0] pixel_x,piexl_y
);
  
  always_ff @(posedge clk) begin
    if(rst) begin
        
    end
  end
endmodule
