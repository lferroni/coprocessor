module uart_tx #(
  parameter BAUD_RATE = 115200,
  parameter CLK_FREQ = 100_000_000
) (
  input  logic       clk_i,
  input  logic       rst_i,
  input  logic [7:0] data_i,
  input  logic       data_valid_i,
  output logic       tx_o,
  output logic       tx_busy_o
);
  
  localparam int CYCLES_PER_BIT = CLK_FREQ / BAUD_RATE;
  localparam int C_CNT_WIDTH = $clog2(CYCLES_PER_BIT);

  typedef enum logic [1:0] {
    TX_IDLE,
    TX_START,
    TX_DATA,
    TX_STOP
  } tx_state_t;

  tx_state_t state_d, state_q;
  logic [C_CNT_WIDTH-1:0] cnt_q;

  // control signals
  logic tx_cnt_clr;
  logic tx_cnt_inc;

  // data path
  always_ff @(posedge clk_i) begin
    if (rst_i)
      cnt_q <= '0;
    else if (state_d != state_q)
      cnt_q <= '0;
    else if (cnt_q >= CYCLES_PER_BIT - 1)
      cnt_q <= '0;
    else
      cnt_q <= cnt_q + 1;
  end

  logic [3:0] tx_cnt;
  always_ff @(posedge clk_i) begin
    if (rst_i || tx_cnt_clr)
      tx_cnt <= '0;
    else if (tx_cnt_inc)
      tx_cnt <= tx_cnt + 1;
  end

  logic [7:0] tx_q;
  always_ff @(posedge clk_i) begin
    if (rst_i)
      tx_q <= '0;
    else if (data_valid_i)
      tx_q <= data_i;
  end

  // control path

  always_ff @(posedge clk_i) begin
    if (rst_i)
      state_q <= TX_IDLE;
    else
      state_q <= state_d;
  end

  always_comb begin
    tx_cnt_clr = 1'b0;
    tx_cnt_inc = 1'b0;
    tx_busy_o = 1'b0;
    tx_o = 1'b1;
    state_d = state_q;
    case (state_q)
      TX_IDLE: begin
        tx_cnt_clr = 1'b1;
        if (data_valid_i)
          state_d = TX_START;
      end

      TX_START: begin
        tx_o = 1'b0;
        tx_busy_o = 1'b1;
        if (cnt_q == CYCLES_PER_BIT - 1)
          state_d = TX_DATA;
      end

      TX_DATA: begin
        tx_o = tx_q[tx_cnt];
        tx_busy_o = 1'b1;
        if (cnt_q == CYCLES_PER_BIT - 1) begin
          if (tx_cnt == 'd7)
            state_d = TX_STOP;
          else
            tx_cnt_inc = 1'b1;
        end
      end

      TX_STOP: begin
        tx_o = 1'b1;
        tx_busy_o = 1'b1;
        if (cnt_q == CYCLES_PER_BIT - 1)
          state_d = TX_IDLE;
      end

      default:
        state_d = TX_IDLE;
    endcase
  end

  

endmodule