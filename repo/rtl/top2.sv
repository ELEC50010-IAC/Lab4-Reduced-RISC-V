module top #(
    parameter DATA_WIDTH = 32
) (
    input   logic clk,
    input   logic rst,
    /* verilator lint_off UNUSED */
    input   logic trigger,
    /* verilator lint_on UNUSED */
    output  logic [DATA_WIDTH-1:0] a0   
);

// Fetch Stage Wires
logic [31:0] PCF, PCPlus4F, InstrF;
logic PredTakenF;
logic [31:0] PredTargetF;

// Hazard/Redirect (tied off until A's unit lands)
logic StallF, StallD, FlushD;
logic MispredictE;
logic [31:0] RedirectPCE;
logic StallE, FlushE;
logic [1:0] ForwardAE, ForwardBE;
logic StallM, FlushW;
logic MemBusyM;
assign PredTakenF = 1'b0;
assign PredTargetF = 32'b0;
assign StallF = 1'b0;
assign StallD = 1'b0;
assign FlushD = 1'b0;
assign MispredictE = 1'b0;
assign RedirectPCE = 32'b0;
assign StallE = 1'b0;
assign FlushE = 1'b0;
assign ForwardAE = 2'b0;
assign ForwardBE = 2'b0;
assign StallM = 1'b0;
assign FlushW = 1'b0;
assign MemBusyM = 1'b0;


// Decode Stage Wires

// outputs of if_id
logic [31:0] InstrD, PCD, PCPlus4D;
logic PredTakenD;
logic [31:0] PredTargetD;

// instruction fields
logic [4:0] Rs1D, Rs2D, RdD;
logic [2:0] funct3D;
assign Rs1D = InstrD[19:15];
assign Rs2D = InstrD[24:20];
assign RdD = InstrD[11:7];
assign funct3D = InstrD[14:12];

// register file and sign extend outputs
logic [31:0] RD1D, RD2D, ImmExtD;

// control unit outputs
logic RegWriteD, MemWriteD, MemReadD;
logic [1:0] ResultSrcD;
logic [3:0] ALUControlD;
logic ALUSrcD, ALUSrcAD;
logic [2:0] ImmSrcD;
logic BranchD, JumpD, JalrD;

// Execute Stage

// outputs of id_ex: control
logic RegWriteE, MemWriteE, MemReadE;
logic [1:0] ResultSrcE;
logic [3:0] ALUControlE;
logic ALUSrcE, ALUSrcAE;
logic BranchE, JumpE, JalrE;

// outputs of id_ex: data
logic [31:0] RD1E, RD2E, ImmExtE, PCE, PCPlus4E;
logic [4:0] Rs1E, Rs2E, RdE;
logic [2:0] funct3E;
logic PredTakenE;
logic [31:0] PredTargetE;

// forwarding and operand 
logic [31:0] ForwardedAE;  // forwarded RD1 (before the ALUSrcA mux)
logic [31:0] WriteDataE;  // forwarded RD2 (store data, branch unit, ALUSrc mux)
logic [31:0] SrcAE, SrcBE;

// ALU, results and branch logic
logic [31:0] ALUResultE, ExecResultE;
logic [31:0] PCTargetE;
logic BranchTakenE;

// Memory Stage
logic RegWriteM, MemWriteM, MemReadM;
logic [31:0] ExecResultM, WriteDataM, ReadDataM;
logic [4:0] RdM;
logic [2:0] funct3M;

// Write-Back Stage
logic RegWriteW, MemReadW;
logic [31:0] ExecResultW, ReadDataW, ResultW;
logic [4:0] RdW;


// Fetch Stage Instatiation
pc_top #(.WIDTH(32)) pc_reg(
    .clk(clk),
    .en(~StallF),
    .Mispredict(MispredictE),
    .RedirectPC(RedirectPCE),
    .PredTaken(PredTakenF),
    .PredTarget(PredTargetF),
    .PC(PCF),
    .PCPlus4(PCPlus4),
);

instr_mem #() imem(
    .A(PCF),
    .RD(InstrF)
);

if_id fd_pipeline_reg(
    .clk(clk),
    .rst(rst),
    .en(~StallD),
    .clr(FlushD),
    .InstrF(InstrF),
    .PCF(PCF),
    .PCPlus4F(PCPlus4F),
    .PredTakenF(PredTakenF),
    .PredTargetF(PredTargetF),
    .InstrD(InstrD),
    .PCD(PCD),
    .PCPlus4D(PCPlus4D),
    .PredTakenD(PredTakenD),
    .PredTargetD(PredTargetD),
)

control_unit control(
    .RegWrite(RegWrite),
    .ALUControl(ALUControl),
    .ALUSrc(ALUSrc),
    .ImmSrc(ImmSrc),
    .PCSrc(PCSrc),
    .ALUSrcA(ALUSrcA),
    .MemWrite(MemWrite),
    .ResultSrc(ResultSrc),
    .BranchTaken(BranchTaken),
    .op(instr[6:0]),
    .funct3(instr[14:12]),
    .funct7b5(instr[30])
);

sign_ext signext(
    .Instr(instr),
    .ImmSrc(ImmSrc),
    .ImmExt(ImmExt)
);

regfile #(.DATA_WIDTH(32), .ADDR_WIDTH(5)) rf(
    .A1(rs1),
    .A2(rs2),
    .A3(rd),
    .WD3(Result),
    .WE3(RegWrite),
    .clk(clk),
    .RD1(RD1),
    .RD2(RD2),
    .a0(a0)
);

mux #(.DATA_WIDTH(32)) alu_src_mux(
    .in0(RD2),
    .in1(ImmExt),
    .sel(ALUSrc),
    .out(SrcB)
);

alu #(.DATA_WIDTH(32)) alu_unit(
    .SrcA(SrcA),
    .SrcB(SrcB),
    .ALUControl(ALUControl),
    .ALUResult(ALUResult),
    .Zero(Zero_unused)
);
    



branch_unit branch(
    .RD1(RD1),
    .RD2(RD2),
    .funct3(instr[14:12]),
    .BranchTaken(BranchTaken)
);

mux #(.DATA_WIDTH(32)) alu_srca_mux(
    .in0(RD1),          // normal instructions
    .in1(PC),          // auipc
    .sel(ALUSrcA),
    .out(SrcA)
);

data_mem data_mem_unit(
    .clk(clk),
    .funct3(instr[14:12]),
    .WE(MemWrite),
    .RD(ReadData),
    .A(ALUResult),
    .WD(RD2)
);

mux4 result_mux(
    .in0(ALUResult),
    .in1(ReadData),
    .in2(PCPlus4),
    .in3(ImmExt),          // lui
    .sel(ResultSrc),
    .out(Result)
);

endmodule
