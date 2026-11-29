-- Date: 11/11/26
-- Author : Amit S. 
-- Design description:
--
-- 
--        Testbench for hi_res_sampling design
--    

library ieee;
use ieee.std_logic_1164.all;


entity hi_res_pl_sampler_tb is
end entity;


architecture arc of hi_res_pl_sampler_tb is
    

    component hi_res_pl_sampler is 
    port(
        sys_clk_100MHz_p : in std_logic;   -- positive input of LVDS clock
        sys_clk_100MHz_n : in std_logic;   -- negative input of LVDS clock
        sys_rst          : in std_logic;   -- system reset input (active low)
        pulse_in_p       : in std_logic;   -- positive pulse input (LVDS)
        pulse_in_n       : in std_logic    -- negative pulse input (LVDS)
    );
    end component; 

    signal sys_clk_100MHz_p : std_logic:='0';
    signal sys_clk_100MHz_n : std_logic:='1';
    signal sys_rst          : std_logic:='0';
    signal pulse_in_p       : std_logic:='0';
    signal pulse_in_n       : std_logic:='1';

    
    constant C_100Mhz_PERIOD : time := 10 ns;
    constant C_HALF_100MHz_PERIOD : time := C_100Mhz_PERIOD/2;
    constant C_RESET_ACTIVE_TIME : time := 222.7 ns;
    constant C_INPUT_PULSE_WIDTH : time := 10 ns;
    constant C_PULSE_START_TIME : time := 875.366 ns; -- 873.723 ns; -- Literals with a decimal point rounded to the simulator's resolution.


    begin

        -- clock generation:
        process 
            begin
                wait for C_HALF_100MHZ_PERIOD;
                sys_clk_100MHz_p <= not sys_clk_100MHz_p;
                sys_clk_100MHz_n <= not sys_clk_100MHz_n;
        end process;        


        -- reset generation:
        process 
            begin
                wait for C_RESET_ACTIVE_TIME;
                sys_rst <= not sys_rst;
                wait; -- forever
        end process; 

        -- asynchronous pulse generation:
        process 
            begin
                wait for C_PULSE_START_TIME;
                pulse_in_p <= not pulse_in_p;
                pulse_in_n <= not pulse_in_n;
                wait for C_INPUT_PULSE_WIDTH;
                pulse_in_p <= not pulse_in_p;
                pulse_in_n <= not pulse_in_n;
                wait;  -- forever               
        end process;



        hi_res_pl_sampler_inst: hi_res_pl_sampler  
        port map(
            sys_clk_100MHz_p => sys_clk_100MHz_p,   -- positive input of LVDS clock
            sys_clk_100MHz_n => sys_clk_100MHz_n,   -- negative input of LVDS clock
            sys_rst          => sys_rst,            -- system reset input (active low)
            pulse_in_p       => pulse_in_p,         -- positive pulse input (LVDS)
            pulse_in_n       => pulse_in_n          -- negative pulse input (LVDS)
        );



end architecture;