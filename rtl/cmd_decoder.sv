module cmd_decoder (
  input  logic [7:0] rx_byte_i,
  output logic [4:0] cmd,
  output logic       pr_req_o,
  output logic       wr_mem_req_o,
  output logic       rd_mem_req_o,
  output logic       sel_mem_o // 0 if memory A, 1 if memory B
);

  /*
    commands:
    0x1 stores vector A
    0x2 stores vector B
    0x7 euclidean distance between vectors
    0x8 dot product between vectors
  */
  always_comb begin
    pr_req_o     = 1'b0;
    wr_mem_req_o = 1'b0;
    rd_mem_req_o = 1'b0;
    sel_mem_o    = 1'b0;
    cmd          = rx_byte_i[4:0];
    case (cmd)
      5'd1: begin
        wr_mem_req_o = 1'b1;
        sel_mem_o    = 1'b0;
      end
      5'd2: begin
        wr_mem_req_o = 1'b1;
        sel_mem_o    = 1'b1;
      end
      5'd7: pr_req_o = 1'b1;
      5'd8: pr_req_o = 1'b1;
      default: ;
    endcase
  end
  
endmodule