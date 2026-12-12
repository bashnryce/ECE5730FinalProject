library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

use work.brick_types_pkg.all;

entity collision_tb is
end entity collision_tb;

architecture test of collision_tb is

    
    component collisions 
        port (
            clk_i                   : in  std_logic;                -- System clock.
            rst_i                   : in  std_logic;                -- Reset signal.
            update_i                : in  std_logic;
            ball_posx_i             : in  signed(10 downto 0);
            ball_posy_i             : in  signed(10 downto 0);
            ball_velx_i             : in  signed(4 downto 0);
            ball_vely_i             : in  signed(4 downto 0);
            paddle_posx_i           : in  signed(10 downto 0);
            paddle_posy_i           : in  signed(10 downto 0);
            brick_state_i           : in  brick_state_t;            -- Current brick state array. 
            brick_state_o           : out brick_state_t;            -- Updated brick state array.
            brick_valid             : out std_logic;
            ball_velx_o             : out signed(4 downto 0);       -- Updated ball velocity after rebounds.
            ball_vely_o             : out signed(4 downto 0); 
            ball_vel_valid_o        : out std_logic;
            ball_died_o             : out std_logic;                -- Indicates that the ball has been lost.
            ball_hit_wall_o         : out std_logic;                -- Indicates collision with a wall or ceiling.
            ball_hit_paddle_o       : out std_logic;                -- Indicates collision with the paddle.
            ball_hit_brick_o        : out std_logic                 -- Indicates collision with a brick.
        );

    end component collisions;

    constant CLK_PERIOD : time := 4 ns;

    signal clk_i                    :  std_logic := '1';                -- System clock;
    signal rst_i                    :  std_logic;                -- Reset signal;
    signal update_i                 :  std_logic;
    signal ball_posx_i              :  signed(10 downto 0) := to_signed(320, 11);
    signal ball_posy_i              :  signed(10 downto 0) := to_signed(400, 11);
    signal ball_velx_i              :  signed(4 downto 0)  := to_signed(0, 5);
    signal ball_vely_i              :  signed(4 downto 0)  := to_signed(-8, 5);
    signal paddle_posx_i            :  signed(10 downto 0);
    signal paddle_posy_i            :  signed(10 downto 0);
    signal brick_state_i            :  brick_state_t := INITIAL_BRICK_STATE;            -- Current brick;
    signal brick_state_o            :  brick_state_t := INITIAL_BRICK_STATE;            -- Updated brick;
    signal brick_valid              :  std_logic;
    signal ball_velx_o              :  signed(4 downto 0);
    signal ball_vely_o              :  signed(4 downto 0);
    signal ball_vel_valid_o         :  std_logic;
    signal ball_died_o              :  std_logic;               
    signal ball_hit_wall_o          :  std_logic;               
    signal ball_hit_paddle_o        :  std_logic;               
    signal ball_hit_brick_o         :  std_logic;              

begin

    UDT : collisions 
        port map (
            clk_i               => clk_i,
            rst_i               => rst_i,
            update_i            => update_i,
            ball_posx_i         => ball_posx_i,
            ball_posy_i         => ball_posy_i,
            ball_velx_i         => ball_velx_i,
            ball_vely_i         => ball_vely_i,
            paddle_posx_i       => paddle_posx_i,
            paddle_posy_i       => paddle_posy_i,
            brick_state_i       => brick_state_i,
            brick_state_o       => brick_state_o,
            brick_valid         => brick_valid,
            ball_velx_o         => ball_velx_o,
            ball_vely_o         => ball_vely_o,
            ball_vel_valid_o    => ball_vel_valid_o,
            ball_died_o         => ball_died_o,
            ball_hit_wall_o     => ball_hit_wall_o,
            ball_hit_paddle_o   => ball_hit_paddle_o,
            ball_hit_brick_o    => ball_hit_brick_o
        );

    clk_process : process begin
		clk_i <= not clk_i;
		wait for CLK_PERIOD / 2;
	end process;

    update_process : process begin --just for collisions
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

        wait for 5 * CLK_PERIOD;

        paddle_posx_i <= to_signed(300, 11);
        paddle_posy_i <= to_signed(464, 11);
        
        wait;
    end process;

    external_proc : process begin --roughly sim how other modules will behave
        
        wait for CLK_PERIOD;
        
        if ball_vel_valid_o = '1' then
            ball_velx_i <= ball_velx_o;
            ball_vely_i <= ball_vely_o;
        end if;
        if brick_valid = '1' then
            brick_state_i <= brick_state_o;
        end if;
    end process;

    pos_proc : process begin --update positions slower than collsions
        wait for 20 * CLK_PERIOD;
            ball_posx_i <= ball_posx_i + ball_velx_i;
            ball_posy_i <= ball_posy_i + ball_vely_i;
    end process;


end architecture test;