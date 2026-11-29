-- Date: 11/11/26
-- Author : Amit S. 
-- Design description:
--
-- 
--        This design performs x4 oversampling of same data input copies
--        shifted by 45 degree. 
--        The same data input is passed to master ISERDES
--        while the shifted copy of it passed to slave ISERDES. 
--        A 45° phase shift between master and slave ISERDES data inputs
--        guarantees that at least one rising data edge will be 
--        sampled correctly by either the Master or Slave ISERDES. 
--        even if one of the sampling edges (Master or Slave ISERDES) 
--        occurs too close to a data transition and violates setup/hold 
--        timing, the other sampling edge will be sufficiently far 
--        from the transition to capture the data reliably.   
--


library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library unisim;
use unisim.vcomponents.all;


entity data_oversample is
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
end entity;


architecture arc of data_oversample is
    
    
    signal din                  : std_logic;
    signal din_b                : std_logic;
    signal rdy                  : std_logic;
    signal time_cnt_64bit_sig   : unsigned(63 downto 0);
    signal sig_cntvalueout1     : std_logic_vector(4 downto 0);
    signal sig_cntvalueout2     : std_logic_vector(4 downto 0);
    signal sig_d_master         : std_logic;
    signal sig_d_slave          : std_logic;
    signal sig_clk100_ph180     : std_logic; 
    signal sig_clk100_ph270     : std_logic;
    signal q4m_sig              : std_logic;
    signal q4s_sig              : std_logic;

    constant C_ALLONES64BIT     : unsigned(63 downto 0) := x"FFFFFFFFFFFFFFFF";
    constant C_ONE64BIT         : unsigned(63 downto 0) := x"0000000000000001";
    constant C_ALLZEROS64BIT    : unsigned(63 downto 0) := x"0000000000000000";
     

    begin



    IBUFDS_inst : IBUFDS_DIFF_OUT
    generic map (
        DIFF_TERM       => FALSE,   -- Differential Termination
        IBUF_LOW_PWR    => FALSE,    -- Low power (TRUE) vs. performance (FALSE) setting for referenced I/O standards
        IOSTANDARD      => "LVDS")
    port map (
        I   => din_p,   -- Diff_p buffer input (connect directly to top-level port)
        IB  => din_n,   -- Diff_n buffer input (connect directly to top-level port)
        O   => din,     -- -> master IDELAY IDATAIN
        OB  => din_b    -- -> slave IDELAY IDATAIN (inverted data !)
     );






    -- 10ns 64 bit counter:
    -- Start run after the reset is released.    
    -- 10e-9 * 2^64 = 51240956 hours = 2135039 days = 5849 years, 
    -- so this counter will not overflow al all !!!     
    time_cnt_64bit_proc: process (clk100, clk100_rst)  
    begin      
        if clk100_rst = '1' then
            time_cnt_64bit_sig <= C_ALLZEROS64BIT;
        elsif rising_edge(clk100) then
            if (time_cnt_64bit_sig = C_ALLONES64BIT) then
                time_cnt_64bit_sig <= C_ALLZEROS64BIT;
            else
                time_cnt_64bit_sig <= time_cnt_64bit_sig + C_ONE64BIT;                
            end if;
        end if;    
    end process;        


    time_cnt <= std_logic_vector(time_cnt_64bit_sig);


    -- IDELAYCTRL: IDELAYE2/ODELAYE2 Tap Delay Value Control
    IDELAYCTRL_inst : IDELAYCTRL
        port map (
            REFCLK =>   clk200,     -- 1-bit input: Reference clock input
            RST =>      clk200_rst, -- 1-bit input: Active high reset input
            RDY =>      rdy         -- 1-bit output: Ready output
        );

    
    -- Master's IDELAY with tap = 0 (0 degree) constant set
    -- In the fixed delay mode, the delay value is preset at configuration to the tap number 
    -- determined by the attribute IDELAY_VALUE. Once configured, this value cannot be 
    -- changed.
    IDELAYE2_inst_0 : IDELAYE2
    generic map (
        CINVCTRL_SEL            => "FALSE",             -- Enable dynamic clock inversion (FALSE, TRUE)
        DELAY_SRC               => "IDATAIN",           -- Delay input (IDATAIN, DATAIN)
        HIGH_PERFORMANCE_MODE   => "TRUE",              -- Reduced jitter ("TRUE"), Reduced power ("FALSE")
        IDELAY_TYPE             => "FIXED",             -- FIXED, VARIABLE, VAR_LOAD, VAR_LOAD_PIPE
        IDELAY_VALUE            => 0,                   -- Input delay tap setting (0-31)
        PIPE_SEL                => "FALSE",             -- Select pipelined mode, FALSE, TRUE
        REFCLK_FREQUENCY        => 200.0,               -- IDELAYCTRL clock input frequency in MHz (190.0-210.0, 290.0-310.0).
        SIGNAL_PATTERN          => "DATA"               -- DATA, CLOCK input signal
    )
    port map (
        CNTVALUEOUT => sig_cntvalueout1,-- 5-bit output: Counter value output
        DATAOUT     => sig_d_master,    -- 1-bit output: Delayed data output (passed to master ISERDES)
        C           => clk100,          -- 1-bit input: Clock input
        CE          => '0',             -- 1-bit input: Active high enable increment/decrement input
        INC         => '0',             -- 1-bit input: Increment / Decrement tap delay input
        LD          => '0',             -- 1-bit input: Load IDELAY_VALUE input
        CINVCTRL    => '0',             -- 1-bit input: Dynamic clock inversion input
        CNTVALUEIN  => "00000",         -- 5-bit input: Counter value input
        DATAIN      => '0',             -- 1-bit input: Internal delay data input
        IDATAIN     => din,             -- 1-bit input: Data input from the I/O
        LDPIPEEN    => '0',             -- 1-bit input: Enable PIPELINE register to load data input
        REGRST      => '0'              -- 1-bit input: Active-high reset tap-delay input. Only used in VAR_LOAD_PIPE mode
    );


    -- Slave's IDELAY with tap = 16 (45 degree) constant set
    -- In the fixed delay mode, the delay value is preset at configuration to the tap number 
    -- determined by the attribute IDELAY_VALUE. Once configured, this value cannot be 
    -- changed.
    IDELAYE2_inst_45 : IDELAYE2
    generic map (
        CINVCTRL_SEL            => "FALSE",             -- Enable dynamic clock inversion (FALSE, TRUE)
        DELAY_SRC               => "IDATAIN",           -- Delay input (IDATAIN, DATAIN)
        HIGH_PERFORMANCE_MODE   => "TRUE",              -- Reduced jitter ("TRUE"), Reduced power ("FALSE")
        IDELAY_TYPE             => "FIXED",             -- FIXED, VARIABLE, VAR_LOAD, VAR_LOAD_PIPE
        IDELAY_VALUE            => 16,                  -- Input delay tap setting (0-31)
        PIPE_SEL                => "FALSE",             -- Select pipelined mode, FALSE, TRUE
        REFCLK_FREQUENCY        => 200.0,               -- IDELAYCTRL clock input frequency in MHz (190.0-210.0, 290.0-310.0).
        SIGNAL_PATTERN          => "DATA"               -- DATA, CLOCK input signal
    )
    port map (
        CNTVALUEOUT => sig_cntvalueout2,-- 5-bit output: Counter value output
        DATAOUT     => sig_d_slave,     -- 1-bit output: Delayed data output (passed to slave ISERDES)
        C           => clk100,          -- 1-bit input: Clock input
        CE          => '0',             -- 1-bit input: Active high enable increment/decrement input
        INC         => '0',             -- 1-bit input: Increment / Decrement tap delay input
        LD          => '0',             -- 1-bit input: Load IDELAY_VALUE input
        CINVCTRL    => '0',             -- 1-bit input: Dynamic clock inversion input
        CNTVALUEIN  => "00000",         -- 5-bit input: Counter value input
        DATAIN      => '0',             -- 1-bit input: Internal delay data input
        IDATAIN     => din_b,           -- 1-bit input: Data input from the I/O
        LDPIPEEN    => '0',             -- 1-bit input: Enable PIPELINE register to load data input
        REGRST      => '0'              -- 1-bit input: Active-high reset tap-delay input. Only used in VAR_LOAD_PIPE mode
    );

    sig_clk100_ph180 <= not clk100;
    sig_clk100_ph270 <= not clk100_ph90;

    -- Master ISERDES : 
    ISERDESE2_master_inst : ISERDESE2
    generic map (
       DATA_RATE        => "DDR",           -- DDR, SDR
       DATA_WIDTH       => 4,               -- Parallel data width (2-8,10,14)
       DYN_CLKDIV_INV_EN => "FALSE",        -- Enable DYNCLKDIVINVSEL inversion (FALSE, TRUE)
       DYN_CLK_INV_EN   => "FALSE",         -- Enable DYNCLKINVSEL inversion (FALSE, TRUE)
       -- INIT_Q1 - INIT_Q4: Initial value on the Q outputs (0/1)
       INIT_Q1          => '0',
       INIT_Q2          => '0',
       INIT_Q3          => '0',
       INIT_Q4          => '0',
       INTERFACE_TYPE   => "OVERSAMPLE",   -- MEMORY, MEMORY_DDR3, MEMORY_QDR, NETWORKING, OVERSAMPLE
       IOBDELAY         => "BOTH",         -- NONE, BOTH, IBUF, IFD, (Determine input type: DDLY) 
       NUM_CE           => 1,              -- Number of clock enables (1,2)
       OFB_USED         => "FALSE",        -- Select OFB path (FALSE, TRUE)
       SERDES_MODE      => "MASTER",       -- MASTER, SLAVE
       -- SRVAL_Q1 - SRVAL_Q4: Q output values when RST is used (0/1)
       SRVAL_Q1         => '0',
       SRVAL_Q2         => '0',
       SRVAL_Q3         => '0',
       SRVAL_Q4         => '0'
    )
    port map (
        -- inputs: 
        BITSLIP => '0',              -- 1-bit input: The BITSLIP pin performs a Bitslip operation synchronous to
                                     -- CLKDIV when asserted (active High). Subsequently, the data seen on the
                                     -- Q1 to Q8 output ports will shift, as in a barrel-shifter operation, one
                                     -- position every time Bitslip is invoked (DDR operation is different from
                                     -- SDR).
       -- CE1, CE2: 1-bit (each) input: Data register clock enable inputs
       CE1      => '1',
       CE2      => '0',
       CLKDIVP  => '0',              -- 1-bit input: Only supported via the MIG tool. All other modes connect to ground.
       -- Clocks: 1-bit (each) input: ISERDESE2 clock input ports
       CLK      => clk100,           -- 1-bit input: High-speed clock
       CLKB     => sig_clk100_ph180, -- 1-bit input: High-speed secondary clock
       CLKDIV   => '0',              -- 1-bit input: Divided clock
       OCLK     => clk100_ph90,      -- 1-bit input: High speed output clock used when INTERFACE_TYPE="MEMORY"
       OCLKB    => sig_clk100_ph270, -- 1-bit input: High speed negative edge output clock

       -- Dynamic Clock Inversions: 1-bit (each) input: Dynamic clock inversion pins to switch clock polarity
       --  This operation can only be supported in MEMORY_QDR and MEMORY_DDR3 mode.
       DYNCLKDIVSEL => '0',         -- 1-bit input: Dynamic CLKDIV inversion
       DYNCLKSEL    => '0',         -- 1-bit input: Dynamic CLK/CLKB inversion
       -- Input Data: 1-bit (each) input: ISERDESE2 data input ports
       D            => '0',         -- 1-bit input: Data input
       DDLY         => sig_d_master,-- 1-bit input: Serial data from IDELAYE2
       OFB          => '0',         -- 1-bit input: Data feedback from OSERDESE2
       RST          => clk100_rst,  -- 1-bit input: Active high asynchronous reset
       -- SHIFTIN1, SHIFTIN2: 1-bit (each) input: Data width expansion input ports
       SHIFTIN1     => '0',
       SHIFTIN2     => '0',
       O            => open,        -- 1-bit output: Combinatorial output
       -- Q1 - Q8: 1-bit (each) output: Registered data outputs
       Q1           => q1m,
       Q2           => q2m,
       Q3           => q3m,
       Q4           => q4m_sig,
       Q5           => open,
       Q6           => open,
       Q7           => open,
       Q8           => open,
       -- SHIFTOUT1, SHIFTOUT2: 1-bit (each) output: Data width expansion output ports
       SHIFTOUT1    => open,
       SHIFTOUT2    => open
    );

    q4m <= q4m_sig;

    -- sampling q4m to get q4m_prev
    q4m_ff: process(clk100, clk100_rst)
    begin
        if clk100_rst = '1' then
            q4m_prev <= '0';
        elsif rising_edge(clk100) then
            q4m_prev <= q4m_sig;
        end if;    

    end process;      


    -- Slave ISERDES : 
    ISERDESE2_slave_inst : ISERDESE2
    generic map (
       DATA_RATE        => "DDR",           -- DDR, SDR
       DATA_WIDTH       => 4,               -- Parallel data width (2-8,10,14)
       DYN_CLKDIV_INV_EN => "FALSE",        -- Enable DYNCLKDIVINVSEL inversion (FALSE, TRUE)
       DYN_CLK_INV_EN   => "FALSE",         -- Enable DYNCLKINVSEL inversion (FALSE, TRUE)
       -- INIT_Q1 - INIT_Q4: Initial value on the Q outputs (0/1)
       INIT_Q1          => '0',
       INIT_Q2          => '0',
       INIT_Q3          => '0',
       INIT_Q4          => '0',
       INTERFACE_TYPE   => "OVERSAMPLE",   -- MEMORY, MEMORY_DDR3, MEMORY_QDR, NETWORKING, OVERSAMPLE
       IOBDELAY         => "BOTH",         -- NONE, BOTH, IBUF, IFD, (Determine input type: DDLY) 
       NUM_CE           => 1,              -- Number of clock enables (1,2)
       OFB_USED         => "FALSE",        -- Select OFB path (FALSE, TRUE)
       SERDES_MODE      => "SLAVE",       -- MASTER, SLAVE
       -- SRVAL_Q1 - SRVAL_Q4: Q output values when RST is used (0/1)
       SRVAL_Q1         => '0',
       SRVAL_Q2         => '0',
       SRVAL_Q3         => '0',
       SRVAL_Q4         => '0'
    )
    port map (
        -- inputs: 
        BITSLIP => '0',              -- 1-bit input: The BITSLIP pin performs a Bitslip operation synchronous to
                                     -- CLKDIV when asserted (active High). Subsequently, the data seen on the
                                     -- Q1 to Q8 output ports will shift, as in a barrel-shifter operation, one
                                     -- position every time Bitslip is invoked (DDR operation is different from
                                     -- SDR).
       -- CE1, CE2: 1-bit (each) input: Data register clock enable inputs
       CE1      => '1',
       CE2      => '0',
       CLKDIVP  => '0',              -- 1-bit input: Only supported via the MIG tool. All other modes connect to ground.
       -- Clocks: 1-bit (each) input: ISERDESE2 clock input ports
       CLK      => clk100,           -- 1-bit input: High-speed clock
       CLKB     => sig_clk100_ph180, -- 1-bit input: High-speed secondary clock
       CLKDIV   => '0',              -- 1-bit input: Divided clock
       OCLK     => clk100_ph90,      -- 1-bit input: High speed output clock used when INTERFACE_TYPE="MEMORY"
       OCLKB    => sig_clk100_ph270, -- 1-bit input: High speed negative edge output clock

       -- Dynamic Clock Inversions: 1-bit (each) input: Dynamic clock inversion pins to switch clock polarity
       --  This operation can only be supported in MEMORY_QDR and MEMORY_DDR3 mode.
       DYNCLKDIVSEL => '0',         -- 1-bit input: Dynamic CLKDIV inversion
       DYNCLKSEL    => '0',         -- 1-bit input: Dynamic CLK/CLKB inversion
       -- Input Data: 1-bit (each) input: ISERDESE2 data input ports
       D            => '0',         -- 1-bit input: Data input
       DDLY         => sig_d_slave, -- 1-bit input: Serial data from IDELAYE2
       OFB          => '0',         -- 1-bit input: Data feedback from OSERDESE2
       RST          => clk100_rst,  -- 1-bit input: Active high asynchronous reset
       -- SHIFTIN1, SHIFTIN2: 1-bit (each) input: Data width expansion input ports
       SHIFTIN1     => '0',
       SHIFTIN2     => '0',
       O            => open,        -- 1-bit output: Combinatorial output
       -- Q1 - Q8: 1-bit (each) output: Registered data outputs
       Q1           => q1s,
       Q2           => q2s,
       Q3           => q3s,
       Q4           => q4s_sig,
       Q5           => open,
       Q6           => open,
       Q7           => open,
       Q8           => open,
       -- SHIFTOUT1, SHIFTOUT2: 1-bit (each) output: Data width expansion output ports
       SHIFTOUT1    => open,
       SHIFTOUT2    => open

    );


    q4s <= q4s_sig;

    -- sampling q4m to get q4m_prev
   q4s_ff: process(clk100, clk100_rst)
    begin
        if clk100_rst = '1' then
            q4s_prev <= '0';
        elsif rising_edge(clk100) then
            q4s_prev <= q4s_sig;
        end if;    

    end process;    



end arc;