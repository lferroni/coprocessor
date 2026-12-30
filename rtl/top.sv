module top #(
  parameter int BAUD_RATE = 115200,
  parameter int CLK_FREQ  = 133_000_000,
  parameter int W         = 10,
  parameter int N         = 1024
) (
  input  logic       clk_100M,
  input  logic       rst_n,
  input  logic       uart_rx,
  output logic [7:0] segments,
  output logic [7:0] anodes,
  output logic       uart_tx
);

  localparam int ADDR_W = $clog2(N);
  localparam int RES_W  = 2 * W + ADDR_W - 1;

  logic clk;
  logic locked;
  logic rst;

  clk_wiz_0 u_clk_wiz (
    .clk_in1  (clk_100M),
    .reset    (~rst_n),
    .clk_out1 (clk),
    .locked   (locked)
  );

  assign rst = ~rst_n || !locked;

  logic [7:0]        rx_data;
  logic              rx_valid;
  logic [4:0]        cmd_dec;
  logic              sel_mem_dec;

  logic              wr_reg_en;
  logic              wr_clr;
  logic              addr_en;
  logic              wre_a;
  logic              wre_b;
  logic              pr_done;
  logic              pr_busy;
  logic [4:0]        cmd_active;

  logic [W-1:0]      wr_data;
  logic [ADDR_W-1:0] wr_addr;

  logic              ap_start;
  logic              ap_done;
  logic              ap_idle;
  logic              ap_ready;
  logic [RES_W-1:0]  ap_return;
  logic [RES_W-1:0]  coproc_result_q;
  logic [31:0]       coproc_op_code;

  assign coproc_op_code = {27'd0, cmd_active};

  always_ff @(posedge clk) begin
    if (rst)
      coproc_result_q <= '0;
    else if (ap_done && !wre_a && !wre_b)
      coproc_result_q <= ap_return;
  end

  uart_rx #(
    .BAUD_RATE (BAUD_RATE),
    .CLK_FREQ  (CLK_FREQ)
  ) u_uart_rx (
    .clk_i        (clk),
    .rst_i        (rst),
    .rx_i         (uart_rx),
    .data_o       (rx_data),
    .error_o      (),
    .data_valid_o (rx_valid)
  );

  cmd_decoder u_cmd_decoder (
    .rx_byte_i    (rx_data),
    .cmd          (cmd_dec),
    .pr_req_o     (),
    .wr_mem_req_o (),
    .rd_mem_req_o (),
    .sel_mem_o    (sel_mem_dec)
  );

  mem_controller #(
    .W (W),
    .N (N)
  ) u_mem_controller (
    .clk_i       (clk),
    .rst_i       (rst),
    .wr_clr_i    (wr_clr),
    .wr_reg_en_i (wr_reg_en),
    .rx_ready_i  (rx_valid),
    .addr_en_i   (addr_en),
    .rx_i        (rx_data),
    .data_o      (wr_data),
    .addr_o      (wr_addr)
  );

  control #(
    .W (W),
    .N (N)
  ) u_control (
    .clk_i       (clk),
    .rst_i       (rst),
    .rx_ready_i  (rx_valid),
    .cmd_i       (cmd_dec),
    .sel_mem_i   (sel_mem_dec),
    .addr_i      (wr_addr),
    .ap_done     (ap_done),
    .ap_start    (ap_start),
    .wr_reg_en_o (wr_reg_en),
    .wr_clr_o    (wr_clr),
    .addr_en_o   (addr_en),
    .wre_a_o     (wre_a),
    .wre_b_o     (wre_b),
    .pr_done_o   (pr_done),
    .pr_busy_o   (pr_busy),
    .cmd_q_o     (cmd_active)
  );

  coprocessor_main_0 u_coprocessor (
    .ap_clk    (clk),
    .ap_rst    (rst),
    .ap_done   (ap_done),
    .ap_idle   (ap_idle),
    .ap_ready  (ap_ready),
    .ap_start  (ap_start),
    .ap_return (ap_return),
    .writeX    (wre_a),
    .writeY    (wre_b),
    .addr      (wr_addr),
    .x_in      (wr_data),
    .y_in      (wr_data),
    .op_code   (coproc_op_code)
  );

  ext_interface #(
    .BAUD_RATE (BAUD_RATE),
    .CLK_FREQ  (CLK_FREQ),
    .W         (W),
    .N         (N),
    .RES_W     (RES_W)
  ) u_interface (
    .clk_i      (clk),
    .rst_i      (rst),
    .pr_done_i  (pr_done),
    .cmd_i      (cmd_active),
    .result_i   (coproc_result_q),
    .segments_o (segments),
    .anodes_o   (anodes),
    .tx_o       (uart_tx)
  );

endmodule