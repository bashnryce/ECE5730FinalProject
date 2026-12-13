
-- module GameTop(

-- 	//////////// CLOCK //////////
-- 	input 		          		ADC_CLK_10,
-- 	input 		          		MAX10_CLK1_50,
-- 	input 		          		MAX10_CLK2_50,
-- 	output		     [7:0]		HEX0,
-- 	output		     [7:0]		HEX1,
-- 	output		     [7:0]		HEX2,
-- 	output		     [7:0]		HEX3,
-- 	output		     [7:0]		HEX4,
-- 	output		     [7:0]		HEX5,
-- 	input 		     [1:0]		KEY,
-- 	output		     [9:0]		LEDR,
-- 	input 		     [9:0]		SW,
-- 	output		     [3:0]		VGA_B,
-- 	output		     [3:0]		VGA_G,
-- 	output		          		VGA_HS,
-- 	output		     [3:0]		VGA_R,
-- 	output		          		VGA_VS,
-- 	inout 		    [15:0]		ARDUINO_IO,
-- 	inout 		          		ARDUINO_RESET_N
-- );

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all; 

use work.brick_types_pkg.all;

entity GameTop is 
    port (

        ADC_CLK_10          : in std_logic;
        MAX10_CLK1_50       : in std_logic;
        MAX10_CLK2_50       : in std_logic;
        -- HEX0                : ;
        -- HEX1                : ;
        -- HEX2                : ;
        -- HEX3                : ;
        -- HEX4                : ;
        -- HEX5                : ;
        KEY                 : in std_logic_vector(1 downto 0);
        --LEDR                : ;
        --SW                  : ;
        VGA_B               : out std_logic_vector(3 downto 0);
        VGA_G               : out std_logic_vector(3 downto 0);
        VGA_HS              : out std_logic;
        VGA_R               : out std_logic_vector(3 downto 0);
        VGA_VS              : out std_logic;
        ARDUINO_IO          : inout std_logic_vector(15 downto 0)
        --ARDUINO_RESET_N     : 

    );


end entity GameTop;


