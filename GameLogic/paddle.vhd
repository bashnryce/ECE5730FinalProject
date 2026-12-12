------------------------------------------------------
-- USAGE:   
--          Make sure you instantiate a PLL and the ADC as seen in the PaddleTest folder. Exactly the same as my ADCLab. 
--          Put the 10MHz clock into adc_clk_i.
--          rst puts the paddle in the start position again
--          enable allows the paddle position to be updated
-- ASSUMPTION: 
--          This module outputs the posx as fast as the clk. Make sure the downstream consumers rate limit it so the image doesn't stutter.
-- NOTES:
--          Valid paddle positions are X: [0 - 599], Y = 464 =  480 - 5 - 10 - 1
------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity paddle is 
    port(
        clk_i       : in  std_logic;
        adc_clk_i   : in  std_logic;
        enable_i    : in  std_logic; -- simply enables the paddle to move or not
        rst_i       : in  std_logic; -- rst to starting pos
        posx_o      : out signed(10 downto 0);
        posy_o      : out signed(10 downto 0)
    );
end entity paddle;

architecture behavioral of paddle is

    component My_ADC
        port (
            clock_clk              : in  std_logic                     := 'X';             -- clk
            reset_sink_reset_n     : in  std_logic                     := 'X';             -- reset_n
            adc_pll_clock_clk      : in  std_logic                     := 'X';             -- clk
            adc_pll_locked_export  : in  std_logic                     := 'X';             -- export
            command_valid          : in  std_logic                     := 'X';             -- valid
            command_channel        : in  std_logic_vector(4 downto 0)  := (others => 'X'); -- channel
            command_startofpacket  : in  std_logic                     := 'X';             -- startofpacket
            command_endofpacket    : in  std_logic                     := 'X';             -- endofpacket
            command_ready          : out std_logic;                                        -- ready
            response_valid         : out std_logic;                                        -- valid
            response_channel       : out std_logic_vector(4 downto 0);                     -- channel
            response_data          : out std_logic_vector(11 downto 0);                    -- data
            response_startofpacket : out std_logic;                                        -- startofpacket
            response_endofpacket   : out std_logic                                         -- endofpacket
        );
	end component My_ADC;
	
	component ADC_PLL
		PORT
		(
			inclk0		: IN STD_LOGIC  := '0';
			c0			: OUT STD_LOGIC;
			locked		: OUT STD_LOGIC 
		);
	END component ADC_PLL;

    signal CONNECTED_TO_clock_clk               : std_logic; 
    signal CONNECTED_TO_reset_sink_reset_n      : std_logic;
    signal CONNECTED_TO_adc_pll_clock_clk       : std_logic;
    signal CONNECTED_TO_adc_pll_locked_export   : std_logic;
    signal CONNECTED_TO_command_valid           : std_logic := '1';
    signal CONNECTED_TO_command_channel         : std_logic_vector(4 downto 0);
    signal CONNECTED_TO_command_startofpacket   : std_logic;
    signal CONNECTED_TO_command_endofpacket     : std_logic;
    signal CONNECTED_TO_command_ready           : std_logic;
    signal CONNECTED_TO_response_valid          : std_logic;
    signal CONNECTED_TO_response_channel        : std_logic_vector(4 downto 0);
    signal CONNECTED_TO_response_data           : std_logic_vector(11 downto 0);
    signal CONNECTED_TO_response_startofpacket  : std_logic;
    signal CONNECTED_TO_response_endofpacket    : std_logic;

    signal response_holding : std_logic_vector(11 downto 0);
    signal shifted_ADC      : unsigned(9 downto 0);

    signal posx : signed(10 downto 0) := to_signed(299, 11);
    signal posy : signed(10 downto 0) := to_signed(464, 11);


begin

    clk_proc : process(clk_i)
    begin
        if rising_edge(clk_i) then

            if rst_i = '1' then
                --rst pos
                posx <= to_signed(299, 11); --640/2 - 20 -1
                posy <= to_signed(464, 11); --constant
            else 
                if enable_i = '1' then
                    -- convert ADC value to valid pixel posx
                    -- ADC value is 12 bits so [4095 - 0]  we need [599 - 0] 
                    -- so lets down shift ADC by 2 bits so [1023 - 0] then just take the lower bits. This avoids a hardware divider and will only have a small dead zone
                    shifted_ADC <= unsigned(response_holding(11 downto 2)); -- left shift by 2 aka divide by 4
                    if shifted_ADC > 599 then
                        posx <= to_signed(599, 11);
                    else
                        posx <= signed('0' & shifted_ADC);
                    end if;
                end if;
        
                if CONNECTED_TO_response_valid = '1' then
                    response_holding <= CONNECTED_TO_response_data;
                end if;

            end if; 
        end if;
    end process clk_proc; 

    posx_o <= posx;
    posy_o <= posy;



    u0 : My_ADC
        port map (
            clock_clk              => clk_i,                                        -- clock.clk
            reset_sink_reset_n     => not rst_i,                                        -- reset_sink.reset_n
            adc_pll_clock_clk      => CONNECTED_TO_adc_pll_clock_clk,               -- adc_pll_clock.clk
            adc_pll_locked_export  => CONNECTED_TO_adc_pll_locked_export,           -- adc_pll_locked.export
			command_valid          => CONNECTED_TO_command_valid,                   -- command.valid
			command_channel        => "00001",                                      -- .channel
			command_startofpacket  => CONNECTED_TO_command_startofpacket,           -- .startofpacket
			command_endofpacket    => CONNECTED_TO_command_endofpacket,             -- .endofpacket
			command_ready          => CONNECTED_TO_command_ready,                   -- .ready
			response_valid         => CONNECTED_TO_response_valid,                  -- response.valid
			response_channel       => CONNECTED_TO_response_channel,                -- .channel
			response_data          => CONNECTED_TO_response_data,                   -- .data
			response_startofpacket => CONNECTED_TO_response_startofpacket,          -- .startofpacket
			response_endofpacket   => CONNECTED_TO_response_endofpacket             -- .endofpacket
		);
		
    pll_1 : ADC_PLL
        port map (
            inclk0 => adc_clk_i,
            c0 => CONNECTED_TO_adc_pll_clock_clk,
            locked => CONNECTED_TO_adc_pll_locked_export
        );

end architecture behavioral;
