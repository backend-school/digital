// RTL coded Dual Port RAM with compatible interface for Vendor RAM
// Works on posedge clk

module ram_dualport #(
    parameter int ADDR_WIDTH = 12,
    parameter int DATA_WIDTH = 32,
    parameter int NUM_WMASKS = DATA_WIDTH / 8,
    parameter bit READ_FIRST = 1'b1
) (
    input  logic                    clk0,
    input  logic                    csb0,      // active-low chip select
    input  logic                    web0,      // active-low write enable (0 = write, 1 = read)
    input  logic [NUM_WMASKS-1:0]   wmask0,    // byte write mask (1 = write byte)
    input  logic [ADDR_WIDTH-1:0]   addr0,
    input  logic [DATA_WIDTH-1:0]   din0,
    output logic [DATA_WIDTH-1:0]   dout0,

    input  logic                    clk1,
    input  logic                    csb1,
    input  logic                    web1,
    input  logic [NUM_WMASKS-1:0]   wmask1,
    input  logic [ADDR_WIDTH-1:0]   addr1,
    input  logic [DATA_WIDTH-1:0]   din1,
    output logic [DATA_WIDTH-1:0]   dout1
);

  localparam int DEPTH = 1 << ADDR_WIDTH;
  localparam int STRB_W = NUM_WMASKS;

  // ------------------------------------------------------------------
  // Storage
  // ------------------------------------------------------------------
  logic [DATA_WIDTH-1:0] mem [0:DEPTH-1];

  // ------------------------------------------------------------------
  // Port 0
  // ------------------------------------------------------------------
  always_ff @(posedge clk0) begin
    if (!csb0) begin
      if (!web0) begin
        // Write: apply byte strobes
        for (int b = 0; b < STRB_W; b++) begin
          if (wmask0[b])
            mem[addr0][b*8 +: 8] <= din0[b*8 +: 8];
        end
        // Read-first: dout0 gets the old value on a same-address read
        if (READ_FIRST)
          dout0 <= mem[addr0];
      end else begin
        // Read: 1-cycle latency, registered output
        dout0 <= mem[addr0];
      end
    end
  end

  // ------------------------------------------------------------------
  // Port 1
  // ------------------------------------------------------------------
  always_ff @(posedge clk1) begin
    if (!csb1) begin
      if (!web1) begin
        for (int b = 0; b < STRB_W; b++) begin
          if (wmask1[b])
            mem[addr1][b*8 +: 8] <= din1[b*8 +: 8];
        end
        if (READ_FIRST)
          dout1 <= mem[addr1];
      end else begin
        dout1 <= mem[addr1];
      end
    end
  end

endmodule