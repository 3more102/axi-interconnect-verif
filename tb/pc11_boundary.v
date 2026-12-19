`timescale 1ns / 1ps
// Passive monitor test. Drive only a single isolated AW or AR, not a DUT.
module pc11_boundary;
    reg aclk, resetn, awvalid, arvalid;
    reg [31:0] start;
    reg [7:0] len;
    reg [2:0] size;
    integer i, width, count, channel, correct, failures, expected, previous;
    integer first_byte, last_byte, beat;
    axi4_protocol_checker dut (
        .aclk(aclk), .aresetn(resetn),
        .awid(4'd0), .awaddr(start), .awlen(len), .awsize(size),
        .awburst(2'b01), .awprot(3'd0), .awvalid(awvalid), .awready(1'b1),
        .wdata(32'd0), .wstrb(4'd0), .wlast(1'b0), .wvalid(1'b0), .wready(1'b0),
        .bid(4'd0), .bresp(2'd0), .bvalid(1'b0), .bready(1'b0),
        .arid(4'd0), .araddr(start), .arlen(len), .arsize(size),
        .arburst(2'b01), .arprot(3'd0), .arvalid(arvalid), .arready(1'b1),
        .rid(4'd0), .rdata(32'd0), .rresp(2'd0), .rlast(1'b0),
        .rvalid(1'b0), .rready(1'b0)
    );
    task tick;
        begin
            #5 aclk = 1;
            #5 aclk = 0;
        end
    endtask
    initial begin
        aclk = 0;
        resetn = 0;
        awvalid = 0;
        arvalid = 0;
        correct = 0;
        failures = 0;
        for (channel = 0; channel < 2; channel = channel + 1)
        for (i = 4088; i < 4096; i = i + 1)
        for (width = 1; width <= 4; width = width * 2)
        for (count = 1; count <= 3; count = count + 1) begin
            resetn = 0;
            tick;
            resetn = 1;
            start = 32'h1000 + i;
            len = count - 1;
            size = width == 4 ? 2 : width == 2 ? 1 : 0;
            awvalid = channel == 0;
            arvalid = channel == 1;
            // Walk address containers per beat. On the first unaligned
            // transfer only bytes from the actual address to its aligned
            // container end belong to it. Later INCR beats are aligned.
            first_byte = i;
            last_byte = i;
            expected = 0;
            for (beat = 0; beat < count; beat = beat + 1) begin
                last_byte = first_byte;
                while ((last_byte + 1) % width != 0)
                    last_byte = last_byte + 1;
                if (last_byte >= 4096)
                    expected = 1;
                first_byte = last_byte + 1;
            end
            previous = dut.error_count;
            tick;
            if (dut.error_count - previous == expected)
                correct = correct + 1;
            else begin
                failures = failures + 1;
                $display("PC11 discrepancy: channel=%0d start=%h size=%0d count=%0d expected=%0d got=%0d",
                         channel, start, width, count, expected, dut.error_count - previous);
            end
            awvalid = 0;
            arvalid = 0;
        end
        $display("PC11 monitor boundary: %0d/%0d cases passed", correct, correct + failures);
        $finish;
    end
endmodule
