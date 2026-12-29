接下來交 Part B：mem_system 模組（可合成 SystemVerilog）：

埠：clk, rst, addr[7:0], wdata[7:0], we, key_in[7:0], rdata[7:0], out_port[7:0]
參數：parameter string ROM_FILE = ""（$readmemh 初始化 ROM）
映射：0x00–0x7F ROM（唯讀）、0x80–0xEF RAM（可讀寫）、0xF0 out_port（可讀寫、rst 歸零）、0xF1 key_in（唯讀）、0xF2–0xFF 讀回 8'h00
時序：非同步讀（組合邏輯）、同步寫（posedge clk）

module ram (
   input logic we,clk,
   input logic [7:0] wdata,
   input logic [6:0] addr,
   output logic [7:0] rdata
);
logic [7:0] mem [0:127];  // 128 Bytes 陣列（Unpacked array）

// 1. 非同步讀（組合邏輯）：addr 一變，rdata 立刻更新
assign rdata = mem[addr];

// 2. 同步寫（序向邏輯）：只在 posedge clk 且 we=1 時寫入，避免 Glitch 寫壞資料
always_ff @(posedge clk) begin
  if (we) begin
    mem[addr] <= wdata;
  end
end
endmodule

module rom_128 #(
  parameter string INIT_FILE = ""
) (
  input  logic [6:0] addr,
  output logic [7:0] rdata
);
  logic [7:0] mem [0:127];

  initial begin
    for (int i = 0; i < 128; i++) mem[i] = 8'h00; // 先清零防未初始化雜值
    if (INIT_FILE != "") begin
      $readmemh(INIT_FILE, mem);
    end
  end

  assign rdata = mem[addr];
endmodule
module io (
   input logic we,clk, rst,
   input logic [3:0] addr,
   input logic [7:0] wdata, key_in,
   output logic [7:0] rdata, out_port
);
  logic [7:0] port_data;
  assign out_port = port_data;
  typedef enum logic [3:0] {
     OUT_PORT=4'd0,
     KEY_IN=4'd1
  } t_io_mapping;
  // 0xF0 out_port（可讀寫、rst 歸零）、0xF1 key_in（唯讀）、0xF2–0xFF 讀回 8'h00
  always_ff @(posedge clk) begin
    if (rst) begin
      port_data <='0;
    end else if (we) begin
      case (addr)
         OUT_PORT:  port_data <= wdata;
         default: ;
      endcase
    end
  end
  always_comb begin
    case (addr)
      OUT_PORT: rdata = port_data;
      KEY_IN:   rdata = key_in;
      default:  rdata = 8'h00;
    endcase
  end
  
endmodule

module mem_system #(
  parameter string ROM_FILE = ""
)(
  input logic clk, rst, we, 
  input logic [7:0] addr, wdata, key_in, 
  output logic [7:0] out_port, rdata
);
   logic cs_rom,cs_io,cs_ram;
   logic [7:0] ram_data,rom_data,io_data;
   ram u_ram (.we(we & cs_ram),.clk,.addr(addr[6:0]),.wdata,.rdata(ram_data));
   rom_128 #(.INIT_FILE(ROM_FILE)) u_rom (.addr(addr[6:0]),.rdata(rom_data));
   io u_io (.we(we & cs_io),.clk,.addr(addr[3:0]),.wdata,.key_in,.rdata(io_data), .rst, .out_port);
   always_comb begin
     cs_rom = ~addr[7];
     cs_io = &addr[7:4];
     cs_ram = ~(cs_rom | cs_io);
     rdata='0;
     if(cs_rom) begin 
        rdata = rom_data;
     end else if (cs_ram) begin
        rdata = ram_data;
     end else if(cs_io) begin
        rdata = io_data;
     end
     
   end
endmodule