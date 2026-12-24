`timescale 1ns / 1ps

module tb;

  localparam int AWIDTH = 32;
  localparam int DWIDTH = 32;
  localparam int MEM_DEPTH = 1024;
  localparam logic [31:0] BASE = 32'h0000_0000;

  logic clk = 1'b0;
  logic rstb = 1'b0;

  always #5 clk = ~clk;

  // Interface instance
  axi4_lite_if #(
      .AWIDTH(AWIDTH),
      .DWIDTH(DWIDTH)
  ) axi (
      .clk (clk),
      .rstb(rstb)
  );

  // DUT
  ocm #(
      .AWIDTH   (AWIDTH),
      .DWIDTH   (DWIDTH),
      .MEM_DEPTH(MEM_DEPTH),
      .BASE     (BASE)
  ) dut (
      .axi(axi.slave)
  );

  // -----------------------------------------------------------------
  // Helper tasks
  // -----------------------------------------------------------------
  int errors = 0;

  task automatic axi_write(input logic [31:0] addr, input logic [31:0] data,
                           input logic [3:0] strb = 4'hF);
    // AW
    @(posedge clk);
    axi.awaddr  <= addr;
    axi.awprot  <= 3'b000;
    axi.awvalid <= 1'b1;
    do @(posedge clk); while (!axi.awready);
    axi.awvalid <= 1'b0;

    // W
    axi.wdata   <= data;
    axi.wstrb   <= strb;
    axi.wvalid  <= 1'b1;
    do @(posedge clk); while (!axi.wready);
    axi.wvalid <= 1'b0;

    // B
    axi.bready <= 1'b1;
    do @(posedge clk); while (!axi.bvalid);
    axi.bready <= 1'b0;
  endtask

  task automatic axi_read(input logic [31:0] addr, output logic [31:0] data);
    // AR
    @(posedge clk);
    axi.araddr  <= addr;
    axi.arprot  <= 3'b000;
    axi.arvalid <= 1'b1;
    do @(posedge clk); while (!axi.arready);
    axi.arvalid <= 1'b0;

    // R
    axi.rready  <= 1'b1;
    do @(posedge clk); while (!axi.rvalid);
    data = axi.rdata;
    axi.rready <= 1'b0;
  endtask

  task automatic check(input logic [31:0] got, input logic [31:0] exp, input string msg);
    if (got !== exp) begin
      $display("FAIL @%0t: %s  got=0x%08h exp=0x%08h", $time, msg, got, exp);
      errors++;
    end else begin
      $display("PASS @%0t: %s = 0x%08h", $time, msg, got);
    end
  endtask

  // -----------------------------------------------------------------
  // Test sequence
  // -----------------------------------------------------------------
  logic [31:0] rdata;

  initial begin
    // ---- VCD tracing ----
    $dumpfile("sim.vcd");
    $dumpvars(0, tb);  // whole tb hierarchy (tb, axi, dut, ...)
    // Optionally limit depth / scope:
    //   $dumpvars(1, tb);       // only tb-level signals
    //   $dumpvars(0, dut);      // only DUT hierarchy
    //   $dumpvars(0, tb.axi);   // only interface signals

    // init master-side signals
    axi.awaddr = '0;
    axi.awprot = '0;
    axi.awvalid = 1'b0;
    axi.wdata = '0;
    axi.wstrb = '0;
    axi.wvalid = 1'b0;
    axi.bready = 1'b0;
    axi.araddr = '0;
    axi.arprot = '0;
    axi.arvalid = 1'b0;
    axi.rready = 1'b0;

    // reset
    rstb = 1'b0;
    repeat (5) @(posedge clk);
    rstb = 1'b1;
    repeat (2) @(posedge clk);

    // 1. Basic write/read
    axi_write(32'h0000_0000, 32'hDEAD_BEEF);
    axi_write(32'h0000_0004, 32'h1234_5678);
    axi_write(32'h0000_0008, 32'hCAFE_BABE);

    axi_read(32'h0000_0000, rdata);
    check(rdata, 32'hDEAD_BEEF, "word 0");
    axi_read(32'h0000_0004, rdata);
    check(rdata, 32'h1234_5678, "word 1");
    axi_read(32'h0000_0008, rdata);
    check(rdata, 32'hCAFE_BABE, "word 2");

    // 2. Byte-strobed write: low 2 bytes
    axi_write(32'h0000_0000, 32'h0000_AAAA, 4'b0011);
    axi_read(32'h0000_0000, rdata);
    check(rdata, 32'hDEAD_AAAA, "word 0 after strb=0011");

    // 3. High 2 bytes only
    axi_write(32'h0000_0004, 32'hBBBB_0000, 4'b1100);
    axi_read(32'h0000_0004, rdata);
    check(rdata, 32'hBBBB_5678, "word 1 after strb=1100");

    // 4. No strobes: unchanged
    axi_write(32'h0000_0008, 32'hFFFF_FFFF, 4'b0000);
    axi_read(32'h0000_0008, rdata);
    check(rdata, 32'hCAFE_BABE, "word 2 after strb=0000 (unchanged)");

    // 5. Last word of memory
    axi_write(32'h0000_0FFC, 32'h5A5A_A5A5);
    axi_read(32'h0000_0FFC, rdata);
    check(rdata, 32'h5A5A_A5A5, "word 1023");

    // 6. Out-of-range reads -> signature addr ^ 0xA5A5A5A5
    axi_read(32'h0000_1000, rdata);
    check(rdata, 32'h0000_1000 ^ 32'hA5A5_A5A5, "out-of-range read 0x1000");

    axi_read(32'h1234_5678, rdata);
    check(rdata, 32'h1234_5678 ^ 32'hA5A5_A5A5, "out-of-range read 0x1234_5678");

    // 7. Back-to-back writes then reads
    for (int i = 0; i < 8; i++) begin
      axi_write(32'h0000_0100 + i * 4, 32'hA000_0000 + i);
    end
    for (int i = 0; i < 8; i++) begin
      axi_read(32'h0000_0100 + i * 4, rdata);
      check(rdata, 32'hA000_0000 + i, $sformatf("b2b word %0d", i));
    end

    // 8. Reset and post-reset access
    rstb = 1'b0;
    repeat (2) @(posedge clk);
    rstb = 1'b1;
    repeat (2) @(posedge clk);

    axi_write(32'h0000_0200, 32'h1357_9BDF);
    axi_read(32'h0000_0200, rdata);
    check(rdata, 32'h1357_9BDF, "post-reset access");

    // done
    if (errors == 0) $display("ALL TESTS PASSED");
    else $display("%0d TEST(S) FAILED", errors);

    $dumpflush;  // ensure VCD is flushed before exit
    $finish;
  end

  // timeout guard
  initial begin
    #500_000;
    $display("TIMEOUT");
    $dumpflush;
    $finish;
  end

endmodule
