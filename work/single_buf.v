
module single_buf (input a, output x);
    (* keep = 1 *) scs130lp_buf_4 my_buf (.A(a), .X(x));
endmodule
