module ext_interface #(
  parameter int BAUD_RATE = 115200,
  parameter int CLK_FREQ  = 100_000_000,
  parameter int W         = 10,
  parameter int N         = 1024,
  parameter int RES_W     = 2 * W + $clog2(N) - 1
) (
  input  logic             clk_i,
  input  logic             rst_i,
  input  logic             pr_done_i,
  input  logic [4:0]       cmd_i,
  input  logic [RES_W-1:0] result_i,
  output logic [7:0]       segments_o,
  output logic [7:0]       anodes_o,
  output logic             tx_o
);

  logic [31:0] result_u32;
  assign result_u32 = {{(32-RES_W){1'b0}}, result_i};

  typedef enum logic [2:0] {
    IDLE,
    SEND0,
    WAIT0,
    SEND1,
    WAIT1
  } interface_state_t;

  interface_state_t state_q, state_d;

  logic        tx_busy;
  logic        byte0_en;
  logic        byte1_en;
  logic        word_cnt_clr;
  logic        word_cnt_en;
  logic        data_valid_tx;
  logic [1:0]  word_cnt;
  logic [31:0] tx_res_q;
  logic [7:0]  tx_data;

  always_ff @(posedge clk_i) begin
    if (rst_i)
      tx_res_q <= '0;
    else if (state_q == IDLE && pr_done_i)
      tx_res_q <= result_u32;
  end

  always_ff @(posedge clk_i) begin
    if (rst_i || word_cnt_clr)
      word_cnt <= '0;
    else if (word_cnt_en)
      word_cnt <= word_cnt + 1'b1;
  end

  always_comb begin
    if (byte0_en)
      tx_data = word_cnt[0] ? tx_res_q[23:16] : tx_res_q[7:0];
    else if (byte1_en)
      tx_data = word_cnt[0] ? tx_res_q[31:24] : tx_res_q[15:8];
    else
      tx_data = '0;
  end

  logic is_cmd;
  logic is_res;
  assign is_cmd = (cmd_i == 5'd1 || cmd_i == 5'd2);
  assign is_res = (cmd_i == 5'd7 || cmd_i == 5'd8);

  logic [31:0] seg7_data_q;
  logic        trigger;

  always_ff @(posedge clk_i) begin
    trigger <= 1'b0;
    if (rst_i) begin
      seg7_data_q <= '0;
    end else if (pr_done_i && is_res) begin
      seg7_data_q <= result_u32;
      trigger     <= 1'b1;
    end
  end

  logic [7:0] en_digits_q;
  always_ff @(posedge clk_i) begin
    if (rst_i)
      en_digits_q <= '0;
    else if (is_cmd)
      en_digits_q <= 8'b00000001;
    else if (is_res)
      en_digits_q <= 8'hFF;
  end

  always_ff @(posedge clk_i) begin
    if (rst_i)
      state_q <= IDLE;
    else
      state_q <= state_d;
  end

  always_comb begin
    state_d       = state_q;
    byte0_en      = 1'b0;
    byte1_en      = 1'b0;
    data_valid_tx = 1'b0;
    word_cnt_clr  = 1'b0;
    word_cnt_en   = 1'b0;

    case (state_q)
      IDLE: begin
        word_cnt_clr = 1'b1;
        if (pr_done_i)
          state_d = SEND0;
      end

      SEND0: begin
        data_valid_tx = 1'b1;
        byte0_en      = 1'b1;
        state_d       = WAIT0;
      end

      WAIT0: begin
        if (!tx_busy)
          state_d = SEND1;
      end

      SEND1: begin
        data_valid_tx = 1'b1;
        byte1_en      = 1'b1;
        word_cnt_en   = 1'b1;
        state_d       = WAIT1;
      end

      WAIT1: begin
        if (!tx_busy) begin
          if (word_cnt > 2'd1)
            state_d = IDLE;
          else
            state_d = SEND0;
        end
      end

      default: state_d = IDLE;
    endcase
  end

  uart_tx #(
    .BAUD_RATE (BAUD_RATE),
    .CLK_FREQ  (CLK_FREQ)
  ) u_uart_tx (
    .clk_i        (clk_i),
    .rst_i        (rst_i),
    .data_i       (tx_data),
    .data_valid_i (data_valid_tx),
    .tx_busy_o    (tx_busy),
    .tx_o         (tx_o)
  );

  logic [31:0] bcd;
  logic        idle;

  unsigned_to_bcd u_to_bcd (
    .clk     (clk_i),
    .reset   (rst_i),
    .trigger (trigger),
    .in      (seg7_data_q),
    .idle    (idle),
    .bcd     (bcd)
  );

  logic [31:0] bcd_to_display;
  assign bcd_to_display = is_cmd ? {28'd0, cmd_i[3:0]} : bcd;

  ss_mux #(
    .SS_FREQ  (1_500),
    .SRC_FREQ (CLK_FREQ)
  ) u_ss_mux (
    .clk            (clk_i),
    .rst_i          (rst_i),
    .dots           ('0),
    .enabled_digits ((idle || is_cmd) ? en_digits_q : '0),
    .bcd            (bcd_to_display),
    .ss_select      (anodes_o),
    .ss_value       (segments_o)
  );

endmodule