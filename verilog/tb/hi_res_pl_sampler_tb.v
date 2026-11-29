// Date: 11/11/26
// Author : Amit S. 
// Design description:
//
// 
//        Testbench for hi_res_sampling design
//    

`timescale 1ns / 1ps
`default_nettype none

module hi_res_pl_sampler_tb ;



    reg sys_clk_100MHz_p = 1'b0;
    reg sys_clk_100MHz_n = 1'b1;
    reg sys_rst          = 1'b0;
    reg pulse_in_p       = 1'b0;
    reg pulse_in_n       = 1'b1;

    
    localparam real C_100Mhz_PERIOD = 10.0;                           //ns
    localparam real C_HALF_100MHz_PERIOD = C_100Mhz_PERIOD/2.0;
    localparam real C_RESET_ACTIVE_TIME = 222.7;
    localparam real C_INPUT_PULSE_WIDTH = 10.0;
    localparam real C_PULSE_START_TIME = 875.366;                    //  873.723 ns;



    // clock generation:
    always  
        begin
            # (C_HALF_100MHz_PERIOD);
            sys_clk_100MHz_p <= ~ sys_clk_100MHz_p;
            sys_clk_100MHz_n <= ~ sys_clk_100MHz_n;
        end         


    // reset generation:
    initial 
        begin
            # (C_RESET_ACTIVE_TIME);
            sys_rst <= ~ sys_rst;
        end 

    // asynchronous pulse generation:
    initial 
        begin
            # (C_PULSE_START_TIME);
            pulse_in_p <= ~ pulse_in_p;
            pulse_in_n <= ~ pulse_in_n;
            # (C_INPUT_PULSE_WIDTH);
            pulse_in_p <= ~ pulse_in_p;
            pulse_in_n <= ~ pulse_in_n;
        end 



    hi_res_pl_sampler hi_res_pl_sampler_inst  
        (
            .sys_clk_100MHz_p (sys_clk_100MHz_p),   // positive input of LVDS clock
            .sys_clk_100MHz_n (sys_clk_100MHz_n),   // negative input of LVDS clock
            .sys_rst          (sys_rst),            // system reset input (active low)
            .pulse_in_p       (pulse_in_p),         // positive pulse input (LVDS)
            .pulse_in_n       (pulse_in_n)          // negative pulse input (LVDS)
        );



endmodule

`default_nettype wire