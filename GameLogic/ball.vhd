------------------------------------------------------
-- USAGE:   
--          to input a new velocity command set the values and strobe vel_valid_i
--          rst - sets the ball back to starting position and velocity
--          enable - allows the ball to update or not
--          update - the game tick strobe, assuming here that it is just one clk tick
-- ASSUMPTION: 
--          update input is the game tick which is only high for one clock tick, goes high for one clk at 60Hz
--
--
--
------------------------------------------------------


library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity ball is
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
end entity ball;

architecture behavioral of ball is

    signal posx : signed(10 downto 0);
    signal posy : signed(10 downto 0);
    signal velx : signed(4 downto 0);
    signal vely : signed(4 downto 0);

begin

    clk_proc : process(clk_i) 
    begin
        if rising_edge(clk_i) then
            if rst_i = '1' then
                posx   <= to_signed(314, 11); --640/2 -5 -1 because middle of screen then sub half width and then adjust with -1 for 0-indexing
                posy   <= to_signed(234, 11);

                velx   <= to_signed(0, 5);
                vely   <= to_signed(-8, 5);
                velx_o <= to_signed(0, 5);
                vely_o <= to_signed(-8, 5);
            else 
                
                if vel_valid_i = '1' then
                    velx <= velx_i;
                    vely <= vely_i;
                end if;

                if enable_i = '1' and update_i = '1' then --if we have a game tick and the ball is enabled
                    posx <= posx + velx;
                    posy <= posy + vely;

                    velx_o <= velx;
                    vely_o <= vely;
                end if;
                
            end if;

        end if;

    end process clk_proc;

    --update pos output to match internal signal
    posx_o <= posx;
    posy_o <= posy;
    
end architecture behavioral;