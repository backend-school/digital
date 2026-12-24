// AXI4-Stream interface with modports

interface axi4_stream_if #(
    parameter DWIDTH = 8,
    parameter TWIDTH = 1,      // width of tkeep (bytes), tstrb, tid, tdest
    parameter IWIDTH = 1,      // width of tid
    parameter DWIDTH_ID = 1    // width of tdest (rename to avoid clash)
) (
    input logic clk,
    logic rstb
);

  // Payload
  logic [DWIDTH-1:0]      tdata;
  logic [DWIDTH/8-1:0]    tkeep;
  logic [DWIDTH/8-1:0]    tstrb;
  logic                   tlast;
  logic [IWIDTH-1:0]      tid;
  logic [DWIDTH_ID-1:0]   tdest;
  logic [           0:0]  tuser;

  // Handshake
  logic tvalid;
  logic tready;

  // Master modport: drives payload + tvalid, receives tready
  modport master (
      input  clk,
      input  rstb,
      output tdata,
      output tkeep,
      output tstrb,
      output tlast,
      output tid,
      output tdest,
      output tuser,
      output tvalid,
      input  tready
  );

  // Slave modport: receives payload + tvalid, drives tready
  modport slave (
      input  clk,
      input  rstb,
      input  tdata,
      input  tkeep,
      input  tstrb,
      input  tlast,
      input  tid,
      input  tdest,
      input  tuser,
      input  tvalid,
      output tready
  );

endinterface