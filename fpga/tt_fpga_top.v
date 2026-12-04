// SPDX-License-Identifier: Apache-2.0
// The top for the Tiny Tapeout FPGA breakout (iCE40UP5K), in place of
// tt-support-tools' fpga/tt_fpga_top.v: a micro tile project has no uio_*
// and no ena ports, which that one connects.
`default_nettype none

module tt_fpga_top (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire       clk,
    input  wire       rst_n
);
  tt_um_theremin user_project (
      .ui_in (ui_in),
      .uo_out(uo_out),
      .clk   (clk),
      .rst_n (rst_n)
  );
endmodule
