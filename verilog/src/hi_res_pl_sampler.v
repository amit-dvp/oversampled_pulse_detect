// Date: 11/11/26
// Author : Amit S. 
// Design description:
//
// 
//        This design detects 10ns pulse with 2.5ns resolution using oversampling
//       


`timescale 1ns / 1ps  // set simulation resolution
`default_nettype none // Turn off implicit net declaration

module hi_res_pl_sampler  
    (
        input wire sys_clk_100MHz_p, // positive input of LVDS clock
        input wire sys_clk_100MHz_n, // negative input of LVDS clock
        input wire sys_rst,          // system reset input (active low)
        input wire pulse_in_p,       // positive pulse input (LVDS)
        input wire pulse_in_n        // negative pulse input (LVDS)
    );




    wire clk100      ;
    wire clk100_rst  ;
    wire clk100_ph90 ;
    wire clk200      ;
    wire clk200_rst  ;
    wire [63:0] time_cnt; 
    wire q1m         ;
    wire q2m         ;
    wire q3m         ; 
    wire q4m         ;
    wire q4m_prev    ;
    wire q1s         ; 
    wire q2s         ;
    wire q3s         ;
    wire q4s         ; 
    wire q4s_prev    ; 

    buffers buffers_inst 
        (
            // inputs
            .sys_clk_100MHz_p(sys_clk_100MHz_p),    // positive input of LVDS clock
            .sys_clk_100MHz_n(sys_clk_100MHz_n),    // negative input of LVDS clock
            .sys_rst(sys_rst),                      // system reset (active low)        
            //outputs 
            .clk100(clk100),                        // clock 100MHz 
            .clk100_rst(clk100_rst),                // reset syncronized to clk 100MHz
            .clk100_ph90(clk100_ph90),              // clock 100Mhz with 90 degree phase
            .clk200(clk200),                        // clock 200MHz
            .clk200_rst(clk200_rst)                 // reset synchronized with clock 200Mhz
            
        );
        
    data_oversample data_oversample_inst 
        (
            // inputs
            .din_p        (pulse_in_p), 
            .din_n        (pulse_in_n), 
            .clk100       (clk100), 
            .clk100_rst   (clk100_rst), 
            .clk100_ph90  (clk100_ph90), 
            .clk200       (clk200), 
            .clk200_rst   (clk200_rst), 
            // outputs 
            .time_cnt     (time_cnt), 
            .q1m          (q1m), 
            .q2m          (q2m), 
            .q3m          (q3m), 
            .q4m          (q4m), 
            .q4m_prev     (q4m_prev), 
            .q1s          (q1s), 
            .q2s          (q2s), 
            .q3s          (q3s), 
            .q4s          (q4s), 
            .q4s_prev     (q4s_prev) 
        );

    rising_edge_time_detect rising_edge_time_detect_inst   
        (
            .clk100        (clk100),   
            .clk100_rst    (clk100_rst),   
            .time_cnt      (time_cnt),   
            .q1m           (q1m),   
            .q2m           (q2m),   
            .q3m           (q3m),   
            .q4m           (q4m),   
            .q4m_prev      (q4m_prev),   
            .q1s           (q1s),   
            .q2s           (q2s),   
            .q3s           (q3s),   
            .q4s           (q4s),   
            .q4s_prev      (q4s_prev)          
     );

endmodule

`default_nettype wire  // Turn on implicit net declaration