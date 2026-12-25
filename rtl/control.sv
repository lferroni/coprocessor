module control #(
  parameter int W = 10,
  parameter int N = 1024
) (
  input  logic                 clk_i,
  input  logic                 rst_i,
  input  logic                 rx_ready_i,
  input  logic [4:0]           cmd_i,
  input  logic                 sel_mem_i,
  input  logic [$clog2(N)-1:0] addr_i,
  // from coprocessor
  input  logic                 ap_done,
  // to coprocessor
  output logic                 ap_start,
  // memory & control outputs
  output logic                 wr_reg_en_o,
  output logic                 wr_clr_o,
  output logic                 addr_en_o,
  output logic                 wre_a_o,
  output logic                 wre_b_o,
  output logic                 pr_done_o,
  output logic                 pr_busy_o,
  output logic [4:0]           cmd_q_o
);

  typedef enum logic [3:0] {
    PR_IDLE,
    PR_WR0,
    PR_WR1,
    PR_WR2,
    PR_WR3,
    PR_WR4,
    PR_EUCL,
    PR_WAIT_EUCL,
    PR_DOT,
    PR_WAIT_DOT,
    PR_DONE
  } ctrl_state_t;

  ctrl_state_t state_q;
  ctrl_state_t state_d;

  logic sel_mem_q;
  logic cmd_valid;

  assign cmd_valid = (cmd_i == 5'd1 || cmd_i == 5'd2 || cmd_i == 5'd7 || cmd_i == 5'd8);

  always_ff @(posedge clk_i) begin
    if (rst_i)
      state_q <= PR_IDLE;
    else
      state_q <= state_d;
  end

  always_ff @(posedge clk_i) begin
    if (rst_i)
      cmd_q_o <= '0;
    else if (state_q == PR_IDLE && rx_ready_i && cmd_valid)
      cmd_q_o <= cmd_i;
  end

  always_ff @(posedge clk_i) begin
    if (rst_i)
      sel_mem_q <= 1'b0;
    else if (state_q == PR_IDLE && rx_ready_i && cmd_valid)
      sel_mem_q <= sel_mem_i;
  end

  always_comb begin
    state_d     = state_q;
    ap_start    = 1'b0;
    wr_reg_en_o = 1'b0;
    wr_clr_o    = 1'b0;
    addr_en_o   = 1'b0;
    wre_a_o     = 1'b0;
    wre_b_o     = 1'b0;
    pr_done_o   = 1'b0;
    pr_busy_o   = 1'b0;

    case (state_q)
      PR_IDLE: begin
        wr_clr_o = 1'b1;
        if (rx_ready_i) begin
          if (cmd_i == 5'd1 || cmd_i == 5'd2)
            state_d = PR_WR0;
          else if (cmd_i == 5'd7)
            state_d = PR_EUCL;
          else if (cmd_i == 5'd8)
            state_d = PR_DOT;
        end
      end

      PR_WR0: begin
        pr_busy_o = 1'b1;
        if (rx_ready_i)
          state_d = PR_WR1;
      end

      PR_WR1: begin
        pr_busy_o   = 1'b1;
        wr_reg_en_o = 1'b1;
        if (rx_ready_i)
          state_d = PR_WR2;
      end

      PR_WR2: begin
        pr_busy_o = 1'b1;
        wre_a_o   = ~sel_mem_q;
        wre_b_o   = sel_mem_q;
        ap_start  = 1'b1;
        state_d   = PR_WR3;
      end

      PR_WR3: begin
        pr_busy_o = 1'b1;
        wre_a_o   = ~sel_mem_q;
        wre_b_o   = sel_mem_q;
        if (ap_done)
          state_d = PR_WR4;
      end

      PR_WR4: begin
        pr_busy_o = 1'b1;
        addr_en_o = 1'b1;
        if (addr_i == N - 1)
          state_d = PR_IDLE;
        else
          state_d = PR_WR0;
      end

      PR_EUCL: begin
        pr_busy_o = 1'b1;
        ap_start  = 1'b1;
        state_d   = PR_WAIT_EUCL;
      end

      PR_WAIT_EUCL: begin
        pr_busy_o = 1'b1;
        if (ap_done)
          state_d = PR_DONE;
      end

      PR_DOT: begin
        pr_busy_o = 1'b1;
        ap_start  = 1'b1;
        state_d   = PR_WAIT_DOT;
      end

      PR_WAIT_DOT: begin
        pr_busy_o = 1'b1;
        if (ap_done)
          state_d = PR_DONE;
      end

      PR_DONE: begin
        pr_busy_o = 1'b0;
        pr_done_o = 1'b1;
        state_d   = PR_IDLE;
      end

      default: state_d = PR_IDLE;
    endcase
  end

endmodule