architecture behavioral of GameTop is 

    component vga_renderer
        port (
            MAX10_CLK1_50 : in  std_logic;
            KEY           : in  std_logic_vector(1 downto 0);
            brick_state   : in  brick_state_t;
            ball_x        : in  natural range 0 to 639;
            ball_y        : in  natural range 0 to 479;
            paddle_x      : in  natural range 0 to 639;
            paddle_y      : in  natural range 0 to 479;
            VGA_B         : out std_logic_vector(3 downto 0);
            VGA_G         : out std_logic_vector(3 downto 0);
            VGA_HS        : out std_logic;
            VGA_R         : out std_logic_vector(3 downto 0);
            VGA_VS        : out std_logic
        );
    end component vga_renderer;


    component paddle 
        port(
            clk_i       : in  std_logic;
            adc_clk_i   : in  std_logic;
            enable_i    : in  std_logic; -- simply enables the paddle to move or not
            rst_i       : in  std_logic; -- rst to starting pos
            posx_o      : out signed(10 downto 0);
            posy_o      : out signed(10 downto 0)
        );
    end component paddle;

    signal paddle_posx : signed(10 downto 0);
    signal paddle_posy : signed(10 downto 0);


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

    signal ball_velx_i  : signed(4 downto 0) := (others => '0');
    signal ball_vely_i  : signed(4 downto 0) := (others => '0');
    signal ball_vel_valid_i : std_logic := '0';

    signal ball_velx_o  : signed(4 downto 0) := (others => '0');
    signal ball_vely_o  : signed(4 downto 0) := (others => '0');

    signal ball_posx_o  : signed(10 downto 0);
    signal ball_posy_o  : signed(10 downto 0);

    signal update_count : natural := 0;
    signal update_tick  : std_logic := '0';

    



    component brick_state
        port (
            clk             : in  std_logic;
            rst             : in  std_logic;
            brick_state_in  : in  brick_state_t;
            valid_state_in  : in  std_logic;
            clear_valid     : in  std_logic;
            clear_row       : in  natural range 0 to BRICK_ROWS - 1;
            clear_half_col  : in  natural range 0 to BRICK_HALF_COLUMNS - 1;
            brick_state_out : out brick_state_t
        );
    end component brick_state;

    signal brickROM_in : brick_state_t := INITIAL_BRICK_STATE;
    signal brickROM_valid_in : std_logic := '0';
    signal brickROM_out : brick_state_t := INITIAL_BRICK_STATE;


    component collisions 
        port (
            clk_i                   : in  std_logic;                -- System clock.
            rst_i                   : in  std_logic;                -- Reset signal.
            update_i                : in  std_logic;                -- this update needs to be run faster than the ball update so the velocity can be new in time
            ball_posx_i             : in  signed(10 downto 0);
            ball_posy_i             : in  signed(10 downto 0);
            ball_velx_i             : in  signed(4 downto 0);
            ball_vely_i             : in  signed(4 downto 0);
            paddle_posx_i           : in  signed(10 downto 0);
            paddle_posy_i           : in  signed(10 downto 0);
            brick_state_i           : in  brick_state_t;            -- Current brick state array. 
            brick_clear_valid       : out std_logic;
            brick_clear_row         : out natural range 0 to BRICK_ROWS - 1;
            brick_clear_half_col    : out natural range 0 to BRICK_HALF_COLUMNS - 1;
            ball_velx_o             : out signed(4 downto 0);       -- Updated ball velocity after rebounds.
            ball_vely_o             : out signed(4 downto 0); 
            ball_vel_valid_o        : out std_logic;
            ball_died_o             : out std_logic;                -- Indicates that the ball has been lost.
            ball_hit_wall_o         : out std_logic;                -- Indicates collision with a wall or ceiling.
            ball_hit_paddle_o       : out std_logic;                -- Indicates collision with the paddle.
            ball_hit_brick_o        : out std_logic                 -- Indicates collision with a brick.
        );

    end component collisions;

    signal brick_clear_valid        : std_logic := '0';
    signal brick_clear_row          : natural;
    signal brick_clear_half_col     : natural;

    signal update_count_collision : natural := 0;
    signal update_tick_collision  : std_logic := '0';

    --top level signals 
    signal lives        : natural := 5;

    signal ball_died            : std_logic := '0';
    signal ball_died_debounced  : std_logic := '0';
    signal ball_hit_wall        : std_logic := '0';
    signal ball_hit_paddle      : std_logic := '0';
    signal ball_hit_brick       : std_logic := '0';
    signal rst_ball             : std_logic := '0';
    signal enable_ball          : std_logic := '0';

    component debounce
        generic (
            Btn_period : natural := 5000-1
        );
        port (
            clk_i : in std_logic;
            rst_i : in std_logic;
            btn_i : in std_logic;
            btn_o : out std_logic
        );
    end component debounce;

    signal Key1debounced    : std_logic := '0';


    component sound_effects
        generic (
            CLOCK_HZ          : positive := 50000000;
            PADDLE_TONE_HZ    : positive := 1500;
            PADDLE_TONE_MS    : positive := 70;
            WALL_TONE_HZ      : positive := 1200;
            WALL_TONE_MS      : positive := 50;
            BRICK_TONE_HZ     : positive := 2000;
            BRICK_TONE_MS     : positive := 40;
            DEATH_TONE_1_HZ   : positive := 1000;
            DEATH_TONE_1_MS   : positive := 100;
            DEATH_TONE_2_HZ   : positive := 600;
            DEATH_TONE_2_MS   : positive := 200
        );
        port (
            clk             : in  std_logic;
            rst             : in  std_logic;
            ball_hit_paddle : in  std_logic;
            ball_hit_wall   : in  std_logic;
            ball_hit_brick  : in  std_logic;
            ball_died       : in  std_logic;
            buzzer_pwm      : out std_logic
        );
    end component sound_effects;

