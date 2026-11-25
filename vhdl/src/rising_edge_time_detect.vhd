-- Date: 11/11/26
-- Author : Amit S. 
-- Design description:
--
-- 
--        This design calculates the time of pulse rising edge
--        with 2.5ns resolution based on inputs from
--        data oversample block.
--        Note: this measurement has about 600 ps error inserted by 
--              master and slave IDELAY blocks.  
--        At the first stage the block detects master or slave 
--        data rising edge between following boundaries:
--         1. between 270 degree in previous clk period and 0 degree in current clk period
--         2. between 0 degree and 90 degree in current clk period
--         3. between 90 degree and 180 degree in current clk period
--         4. between 180 degree and 270 degree in current clk period
--       
--        At the second stage the most early detection will be choosen.
--           
--
--
--


library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;


entity rising_edge_time_detect is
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
            q4s_prev        : in std_logic;
            -- outputs
            pulse_time_en_pl : out std_logic;
            pulse_time       : out std_logic_vector(63 downto 0);
            sub_period_time  : out std_logic_vector(1 downto 0)
        );
end entity;


architecture arc of rising_edge_time_detect is

        signal rise_0_90    : std_logic;
        signal rise_90_180  : std_logic;
        signal rise_180_270 : std_logic;
        signal rise_270_0   : std_logic;
        signal q1m_f        : std_logic;
        signal q1m_ff       : std_logic;
        signal q2m_f        : std_logic;
        signal q2m_ff       : std_logic;
        signal q3m_f        : std_logic;
        signal q3m_ff       : std_logic;
        signal q4m_f        : std_logic;
        signal q4m_ff       : std_logic;
        signal q4m_prev_f   : std_logic;    
        signal q4m_prev_ff  : std_logic;
        signal q1s_f        : std_logic;
        signal q1s_ff       : std_logic;
        signal q2s_f        : std_logic;
        signal q2s_ff       : std_logic;
        signal q3s_f        : std_logic;
        signal q3s_ff       : std_logic;
        signal q4s_f        : std_logic;
        signal q4s_ff       : std_logic;
        signal q4s_prev_f   : std_logic;
        signal q4s_prev_ff  : std_logic;
        signal sig_pulse_time           : unsigned(63 downto 0);
        constant C_DELAY_FOR_270_0      : unsigned(63 downto 0):=x"0000000000000006";
        constant C_DELAY_FOR_NON_270_0  : unsigned(63 downto 0):=x"0000000000000005";
        constant C_EVENT_270_0          : std_logic_vector(1 downto 0) := "00";
        constant C_EVENT_0_90           : std_logic_vector(1 downto 0) := "01";
        constant C_EVENT_90_180         : std_logic_vector(1 downto 0) := "10";
        constant C_EVENT_180_270        : std_logic_vector(1 downto 0) := "11";  

    begin

        -- sample inputs form ISERDES twice to prevent metastability 
        -- propagation to internal logic:
        process(clk100,clk100_rst)    
            begin
              if clk100_rst = '1' then

                q1m_f       <= '0';
                q1m_ff      <= '0';
                q2m_f       <= '0';
                q2m_ff      <= '0';
                q3m_f       <= '0';
                q3m_ff      <= '0';
                q4m_f       <= '0';
                q4m_ff      <= '0';
                q4m_prev_f  <= '0';
                q4m_prev_ff <= '0';
                q1s_f       <= '0';
                q1s_ff      <= '0';
                q2s_f       <= '0';
                q2s_ff      <= '0';
                q3s_f       <= '0';
                q3s_ff      <= '0';
                q4s_f       <= '0';
                q4s_ff      <= '0';
                q4s_prev_f  <= '0';
                q4s_prev_ff <= '0';
              
              elsif rising_edge(clk100) then        
            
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
                q1s_f       <= q1s;
                q1s_ff      <= q1s_f;
                q2s_f       <= q2s;
                q2s_ff      <= q2s_f;
                q3s_f       <= q3s;
                q3s_ff      <= q3s_f;
                q4s_f       <= q4s;
                q4s_ff      <= q4s_f;
                q4s_prev_f  <= q4s_prev;
                q4s_prev_ff <= q4s_prev_f;

              end if;        

        end process;    



        -- Priority detection of the rising edge, based on the order
        -- in which the edges appear:
        --         1st priority:   between CLK270 and CLK0
        --         2nd priority:   between CLK0 and CLK90
        --         3rd priority:   between CLK90 and CLK180
        --         4th priority:   between CLK180 and CLK270
        --
        -- Only the highest-priority detection registers the rising-edge time.
        -- If a higher-priority detection occurs in the same clock period,
        -- all lower-priority detections are ignored.
          
        process (clk100, clk100_rst)
            begin
                if clk100_rst = '1' then
                    rise_270_0      <= '0';
                    rise_0_90       <= '0';
                    rise_90_180     <= '0';
                    rise_180_270    <= '0';
                elsif rising_edge(clk100) then
                    -- detect rising edge between CLK270 and CLK0
                    -- CLK period delay added in q4m_prev calculation, i.e. if it is detected, 
                    -- the actual event occured during previous clk period !!!
                    if ((q4m_prev_ff = '0' and q1m_ff = '1') or                 
                        (q4s_prev_ff = '0' and q1s_ff = '1')) then
                        rise_270_0 <= '1';
                    -- detect rising edge between CLK0 and CLK90:
                    elsif ((q1m_ff = '0' and q3m_ff = '1') or                 
                        (q1s_ff = '0' and q3s_ff = '1')) then
                        rise_0_90 <= '1';
                    -- detect rising edge between CLK90 and CLK180:
                    elsif ((q3m_ff = '0' and q2m_ff = '1') or                 
                        (q3s_ff = '0' and q2s_ff = '1')) then
                        rise_90_180 <= '1';
                    -- detect rising edge between CLK180 and CLK270:
                    elsif ((q2m_ff = '0' and q4m_ff = '1') or                 
                        (q2s_ff = '0' and q4s_ff = '1')) then
                        rise_180_270 <= '1';
                    else              
                        rise_270_0  <= '0';
                        rise_0_90   <= '0';
                        rise_90_180 <= '0';
                        rise_180_270 <= '0';
                    end if;
                
                end if;    
        end process;        


        -- pulse time calculation
        process (clk100, clk100_rst)
            begin
                if clk100_rst = '1' then
                    sig_pulse_time <= (others=>'0');
                    pulse_time_en_pl <= '0';
                    sub_period_time <= "00";
                elsif rising_edge(clk100) then
                    if rise_270_0 = '1' then
                        sig_pulse_time <= unsigned(time_cnt) - C_DELAY_FOR_270_0;
                        pulse_time_en_pl <= '1';
                        sub_period_time <= C_EVENT_270_0;
                    elsif (rise_0_90 = '1') or (rise_90_180 = '1') or (rise_180_270 = '1') then
                        sig_pulse_time <= unsigned(time_cnt) - C_DELAY_FOR_NON_270_0;
                        pulse_time_en_pl <= '1';
                        if rise_0_90 = '1' then
                            sub_period_time <= C_EVENT_0_90;
                        end if;
                        if rise_90_180 = '1' then
                            sub_period_time <= C_EVENT_90_180;
                        end if;
                        if rise_180_270 = '1' then
                            sub_period_time <= C_EVENT_180_270;
                        end if;                                                

                    else
                        sig_pulse_time <= (others=>'0'); 
                        pulse_time_en_pl <= '0';
                        sub_period_time <= "00";
                    end if;    
   
                end if;    
        end process;

        pulse_time <= std_logic_vector(sig_pulse_time);

end architecture;    
    


 