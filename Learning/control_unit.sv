Part B：SystemVerilog 實作 control_unit

請撰寫一個硬連線控制單元模組 control_unit：

輸入：clk、rst（同步高態）、opcode（4-bit）、flag_z（1-bit）
輸出：
bus_sel（2-bit：2'b00=PC, 2'b01=MEM, 2'b10=ACC, 2'b11=ALU）
pc_inc、pc_ld、mar_ld、ir_ld、acc_ld、mem_we（各 1-bit）
需求：
內部實作 3-bit t_state 步進計數器與內部 t_reset 訊號。
支援 4 條指令：NOP (4'h0)、LDI (4'h1)、STA (4'h2)、JZ (4'h3)（未知 opcode 亦安全歸回 T0）。
嚴格遵守可合成風格（always_ff / always_comb、無 Latch）。
module t_state (
   input logic clk, rst,
   output logic [6:0] t
);
  always_ff @(posedge clk) begin
    if(rst) begin
      t <= 7'b1;
    end else begin
      t <= {t[5:0],t[6]};
    end
  end
endmodule

module control_unit (
  input logic clk,rst,flag_z,
  input logic [3:0] opcode,
  output logic pc_inc,pc_ld,mar_ld,ir_ld,acc_ld,mem_we,
  output logic [1:0] bus_sel
);
   logic t_reset;
   logic [6:0] t;
  typedef enum logic [1:0] {
    PC=2'd0,
    MEM=2'd1,
    ACC=2'd2,
    ALU=2'd3
  } t_bus_sel;
  typedef enum logic [3:0] {
    NOP = 4'h0,
    LDI= 4'h1,
    STA = 4'h2,
    JZ = 4'h3
  } t_opcode;
  t_state u_t_status ( .clk,.rst(t_reset|rst),.t(t)) ;
  always_comb begin
    pc_inc ='0;
    pc_ld='0;
    mar_ld='0;
    ir_ld='0;
    acc_ld='0;
    mem_we='0;
    bus_sel ='0;
    t_reset ='0;
    if (t[0]) begin 
      bus_sel = PC;
      mar_ld = '1;
    end else if (t[1]) begin
      bus_sel = MEM;
      ir_ld = '1;
      pc_inc='1;
    end else if (t[2]) begin
    case(opcode) 
         LDI,STA: begin
              bus_sel = PC;
              mar_ld = '1;
         end
        JZ: begin
          if(flag_z) begin
              bus_sel=PC;
               mar_ld ='1;
          end else begin
              pc_inc='1;
              t_reset='1;
          end
        end
        default:
          t_reset ='1;
      endcase
    end else if (t[3]) begin
    case(opcode) 
         LDI: begin
              bus_sel = MEM;
              acc_ld = '1;
              pc_inc ='1;
              t_reset='1;
         end
        STA: begin
           pc_inc='1;
           bus_sel = MEM;
           mar_ld='1;
        end
        JZ: begin
          if(flag_z) begin
             bus_sel= MEM;
             pc_ld='1;
             t_reset='1;
          end
        end
        default:
          t_reset ='1;
      endcase
    end else if (t[4]) begin
        case (opcode)
           STA: begin
             bus_sel = ACC;
             mem_we='1;
             t_reset='1;
          end
          default: t_reset='1;
        endcase
    end else if (t[5]) begin
        t_reset='1;
    end else begin
       t_reset='1;
    end 
  end
endmodule