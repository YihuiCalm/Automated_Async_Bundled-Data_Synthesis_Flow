`timescale 1ns / 1ps
// A Muller C-element
module MCEL (
    input  rst_n,
    input  a,
    input  b,
    output q
);


    wire p1 = !(a & q);
    wire q1 = !(b & q);
    wire r1 = !(a & b);
    assign q = !rst_n ? 0 : !(p1 & q1 & r1);
endmodule
