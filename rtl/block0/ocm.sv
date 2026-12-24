// OCM - on-chip memory
// AXI4-Lite memory mapped SRAM module

module ocm #(
    parameter AWIDTH    = 32,
    parameter DWIDTH    = 32,
    parameter MEM_DEPTH = 1024,          // number of DWIDTH-wide words
    parameter BASE      = 32'h0000_0000  // AXI base address (for out-of-range signature)
) (
    axi4_lite_if.slave axi
);

  // -----------------------------------------------------------------
  // Local parameters
  // -----------------------------------------------------------------
  localparam STRB_W = DWIDTH / 8;
  localparam BYTE_OFF = $clog2(STRB_W);  // 2 for 32-bit
  localparam ADDR_BITS = $clog2(MEM_DEPTH);  // 10 for 1024

  // -----------------------------------------------------------------
  // Storage
  // -----------------------------------------------------------------
  logic [DWIDTH-1:0] mem[0:MEM_DEPTH-1];

  // -----------------------------------------------------------------
  // Write channel (AW + W -> B)
  // -----------------------------------------------------------------
  typedef enum logic [1:0] {
    W_IDLE,
    W_DATA,  // AW accepted, waiting for W
    W_RESP   // drive B response
  } wstate_t;

  wstate_t              wstate;
  logic    [AWIDTH-1:0] awaddr_q;

  wire                  aw_hs = axi.awvalid & axi.awready;
  wire                  w_hs = axi.wvalid & axi.wready;

  assign axi.awready = (wstate == W_IDLE);
  assign axi.wready  = (wstate == W_DATA);
  assign axi.bvalid  = (wstate == W_RESP);
  assign axi.bresp   = 2'b00;

  // -----------------------------------------------------------------
  // Read channel (AR -> R)
  // -----------------------------------------------------------------
  typedef enum logic [1:0] {
    R_IDLE,
    R_RESP
  } rstate_t;

  rstate_t                 rstate;
  logic    [   AWIDTH-1:0] araddr_full_q;  // full address, for out-of-range check
  logic    [ADDR_BITS-1:0] raddr_q;  // truncated word index
  logic    [   DWIDTH-1:0] rdata_q;

  assign axi.arready = (rstate == R_IDLE);
  assign axi.rvalid  = (rstate == R_RESP);
  assign axi.rresp   = 2'b00;
  assign axi.rdata   = rdata_q;

  // -----------------------------------------------------------------
  // Write FSM
  // -----------------------------------------------------------------
  always_ff @(posedge axi.clk or negedge axi.rstb) begin
    if (!axi.rstb) begin
      wstate   <= W_IDLE;
      awaddr_q <= '0;
    end else begin
      case (wstate)
        W_IDLE: begin
          if (aw_hs) begin
            awaddr_q <= axi.awaddr;
            wstate   <= W_DATA;
          end
        end

        W_DATA: begin
          if (w_hs) begin
            for (int b = 0; b < STRB_W; b++) begin
              if (axi.wstrb[b]) begin
                mem[awaddr_q[BYTE_OFF+:ADDR_BITS]][b*8+:8] <= axi.wdata[b*8+:8];
              end
            end
            wstate <= W_RESP;
          end
        end

        W_RESP: begin
          if (axi.bready) begin
            wstate <= W_IDLE;
          end
        end

        default: wstate <= W_IDLE;
      endcase
    end
  end

  // -----------------------------------------------------------------
  // Read FSM
  // -----------------------------------------------------------------
  always_ff @(posedge axi.clk or negedge axi.rstb) begin
    if (!axi.rstb) begin
      rstate        <= R_IDLE;
      araddr_full_q <= '0;
      raddr_q       <= '0;
      rdata_q       <= '0;
    end else begin
      case (rstate)
        R_IDLE: begin
          if (axi.arvalid && axi.arready) begin
            araddr_full_q <= axi.araddr;
            raddr_q       <= axi.araddr[BYTE_OFF+:ADDR_BITS];
            // Latch read data immediately on AR handshake so it is valid
            // on the very first cycle of R_RESP when rvalid asserts
            if (((axi.araddr - BASE) >> (BYTE_OFF + ADDR_BITS)) != 0)
              rdata_q <= axi.araddr ^ 32'hA5A5A5A5;
            else
              rdata_q <= mem[axi.araddr[BYTE_OFF+:ADDR_BITS]];
            rstate <= R_RESP;
          end
        end

        R_RESP: begin
          if (axi.rready) begin
            rstate <= R_IDLE;
          end
        end

        default: rstate <= R_IDLE;
      endcase
    end
  end

endmodule
