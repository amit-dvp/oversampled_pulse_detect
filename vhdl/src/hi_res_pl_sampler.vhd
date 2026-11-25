-- Date: 11/11/26
-- Author : Amit S. 
-- Design description:
--
-- 
--        This design detects 10ns pulse with 2.5ns resolution using oversampling
--       


library ieee;
use ieee.std_logic_1164.all;

entity hi_res_pl_sampler is 
    port(
        sys_clk_100MHz_p : in std_logic;   -- positive input of LVDS clock
        sys_clk_100MHz_n : in std_logic;   -- negative input of LVDS clock
        sys_rst          : in std_logic;   -- system reset input (active low)
        pulse_in_p       : in std_logic;   -- positive pulse input (LVDS)
        pulse_in_n       : in std_logic    -- negative pulse input (LVDS)
    );
end entity;    


architecture rtl of hi_res_pl_sampler is


component buffers is
    port (
        sys_clk_100MHz_p : in std_logic;   -- positive input of LVDS clock
        sys_clk_100MHz_n : in std_logic;   -- negative input of LVDS clock
        sys_rst          : in std_logic;   -- system reset (active low)
        clk100           : out std_logic;  -- clock 100MHz 
        clk100_rst       : out std_logic;  -- reset syncronized to clk 100MHz
        clk100_ph90      : out std_logic;  -- clock 100Mhz with 90 degree phase
        clk200           : out std_logic;  -- clock 200MHz
        clk200_rst       : out std_logic   -- reset synchronized with clock 200Mhz
        
    );
end component;

component data_oversample is
    port(
        -- inputs
        din_p           : in std_logic;
        din_n           : in std_logic;
        clk100          : in std_logic;
        clk100_rst      : in std_logic;
        clk100_ph90     : in std_logic;
        clk200          : in std_logic;
        clk200_rst      : in std_logic;
        -- outputs
        time_cnt        : out std_logic_vector(63 downto 0);
        q1m             : out std_logic;
        q2m             : out std_logic;
        q3m             : out std_logic;
        q4m             : out std_logic;
        q4m_prev        : out std_logic;
        q1s             : out std_logic;
        q2s             : out std_logic;
        q3s             : out std_logic;
        q4s             : out std_logic;
        q4s_prev        : out std_logic

    );
end component;

component rising_edge_time_detect is
    port(
            clk100          : in std_logic;
            clk100_rst      : in std_logic;
            time_cnt        : in std_logic_vector(63 downto 0);
            q1m             : in std_logic;
            q2m             : in std_logic;
            q3m             : in std_logic;
            q4m             : in std_logic;
            q4m_prev        : in std_logic;
            q1s             : in std_logic;
            q2s             : in std_logic;
            q3s             : in std_logic;
            q4s             : in std_logic;
            q4s_prev        : in std_logic
        );
end component;



    signal clk100      : std_logic;
    signal clk100_rst  : std_logic;
    signal clk100_ph90 : std_logic;
    signal clk200      : std_logic;
    signal clk200_rst  : std_logic;
    signal time_cnt    : std_logic_vector(63 downto 0); 
    signal q1m         : std_logic;
    signal q2m         : std_logic;
    signal q3m         : std_logic; 
    signal q4m         : std_logic;
    signal q4m_prev    : std_logic;
    signal q1s         : std_logic; 
    signal q2s         : std_logic;
    signal q3s         : std_logic;
    signal q4s         : std_logic; 
    signal q4s_prev    : std_logic; 

begin

    buffers_inst: buffers 
    port map (
        -- inputs
        sys_clk_100MHz_p => sys_clk_100MHz_p,   -- positive input of LVDS clock
        sys_clk_100MHz_n => sys_clk_100MHz_n,   -- negative input of LVDS clock
        sys_rst          => sys_rst,            -- system reset (active low)        
        -- 
        clk100           => clk100,         -- clock 100MHz 
        clk100_rst       => clk100_rst,     -- reset syncronized to clk 100MHz
        clk100_ph90      => clk100_ph90,    -- clock 100Mhz with 90 degree phase
        clk200           => clk200,         -- clock 200MHz
        clk200_rst       => clk200_rst      -- reset synchronized with clock 200Mhz
        
    );
    
    data_oversample_inst: data_oversample 
        port map(
            -- inputs
            din_p           =>  pulse_in_p, 
            din_n           =>  pulse_in_n, 
            clk100          =>  clk100, 
            clk100_rst      =>  clk100_rst, 
            clk100_ph90     =>  clk100_ph90, 
            clk200          =>  clk200, 
            clk200_rst      =>  clk200_rst, 
            -- outputs=>  , 
            time_cnt        =>  time_cnt, 
            q1m             =>  q1m, 
            q2m             =>  q2m, 
            q3m             =>  q3m, 
            q4m             =>  q4m, 
            q4m_prev        =>  q4m_prev, 
            q1s             =>  q1s, 
            q2s             =>  q2s, 
            q3s             =>  q3s, 
            q4s             =>  q4s, 
            q4s_prev        =>  q4s_prev 

        );

rising_edge_time_detect_inst:  rising_edge_time_detect 
    port map(
            clk100        => clk100,   
            clk100_rst    => clk100_rst,   
            time_cnt      => time_cnt,   
            q1m           => q1m,   
            q2m           => q2m,   
            q3m           => q3m,   
            q4m           => q4m,   
            q4m_prev      => q4m_prev,   
            q1s           => q1s,   
            q2s           => q2s,   
            q3s           => q3s,   
            q4s           => q4s,   
            q4s_prev      => q4s_prev          
     );

end architecture;