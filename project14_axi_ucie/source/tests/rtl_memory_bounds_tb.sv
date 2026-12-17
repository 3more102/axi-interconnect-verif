`timescale 1ns/1ps
module rtl_memory_bounds_tb;
  import axi_ucie_pkg::*;
  parameter int MEM_WORDS = 3;
  logic clk=0, rst_n=0;
  always #5 clk=~clk;
  logic [127:0] rx_flit,tx_flit;
  logic rx_valid,rx_ready,tx_valid,tx_ready;
  ucie_responder_model #(.MEM_WORDS(MEM_WORDS)) dut(.*);

  task automatic transfer(
    input ucie_opcode_e op,
    input logic [31:0] addr, data,
    input logic [3:0] strb,
    input logic [1:0] expected_status,
    input logic [31:0] expected_data
  );
    @(negedge clk);
    rx_flit=pack_req(op,addr,data,strb,8'h5a);
    rx_valid=1;
    do @(posedge clk); while(!rx_ready);
    @(negedge clk);
    rx_valid=0;
    if (!tx_valid || tx_flit[53:46] !== 8'h5a)
      $fatal(1,"missing or incorrectly tagged response");
    if (tx_flit[55:54] !== expected_status || tx_flit[91:60] !== expected_data)
      $fatal(1,"addr=%h status=%b expected=%b data=%h expected=%h",
             addr,tx_flit[55:54],expected_status,tx_flit[91:60],expected_data);
    tx_ready=1;
    @(negedge clk);
    tx_ready=0;
  endtask

  initial begin
    rx_valid=0; rx_flit='0; tx_ready=0;
    repeat(3) @(negedge clk); rst_n=1;
    transfer(UOP_RD_REQ,0,0,0,0,32'h10000000);
    transfer(UOP_RD_REQ,4*(MEM_WORDS-1),0,0,0,32'h10000000+MEM_WORDS-1);
    transfer(UOP_WR_REQ,4*(MEM_WORDS-1),32'h11223344,4'hf,0,0);
    transfer(UOP_RD_REQ,4*(MEM_WORDS-1),0,0,0,32'h11223344);
    transfer(UOP_WR_REQ,4*MEM_WORDS,32'h87654321,4'hf,2'b10,0);
    transfer(UOP_RD_REQ,4*MEM_WORDS,0,0,2'b10,0);
    transfer(UOP_WR_REQ,32'hF0000000,32'h87654321,4'hf,2'b10,0);
    transfer(UOP_RD_REQ,32'hF0000000,0,0,2'b10,0);
    transfer(UOP_RD_REQ,0,0,0,0,(MEM_WORDS==1)?32'h11223344:32'h10000000);
    $display("PASS responder bounds MEM_WORDS=%0d", MEM_WORDS);
    $finish;
  end
  initial begin #100000; $fatal(1,"timeout"); end
endmodule
