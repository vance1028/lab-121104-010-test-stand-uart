`timescale 1ns/1ps
module serial_line(input wire clk,reset,load,pause,physical_take,fast_cmd,readback_hold,input wire[7:0] value,
    output wire line,idle, output reg received,output reg[3:0] bit_index,output reg[1:0] phase,
    output reg [3:0] bit_receipt);
    reg [9:0] tail;
    reg busy, completed, fast_mode;
    reg [3:0] physical_bits;
    assign line=busy ? tail[0] : 1'b1;
    assign idle=!busy && !completed;
    always @(posedge clk) begin
        if(reset) begin tail<=10'h3ff; bit_index<=0; phase<=0; busy<=0; completed<=0; received<=0; fast_mode<=0; bit_receipt<=0; physical_bits<=0; end
        else begin
            received<=0;
            if(!readback_hold) bit_receipt<=physical_bits;
            if(load && idle) begin tail<={1'b1,value,1'b0}; bit_index<=0; phase<=0; busy<=1; fast_mode<=fast_cmd; bit_receipt<=0; physical_bits<=0; end
            else if(busy && !pause) begin
                if(fast_mode || (phase==0 && fast_cmd && !readback_hold) || phase==2) begin
                    if(phase==0 && fast_cmd && !readback_hold) fast_mode<=1;
                    phase<=0; tail<={1'b1,tail[9:1]};
                    physical_bits<=physical_bits+1'b1;
                    if(!readback_hold) bit_receipt<=physical_bits+1'b1;
                    if(bit_index==9) begin busy<=0; completed<=1; end
                    else bit_index<=bit_index+1'b1;
                end else phase<=phase+1'b1;
            end
            if(completed && physical_take) begin completed<=0; received<=1; end
        end
    end
endmodule

module bench_source(input wire clk,reset,input wire [6:0] drive,input wire [23:0] data,
    output wire [7:0] flags,output wire [15:0] reading);
    wire level_a,level_b,idle_a,idle_b,ack_a,ack_b;
    wire [3:0] a_bit,b_bit,a_receipt,b_receipt;
    wire [1:0] a_phase,b_phase;
    serial_line a(clk,reset,drive[0],drive[2],drive[4],data[22],1'b0,data[7:0],level_a,idle_a,ack_a,a_bit,a_phase,a_receipt);
    serial_line b(clk,reset,drive[1],drive[3],drive[5],data[23],data[20],data[15:8],level_b,idle_b,ack_b,b_bit,b_phase,b_receipt);
    assign flags={level_a,level_b,idle_a,idle_b,ack_a,ack_b,drive[6],(drive[0]||drive[1]) || data[7:0]==8'hac};
    assign reading=data[21] ? {4'ha,a_receipt,b_receipt,4'h0} : {data[19:16],a_bit,b_bit,a_phase,b_phase};
endmodule
