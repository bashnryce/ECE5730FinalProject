library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity ball_tb is
end entity ball_tb;

architecture test of ball_tb is

component ball
    port (
        clk_i       : in  std_logic;
        update_i    : in  std_logic; --used to request a new update (runs at 60Hz)
        enable_i    : in  std_logic;
        rst_i       : in  std_logic;
        velx_i      : in  signed(4 downto 0);
        vely_i      : in  signed(4 downto 0);
        vel_valid_i : in  std_logic;
        posx_o      : out signed(10 downto 0);
        posy_o      : out signed(10 downto 0);
        velx_o      : out signed(4 downto 0);
        vely_o      : out signed(4 downto 0)
    );
end component ball;

    constant CLK_PERIOD : time := 4 ns;

    signal clk_i       :  std_logic := '0';
    signal update_i    :  std_logic := '0'; 
    signal enable_i    :  std_logic := '1';
    signal rst_i       :  std_logic := '0';
    signal velx_i      :  signed(4 downto 0) := (others => '0');
    signal vely_i      :  signed(4 downto 0) := (others => '0');
    signal vel_valid_i :  std_logic := '0';
    signal posx_o      :  signed(10 downto 0) := (others => '0');
    signal posy_o      :  signed(10 downto 0) := (others => '0');
    signal velx_o      :  signed(4 downto 0) := (others => '0');
    signal vely_o      :  signed(4 downto 0) := (others => '0');

begin

    UDT : ball 
        port map(
            clk_i       => clk_i,
            update_i    => update_i,
            enable_i    => enable_i,
            rst_i       => rst_i,
            velx_i      => velx_i,
            vely_i      => vely_i,
            vel_valid_i => vel_valid_i,
            posx_o      => posx_o,
            posy_o      => posy_o,
            velx_o      => velx_o,
            vely_o      => vely_o
        );


    clk_process : process begin
		clk_i <= not clk_i;
		wait for CLK_PERIOD / 2;
	end process;

    update_process : process begin
		update_i <= '1';
		wait for CLK_PERIOD;
        update_i <= '0';
		wait for CLK_PERIOD * 10;
	end process;

    stim_process : process begin
        wait for 5 * CLK_PERIOD;
        rst_i <= '1';
        wait for 5 * CLK_PERIOD;
        rst_i <= '0';

        wait for 100 * CLK_PERIOD;
        velx_i <= to_signed(-4, 5);
        vely_i <= to_signed(-7, 5);
        vel_valid_i <= '1';
        wait for 2 * CLK_PERIOD;
        vel_valid_i <= '0';

        wait;
    end process;



end architecture test;