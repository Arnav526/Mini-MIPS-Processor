`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 02/09/2026 02:07:25 PM
// Design Name: 
// Module Name: addsub
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
/////////////////////////////////////////////////////////////////////////////////
//module fulladder(
//    input a,
//    input b,
//    input cin,
//    output sum,
//    output cout
//    );
//    assign sum = a^b^cin;
//    assign cout = (a&b) | (b&cin) | (cin & a);
//endmodule

module addsub(
    input [31:0] a,
    input [31:0] b,
    input sub,
    output reg [31:0] sum
    );
    wire[31:0] ad,su;
    wire[31:0] c1,c2,c3;
    wire[31:0] bcomp,bc;
    assign bcomp = (~b);
    
    genvar k;
    fulladder fa3(1'b0,bcomp[0], 1'b1, bc[0], c3[0]);
    generate for(k=1;k<32;k=k+1) begin: ripple3
        fulladder fa(1'b0,bcomp[k],c3[k-1],bc[k],c3[k]);
    end
    endgenerate
    
    genvar i;
    fulladder fa0(a[0],b[0], 1'b0, ad[0], c1[0]);
    generate for(i=1;i<32;i=i+1) begin: ripple
        fulladder fa(a[i],b[i],c1[i-1],ad[i],c1[i]);
    end
    endgenerate

    genvar j;
    fulladder fa1(a[0],bc[0], 1'b0, su[0], c2[0]);
    generate for(j=1;j<32;j=j+1) begin: ripple2
        fulladder fa(a[j],bc[j],c2[j-1],su[j],c2[j]);
    end
    endgenerate
    
    always @(*) begin
        if(sub==0) begin 
            sum <= ad;
        end 
        else begin 
//            if(a>b) begin
//                sum <= su;
//            end
//            else begin
//                sum <= (~su)+1'b1;
//            end
//              if(su[31]==1) begin 
//                sum <= (~su) + 1'b1;
//              end
//              else begin
//                sum <= su;
//              end
            sum <= su;
        end
     
    end
endmodule

//wire[31:0] c;
//    genvar i;
//    fulladder fa0(a[0],b[0], 1'b0, sum[0], c[0]);
//    generate for(i=1;i<32;i=i+1) begin: ripple
//        fulladder fa(a[i],b[i],c[i-1],sum[i],c[i]);
//    end
//    endgenerate
//    assign cout = c[31];