begin
    ARDUINO_IO(15 downto 1) <= (others => '0');

    update_tick_proc : process(MAX10_CLK1_50) begin
        if rising_edge(MAX10_CLK1_50) then 
            if KEY(0) = '0' then --reset
                update_count <= 0;
                update_count_collision <= 0;
                lives <= 5;
            else --active

                -- ball tick update
                update_tick <= '0';
                update_count <= update_count + 1;
                if update_count = 833_333 then
                    update_count <= 0;
                    update_tick <= '1';
                end if;

                --collision tick update
                update_tick_collision <= '0';
                update_count_collision <= update_count_collision + 1;
                if update_count_collision = 233_333 then --collsions update faster than the balls position so we get accurate velocity and avoid tunneling
                    update_count_collision <= 0;
                    update_tick_collision <= '1';
                end if;

                --if die loss life
                if ball_died_debounced = '1' then
                    if lives > 0 then
                        lives <= lives - 1;
                    end if;
                    rst_ball <= '1';
                    enable_ball <= '0';
                end if;

                if Key1debounced = '1' and (lives > 0) then --drop ball button
                    enable_ball <= '1';
                    rst_ball <= '0';
                end if;
            end if;
        end if;
    end process update_tick_proc;

    sound_handler : sound_effects
        port map (
            clk                 => MAX10_CLK1_50,
            rst                 => not KEY(0),
            ball_hit_paddle     => ball_hit_paddle,
            ball_hit_wall       => ball_hit_wall,
            ball_hit_brick      => ball_hit_brick,
            ball_died           => ball_died,
            buzzer_pwm          => ARDUINO_IO(0)

        );

    diedebounce : debounce
        generic map(
            Btn_period  => 50000-1
        )
        port map(
            clk_i       => MAX10_CLK1_50,
            rst_i       => not KEY(0),
            btn_i       => ball_died,
            btn_o       => ball_died_debounced
        );

    balldebounce : debounce
        generic map(
            Btn_period  => 5000-1
        )
        port map(
            clk_i       => MAX10_CLK1_50,
            rst_i       => not KEY(0),
            btn_i       => not KEY(1),
            btn_o       => Key1debounced
        );
    
    CollisionHandler : collisions
        port map (
            clk_i                   => MAX10_CLK1_50,
            rst_i                   => not KEY(0),
            update_i                => update_tick_collision,
            ball_posx_i             => ball_posx_o,
            ball_posy_i             => ball_posy_o,
            ball_velx_i             => ball_velx_o,
            ball_vely_i             => ball_vely_o,
            paddle_posx_i           => paddle_posx,
            paddle_posy_i           => paddle_posy,
            brick_state_i           => brickROM_out,
            brick_clear_valid       => brick_clear_valid,
            brick_clear_row         => brick_clear_row,
            brick_clear_half_col    => brick_clear_half_col,
            ball_velx_o             => ball_velx_i,
            ball_vely_o             => ball_vely_i,
            ball_vel_valid_o        => ball_vel_valid_i,
            ball_died_o             => ball_died,
            ball_hit_wall_o         => ball_hit_wall,
            ball_hit_paddle_o       => ball_hit_paddle,
            ball_hit_brick_o        => ball_hit_brick
        );
    
    BrickROM : brick_state
        port map(
            clk                 => MAX10_CLK1_50,
            rst                 => not KEY(0),
            brick_state_in      => brickROM_in,
            valid_state_in      => '0',
            clear_valid         => brick_clear_valid,
            clear_row           => brick_clear_row,
            clear_half_col      => brick_clear_half_col,
            brick_state_out     => brickROM_out
        );
    
    Ball1 : ball
        port map (
            clk_i           => MAX10_CLK1_50,
            update_i        => update_tick,
            enable_i        => enable_ball,
            rst_i           => rst_ball or (not KEY(0)),
            velx_i          => ball_velx_i,
            vely_i          => ball_vely_i,
            vel_valid_i     => ball_vel_valid_i,
            posx_o          => ball_posx_o,
            posy_o          => ball_posy_o,
            velx_o          => ball_velx_o,
            vely_o          => ball_vely_o
        );
    
    Paddle1 : paddle
        port map(
            clk_i       => MAX10_CLK1_50,
            adc_clk_i   => ADC_CLK_10,
            enable_i    => '1',
            rst_i       => not KEY(0),
            posx_o      => paddle_posx,
            posy_o      => paddle_posy
        );


    VGA_Rendering : vga_renderer 
        port map(
            MAX10_CLK1_50       => MAX10_CLK1_50,
            KEY                 => KEY,
            brick_state         => brickROM_out,
            ball_x              => to_integer(ball_posx_o),
            ball_y              => to_integer(ball_posy_o),
            paddle_x            => to_integer(paddle_posx),
            paddle_y            => to_integer(paddle_posy),
            VGA_B               =>VGA_B,
            VGA_G               =>VGA_G,
            VGA_HS              =>VGA_HS,
            VGA_R               =>VGA_R,
            VGA_VS              =>VGA_VS 
        );

end architecture behavioral;