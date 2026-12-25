module mem_controller #(
  parameter int W = 10,
  parameter int N = 1024
) (
  input  logic                 clk_i,
  input  logic                 rst_i,
  input  logic                 wr_clr_i,
  input  logic                 wr_reg_en_i,
  input  logic                 rx_ready_i,
  input  logic                 addr_en_i,
  input  logic [7:0]           rx_i,
  output logic [W-1:0]         data_o,
  output logic [$clog2(N)-1:0] addr_o
);

  logic [7:0] wr_data_q;
  logic [7:0] wr_reg_q;

  always_ff @(posedge clk_i) begin
    if (rst_i || wr_clr_i)
      wr_data_q <= '0;
    else if (rx_ready_i)
      wr_data_q <= rx_i;
  end

  always_ff @(posedge clk_i) begin
    if (rst_i || wr_clr_i)
      wr_reg_q <= '0;
    else if (wr_reg_en_i)
      wr_reg_q <= wr_data_q;
  end

  always_ff @(posedge clk_i) begin
    if (rst_i || wr_clr_i)
      addr_o <= '0;
    else if (addr_en_i)
      addr_o <= addr_o + 1'b1;
  end

  assign data_o = {wr_data_q[W-9:0], wr_reg_q};

endmodule