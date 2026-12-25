`timescale 1ns/1ps

// Direct passive-checker stimulus. Test ordering independent of the DUT.
module tb_axi4_checker_bresp_order;
    reg aclk=0, aresetn=0;
    reg [3:0] awid=0, bid=0;
    reg [7:0] awlen=0;
    reg awvalid=0, wvalid=0, wlast=0, bvalid=0, bready=1;
    axi4_protocol_checker #(.NAME("BRESP_ORDER")) dut (
      .aclk(aclk), .aresetn(aresetn),
      .awid(awid), .awaddr(32'h100), .awlen(awlen), .awsize(3'd2),
      .awburst(2'b01), .awprot(3'd0), .awvalid(awvalid), .awready(1'b1),
      .wdata(32'h1234), .wstrb(4'hf), .wlast(wlast), .wvalid(wvalid), .wready(1'b1),
      .bid(bid), .bresp(2'b00), .bvalid(bvalid), .bready(bready),
      .arid(4'd0), .araddr(32'd0), .arlen(8'd0), .arsize(3'd2),
      .arburst(2'b01), .arprot(3'd0), .arvalid(1'b0), .arready(1'b1),
      .rid(4'd0), .rdata(32'd0), .rresp(2'b00), .rlast(1'b0),
      .rvalid(1'b0), .rready(1'b1));
    task tick;
        begin #5; aclk=1; #5; aclk=0; end
    endtask
    task step;
        input av; input [3:0] aid; input [7:0] len;
        input wv; input wl; input bv; input [3:0] bi; input br;
        begin
            awvalid=av; awid=aid; awlen=len;
            wvalid=wv; wlast=wl; bvalid=bv; bid=bi; bready=br;
            tick;
        end
    endtask
    task reset;
        begin
            aresetn=0; step(0,0,0,0,0,0,0,0);
            step(0,0,0,0,0,0,0,0); aresetn=1;
        end
    endtask
    integer errors;
    initial begin
        reset;
        // Two AWs, ordered W bursts, responses legally in different ID order.
        step(1,1,1,0,0,0,0,0);
        step(1,2,0,1,0,0,0,0);
        step(0,0,0,1,1,0,0,0);
        step(0,0,0,1,1,0,0,0);
        step(0,0,0,0,0,1,2,0);
        step(0,0,0,0,0,1,2,1);
        step(0,0,0,0,0,1,1,1);
        if (dut.error_count != 0) $fatal(1,"legal response ordering rejected");
        // Early response after AW, but before WLAST.
        reset; errors=dut.error_count;
        step(1,3,1,0,0,0,0,0);
        step(0,0,0,1,0,1,3,1);
        if (dut.error_count <= errors) $fatal(1,"premature B escaped checker");
        // AW+WLAST+BVALID in one sample: B is still premature.
        reset; errors=dut.error_count;
        step(1,4,0,1,1,1,4,1);
        if (dut.error_count <= errors) $fatal(1,"same-edge premature B escaped checker");
        // Unsolicited stalled BVALID must not wait for BREADY to be diagnosed.
        reset; errors=dut.error_count;
        step(0,0,0,0,0,1,5,0);
        if (dut.error_count <= errors) $fatal(1,"stalled unsolicited B escaped checker");
        // Reset discards an otherwise completed outstanding write.
        reset; step(1,6,0,1,1,0,0,0);
        reset; errors=dut.error_count;
        step(0,0,0,0,0,1,6,1);
        if (dut.error_count <= errors) $fatal(1,"stale B escaped after reset");
        $display("PASS: legal ID reordering and B stall; four premature/unsolicited response cases rejected");
        $finish;
    end
endmodule
