// AXI4-Lite interface with modports

interface axi4_lite_if #(
    parameter AWIDTH = 2,
    parameter DWIDTH = 8
) (
    input logic clk,
    logic rstb
);

  logic [  AWIDTH-1:0] awaddr;
  logic [         2:0] awprot;
  logic                awvalid;
  logic                awready;

  logic [  DWIDTH-1:0] wdata;
  logic [DWIDTH/8-1:0] wstrb;
  logic                wvalid;
  logic                wready;

  logic [         1:0] bresp;
  logic                bvalid;
  logic                bready;

  logic [  AWIDTH-1:0] araddr;
  logic [         2:0] arprot;
  logic                arvalid;
  logic                arready;

  logic [  DWIDTH-1:0] rdata;
  logic [         1:0] rresp;
  logic                rvalid;
  logic                rready;

  // Master modport: drives address/write/read requests, receives responses
  modport master(
      input clk,
      input rstb,
      output awaddr,
      output awprot,
      output awvalid,
      input awready,
      output wdata,
      output wstrb,
      output wvalid,
      input wready,
      input bresp,
      input bvalid,
      output bready,
      output araddr,
      output arprot,
      output arvalid,
      input arready,
      input rdata,
      input rresp,
      input rvalid,
      output rready
  );

  // Slave modport: receives address/write/read requests, drives responses
  modport slave(
      input clk,
      input rstb,
      input awaddr,
      input awprot,
      input awvalid,
      output awready,
      input wdata,
      input wstrb,
      input wvalid,
      output wready,
      output bresp,
      output bvalid,
      input bready,
      input araddr,
      input arprot,
      input arvalid,
      output arready,
      output rdata,
      output rresp,
      output rvalid,
      input rready
  );

endinterface
