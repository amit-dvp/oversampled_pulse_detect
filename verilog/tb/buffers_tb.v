// Date: 11/11/26
// Author : Amit S. 
// Design description:
//      Testbench for buffers block
// 

`timescale 1ns / 1ps    // set simulation resolution
`default_nettype none   // Turn off implicit net declaration


module buffers_tb ;


    reg sys_clk_100MHz_p  = 1'b0;   
    reg sys_clk_100MHz_n  = 1'b1;   
    reg sys_rst           = 1'b0;   
    wire clk100       ;   
    wire clk100_rst   ;   
    wire clk100_ph90  ;   
    wire clk200       ;   
    wire clk200_rst   ;   



localparam real C_CLK_PERIOD = 10.0 ;                 //ns 
localparam real C_HALF_CLK_PERIOD = C_CLK_PERIOD/2.0;
localparam real C_RESET_TIME = 30.0 ;                 //ns



always
    begin
        # (C_HALF_CLK_PERIOD);
        sys_clk_100MHz_p = ~ sys_clk_100MHz_p;
        sys_clk_100MHz_n = ~ sys_clk_100MHz_n;  
    end
    
    

initial
    begin
        # (C_RESET_TIME );
        sys_rst = ~ sys_rst;

    end    


buffers buffers_inst 
    (
        .sys_clk_100MHz_p (sys_clk_100MHz_p),    // positive input of LVDS clock
        .sys_clk_100MHz_n (sys_clk_100MHz_n),    // negative input of LVDS clock
        .sys_rst          (sys_rst)     ,
        .clk100           (clk100)      ,        // clock 100MHz 
        .clk100_rst       (clk100_rst)  ,        // reset syncronized to clk 100MHz
        .clk100_ph90      (clk100_ph90) ,        // clock 100Mhz with 90 degree phase
        .clk200           (clk200)      ,        // clock 200MHz
        .clk200_rst       (clk200_rst)           // reset synchronized with clock 200Mhz
        
    );

    
    
endmodule // buffers_tb    

`default_nettype wire   // Turn off implicit net declaration

