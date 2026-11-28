/* verilator lint_off UNUSED */
module branch_predictor # (
    parameter WIDTH = 32,
    parameter ENTRIES = 16
)(
    input logic clk,
    input logic rst,
    input logic [WIDTH-1:0] PCF,
    output logic PredTakenF,
    output logic [WIDTH-1:0] PredTargetF,
    input logic UpdateEn,
    input logic [WIDTH-1:0] UpdatePC,
    input logic UpdateTaken,
    input logic [WIDTH-1:0] UpdateTarget  
);

assign PredTakenF = 0;
assign PredTargetF = 32'h00000000;


endmodule
/* verilator lint_off UNUSED */
