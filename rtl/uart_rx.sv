module uart_rx #(
  parameter BAUD_RATE = 115200,
  parameter CLK_FREQ = 100_000_000
) (
  input  logic       clk_i,
  input  logic       rst_i,
  input  logic       rx_i,
  output logic [7:0] data_o,
  output logic       error_o,
  output logic       data_valid_o
);

  localparam int CYCLES_PER_BIT = CLK_FREQ / BAUD_RATE;
  localparam int C_CNT_WIDTH = $clog2(CYCLES_PER_BIT);
  
  typedef enum logic [2:0] {
    RX_IDLE,
    RX_START,
    RX_DATA,
    RX_STOP,
    RX_STOP2,
    RX_ERROR
  } rx_state_t;

  rx_state_t state_d, state_q;
  logic [C_CNT_WIDTH-1:0] cnt_q;

  // input synchronizer
  logic rx_sync;
  logic rx_sync_aux;

  always_ff @(posedge clk_i) begin
    if (rst_i) begin
      rx_sync_aux <= 1'b1;
      rx_sync <= 1'b1;
    end else begin
      rx_sync_aux <= rx_i;
      rx_sync <= rx_sync_aux;
    end
  end

  // control signals
  logic rx_cnt_clr;
  logic shift_en;

  // data path
  
  always_ff @(posedge clk_i) begin
    if (rst_i)
      cnt_q <= '0;
    else if (state_d != state_q)
      cnt_q <= '0;
    else if (cnt_q >= CYCLES_PER_BIT - 1)
      cnt_q <= '0;
    else
      cnt_q <= cnt_q + 1'b1;
  end

  logic [7:0] data_q;
  always_ff @(posedge clk_i) begin
    if (rst_i)
      data_q <= '0;
    else if (shift_en)
      data_q <= {rx_sync, data_q[7:1]};
  end

  assign data_o = data_q;

  logic [3:0] rx_data_cnt_q;

  always_ff @(posedge clk_i) begin
    if (rst_i || rx_cnt_clr)
      rx_data_cnt_q <= '0;
    else if (shift_en)
      rx_data_cnt_q <= rx_data_cnt_q + 1'b1;
  end
  
  // control path

  always_ff @(posedge clk_i) begin
    if (rst_i)
      state_q <= RX_IDLE;
    else
      state_q <= state_d;
  end

  always_comb begin
    shift_en = 1'b0;
    rx_cnt_clr = 1'b0;
    state_d = state_q;
    error_o = 1'b0;
    data_valid_o = 1'b0;
    case (state_q)
      RX_IDLE: begin
        rx_cnt_clr = 1'b1;
        if (~rx_sync)
          state_d = RX_START;
      end

      RX_START: begin
        if (rx_sync)
          state_d = RX_ERROR;
        else if (cnt_q == (CYCLES_PER_BIT / 2) - 1)
          state_d = RX_DATA;
      end

      RX_DATA: begin
        if (cnt_q == CYCLES_PER_BIT - 1) begin
          shift_en = 1'b1;
          if (rx_data_cnt_q == 4'd7)
            state_d = RX_STOP;
        end
      end

      RX_STOP: begin
        if (cnt_q == (CYCLES_PER_BIT / 2) - 1)
          state_d = RX_STOP2;
      end

      RX_STOP2: begin
        if (cnt_q == (CYCLES_PER_BIT / 2) - 1 && rx_sync) begin
          state_d = RX_IDLE;
          data_valid_o = 1'b1;
        end else if (~rx_sync)
          state_d = RX_ERROR;
      end

      RX_ERROR: begin
        error_o = 1'b1;
        state_d = RX_IDLE;
      end

      default:
        state_d = RX_IDLE;
    endcase
  end
  
endmodule