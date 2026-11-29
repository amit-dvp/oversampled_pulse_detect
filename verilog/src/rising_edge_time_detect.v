// Date: 11/11/26
// Author : Amit S. 
// Design description:
//
// 
//        This design calculates the time of pulse rising edge
//        with 2.5ns resolution based on inputs from
//        data oversample block.
//        Note: this measurement has about 600 ps error inserted by 
//              master and slave IDELAY blocks.  
//        At the first stage the block detects master or slave 
//        data rising edge between following boundaries:
//         1. between 270 degree in previous clk period and 0 degree in current clk period
//         2. between 0 degree and 90 degree in current clk period
//         3. between 90 degree and 180 degree in current clk period
//         4. between 180 degree and 270 degree in current clk period
//       
//        At the second stage the most early detection will be choosen.
//           
//
//
//


`timescale 1ns / 1ps
`default_nettype none 


module rising_edge_time_detect 
    (
            // inputs
            input wire clk100          ,
            input wire clk100_rst      ,
            input wire [63:0] time_cnt ,
            input wire q1m             ,
            input wire q2m             ,
            input wire q3m             ,
            input wire q4m             ,
            input wire q4m_prev        ,
            input wire q1s             ,
            input wire q2s             ,
            input wire q3s             ,
            input wire q4s             ,
            input wire q4s_prev        ,
            // outputs
            output reg pulse_time_en_pl , 
            output wire pulse_time       , 
            output reg [1:0] sub_period_time  
        );

        reg rise_0_90    ; 
        reg rise_90_180  ; 
        reg rise_180_270 ; 
        reg rise_270_0   ; 
        reg q1m_f        ; 
        reg q1m_ff       ; 
        reg q2m_f        ; 
        reg q2m_ff       ; 
        reg q3m_f        ; 
        reg q3m_ff       ; 
        reg q4m_f        ; 
        reg q4m_ff       ; 
        reg q4m_prev_f   ;     
        reg q4m_prev_ff  ; 
        reg q1s_f        ; 
        reg q1s_ff       ; 
        reg q2s_f        ; 
        reg q2s_ff       ; 
        reg q3s_f        ; 
        reg q3s_ff       ; 
        reg q4s_f        ; 
        reg q4s_ff       ; 
        reg q4s_prev_f   ; 
        reg q4s_prev_ff  ; 
        reg [2:0] valid_cnt;
        reg data_mask    ;
        reg [63:0] sig_pulse_time ;          
        localparam [63:0] C_DELAY_FOR_270_0     = 64'h0000_0000_0000_0006; 
        localparam [63:0] C_DELAY_FOR_NON_270_0 = 64'h0000_0000_0000_0005;
        localparam [1:0]  C_EVENT_270_0         = 2'b00;
        localparam [1:0]  C_EVENT_0_90          = 2'b01;
        localparam [1:0]  C_EVENT_90_180        = 2'b10;
        localparam [1:0]  C_EVENT_180_270       = 2'b11;  

        // sample inputs form ISERDES twice to prevent metastability 
        // propagation to internal logic:
        always @(posedge clk100, posedge clk100_rst)    
            begin
              if (clk100_rst)
                begin
                    q1m_f       <= 1'b0;
                    q1m_ff      <= 1'b0;
                    q2m_f       <= 1'b0;
                    q2m_ff      <= 1'b0;
                    q3m_f       <= 1'b0;
                    q3m_ff      <= 1'b0;
                    q4m_f       <= 1'b0;
                    q4m_ff      <= 1'b0;
                    q4m_prev_f  <= 1'b0;
                    q4m_prev_ff <= 1'b0;
                    // invert slave signals
                    q1s_f       <= 1'b1;
                    q1s_ff      <= 1'b0;
                    q2s_f       <= 1'b1;
                    q2s_ff      <= 1'b1;
                    q3s_f       <= 1'b1;
                    q3s_ff      <= 1'b1;
                    q4s_f       <= 1'b1;
                    q4s_ff      <= 1'b1;
                    q4s_prev_f  <= 1'b1;
                    q4s_prev_ff <= 1'b1;
                    q4s_prev_ff <= 1'b1;
                end
              else       
                begin
                    q1m_f       <= q1m;
                    q1m_ff      <= q1m_f;
                    q2m_f       <= q2m;
                    q2m_ff      <= q2m_f;
                    q3m_f       <= q3m;
                    q3m_ff      <= q3m_f;
                    q4m_f       <= q4m;
                    q4m_ff      <= q4m_f;
                    q4m_prev_f  <= q4m_prev;
                    q4m_prev_ff <= q4m_prev_f;
                    q1s_f       <= ~ q1s;  // invert slave output 
                    q1s_ff      <= q1s_f;
                    q2s_f       <= ~ q2s;  // invert slave output
                    q2s_ff      <= q2s_f;
                    q3s_f       <= ~ q3s;  // invert slave output
                    q3s_ff      <= q3s_f;
                    q4s_f       <= ~ q4s;  // invert slave output
                    q4s_ff      <= q4s_f;
                    q4s_prev_f  <= ~ q4s_prev;  // invert slave output
                    q4s_prev_ff <= q4s_prev_f;
                end
            end    



        // Priority detection of the rising edge, based on the order
        // in which this edge appears:
        //         1st priority:   between CLK270 and CLK0
        //         2nd priority:   between CLK0 and CLK90
        //         3rd priority:   between CLK90 and CLK180
        //         4th priority:   between CLK180 and CLK270
        //         // Only the highest-priority detection registers the rising-edge time.
        // If a higher-priority detection occurs in the same clock period,
        // all lower-priority detections are ignored.
        always @ (posedge clk100, posedge clk100_rst)
            begin
                if (clk100_rst) 
                    begin 
                        rise_270_0      <= 1'b0;
                        rise_0_90       <= 1'b0;
                        rise_90_180     <= 1'b0;
                        rise_180_270    <= 1'b0;
                    end    
                else
                    // detect rising edge between CLK270 and CLK0
                    // CLK period delay added in q4m_prev calculation, i.e. if it is detected, 
                    // the actual event occured during previous clk period !!!
                    if ( ((q4m_prev_ff == 1'b0) && (q1m_ff == 1'b1)) ||                 
                         ((q4s_prev_ff == 1'b0) && (q1s_ff == 1'b1)) ) 
                        rise_270_0 <= 1'b1;
                    // detect rising edge between CLK0 and CLK90:
                    else 
                        if ( ((q1m_ff == 1'b0) && (q3m_ff == 1'b1)) ||                 
                             ((q1s_ff == 1'b0) && (q3s_ff == 1'b1)) ) 
                            rise_0_90 <= 1'b1;
                    // detect rising edge between CLK90 and CLK180:
                    else
                        if ( ((q3m_ff == 1'b0) && (q2m_ff == 1'b1)) ||                 
                             ((q3s_ff == 1'b0) && (q2s_ff == 1'b1)) )
                            rise_90_180 <= 1'b1;
                    // detect rising edge between CLK180 and CLK270:
                    else
                        if ( ((q2m_ff == 1'b0) && (q4m_ff == 1'b1)) ||                 
                             ((q2s_ff == 1'b0) && (q4s_ff == 1'b1)) )
                            rise_180_270 <= 1'b1;
                    else 
                        begin             
                            rise_270_0   <= 1'b0;
                            rise_0_90    <= 1'b0;
                            rise_90_180  <= 1'b0;
                            rise_180_270 <= 1'b0;
                        end     
            end         



        // Generate DATA_MASK for first 16 clocks after reset  
        // to prevent generation of pseudo rising edge after reset release when 
        // IBUFDS_DIFF_OUT input is 0.   
        // This pseudo pulse generated because slave ISERDES set its 
        //    output to 0 at reset. 
            
        // data_mask_generation:
        always @(posedge clk100, posedge clk100_rst)
            begin
                if (clk100_rst)
                    begin
                        valid_cnt <= 3'b000;
                        data_mask <= 1'b1;
                    end    
                else 
                    begin
                        if (valid_cnt == 3'b111)
                            data_mask <= 1'b0;
                        
                        if (valid_cnt != 3'b111)
                            valid_cnt <= valid_cnt + 3'b001;
                    end    
            end

        // pulse time lock
        always @ (posedge clk100, posedge clk100_rst)
            begin
                if (clk100_rst) 
                    begin
                        sig_pulse_time      <= 64'h0000_0000_0000_0000;
                        pulse_time_en_pl    <= 1'b0;
                        sub_period_time     <= 2'b00;
                    end
                else 
                    if ((rise_270_0 == 1'b1)&&(data_mask==1'b0))
                        begin 
                            sig_pulse_time      <= time_cnt - C_DELAY_FOR_270_0;
                            pulse_time_en_pl    <= 1'b1;
                            sub_period_time     <= C_EVENT_270_0;
                        end    
                    else
                        begin
                            if  ((data_mask==1'b0) &&
                                ((rise_0_90 == 1'b1) || (rise_90_180 == 1'b1) || (rise_180_270 == 1'b1))) 
                                begin
                                    sig_pulse_time      <= time_cnt - C_DELAY_FOR_NON_270_0;
                                    pulse_time_en_pl    <= 1'b1;
                                    if (rise_0_90 == 1'b1) 
                                        sub_period_time <= C_EVENT_0_90;
                                    
                                    if (rise_90_180 == 1'b1)
                                        sub_period_time <= C_EVENT_90_180;
                                    
                                    if (rise_180_270 == 1'b1)
                                        sub_period_time <= C_EVENT_180_270;
                                end    
                            else
                                begin
                                    sig_pulse_time      <= 64'h0000_0000_0000_0000; 
                                    pulse_time_en_pl    <= 1'b0;
                                    sub_period_time     <= 2'b00;
                                end
                        end    
            end        

        assign pulse_time = sig_pulse_time;

endmodule    

`default_nettype wire

 