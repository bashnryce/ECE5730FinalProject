
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all; 

use work.brick_types_pkg.all;

entity collisions is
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

        --Outputs   
        --brick_state_o           : out brick_state_t;            -- Updated brick state array.
        --brick_valid             : out std_logic;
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

end entity collisions;

-- brick state INTERFACE
--Pulse clear_valid to remove the addressed half-brick
        -- clear_valid     : in  std_logic;
        -- clear_row       : in  natural range 0 to BRICK_ROWS - 1;
        -- clear_half_col  : in  natural range 0 to BRICK_HALF_COLUMNS - 1;

architecture behavioral of collisions is

    --signal next_ball_posx          : signed(10 downto 0);
    --signal next_ball_posy          : signed(10 downto 0);
    --signal hor_line                : signed(10 downto 0); --probably can be less but fine for now
    --signal vert_line               : signed(10 downto 0); --probably can be less but fine for now
    signal brick_state              : brick_state_t;
    signal pixel_count              : natural := 0;
    signal hitx                     : std_logic := '0';
    signal hity                     : std_logic := '0';
    signal update_req               : std_logic := '0';

begin

-- process(clk)
    mainProc : process(clk_i) 
        variable hor_line           : signed(10 downto 0) := (others => '0');
        variable vert_line          : signed(10 downto 0) := (others => '0');
        variable next_ball_posx     : signed(10 downto 0) := (others => '0');
        variable next_ball_posy     : signed(10 downto 0) := (others => '0');

    begin
        if rising_edge(clk_i) then
            if rst_i = '1' then
                hor_line        := (others => '0');
                vert_line       := (others => '0');
                pixel_count     <= 0;
                hitx            <= '0';
                hity            <= '0';
                update_req      <= '0';
                --next_ball_posx  <= (others => '0');
                --next_ball_posy  <= (others => '0');
            else
                -- default values 
                brick_clear_valid   <= '0';
                ball_died_o         <= '0';
                ball_hit_wall_o     <= '0';
                ball_hit_paddle_o   <= '0';
                ball_hit_brick_o    <= '0';
                --brick_valid         <= '0';
                ball_vel_valid_o    <= '0';
                ball_velx_o         <= ball_velx_i;
                ball_vely_o         <= ball_vely_i;

                pixel_count <= pixel_count + 1;
                if pixel_count = 13 then
                    pixel_count <= 1;
                end if;
                
                if update_i = '1' then
                    update_req <= '1'; --latch the update in and run an update cycle
                else
                    brick_state <= brick_state_i;
                end if;

                if update_req = '1' then
                    
                    -- run collision checks
                    next_ball_posx := ball_posx_i + ball_velx_i;
                    next_ball_posy := ball_posy_i + ball_vely_i;

                    -- pixel case statement on pixel count to set hor_line and vert_line
                    -- select pixel starting with top left and going clockwise
                    case pixel_count is
                        when 1 => --move x time step and check top left
                            hor_line  := shift_right((ball_posy_i), 3);
                            vert_line := shift_right(next_ball_posx, 3);
                        when 2 => --move x time step and check middle left
                            hor_line  := shift_right((ball_posy_i + 5), 3);
                            vert_line := shift_right(next_ball_posx, 3);
                        when 3 => --move x time step and check bottom left
                            hor_line  := shift_right((ball_posy_i + 9), 3);
                            vert_line := shift_right(next_ball_posx, 3);
                        when 4 => --move x time step and check top right
                            hor_line  := shift_right((ball_posy_i), 3);
                            vert_line := shift_right(next_ball_posx + 9, 3);
                        when 5 => --move x time step and check middle right
                            hor_line  := shift_right((ball_posy_i + 5), 3);
                            vert_line := shift_right(next_ball_posx + 9, 3);
                        when 6 => --move x time step and check bottom right
                            hor_line  := shift_right((ball_posy_i + 9), 3);
                            vert_line := shift_right(next_ball_posx + 9, 3);
                        when 7 => --move y time step and check top left
                            hor_line  := shift_right((next_ball_posy), 3);
                            vert_line := shift_right(next_ball_posx, 3);
                        when 8 => --move y time step and check top middle
                            hor_line  := shift_right((next_ball_posy), 3);
                            vert_line := shift_right(next_ball_posx + 5, 3);
                        when 9 => --move y time step and check top right
                            hor_line  := shift_right((next_ball_posy), 3);
                            vert_line := shift_right(next_ball_posx + 9, 3);
                        when 10 => --move y time step and check bottom left
                            hor_line  := shift_right((next_ball_posy + 9), 3);
                            vert_line := shift_right(next_ball_posx, 3);
                        when 11 => --move y time step and check bottom left
                            hor_line  := shift_right((next_ball_posy + 9), 3);
                            vert_line := shift_right(next_ball_posx + 5, 3);
                        when 12 => --move y time step and check bottom left
                            hor_line  := shift_right((next_ball_posy + 9), 3);
                            vert_line := shift_right(next_ball_posx + 9, 3);
                        when others =>
                            hor_line  := to_signed(100, 11); --out of bounds so no check happens
                            vert_line := to_signed(100, 11);
                    end case;
            
                    if hor_line >= 0 and hor_line <= 29 and vert_line >= 0 and vert_line <= 79 then --bound check

                        if brick_state(to_integer(hor_line))(to_integer(vert_line)) = '1' then --collision
                            
                            if pixel_count <= 6 then --x step first
                                hitx <= hitx or '1';
                            else
                                hity <= hity or '1';
                            end if;
                            
                            -- always clear the brick, as we can hit multiple in one round of checks 
                            brick_clear_row <= to_integer(hor_line);
                            brick_clear_half_col <= to_integer(vert_line);
                            brick_clear_valid <= '1';

                        end if;
                    end if;

                    --output velocity change and sound
                    if pixel_count = 13 then
                        if hitx = '1' or hity = '1' then
                            ball_hit_brick_o <= '1';

                            if hitx = '1' then -- default to x bounce first
                                ball_velx_o <= -ball_velx_i;
                                ball_vel_valid_o <= '1';
                            elsif hity = '1' then
                                ball_vely_o <= -ball_vely_i;
                                ball_vel_valid_o <= '1';
                            end if;
                        end if;
                        --reset and finish update cycle
                        hitx <= '0';
                        hity <= '0';
                        update_req <= '0';
                    end if;
            

                    -- wall collision
                    -- left wall or right wall
                    if next_ball_posx <= 0 or next_ball_posx >= 630 then
                        ball_velx_o <= -ball_velx_i;
                        ball_vel_valid_o <= '1';
                        ball_hit_wall_o <= '1';
                    end if;

                    -- roof collision
                    if next_ball_posy < 0 then
                        ball_vely_o <= -ball_vely_i;
                        ball_vel_valid_o <= '1';
                        ball_hit_wall_o <= '1';
                    end if;

                    -- floor collision
                    -- if hitting ground and not in paddle range
                    if next_ball_posy > 470 and not (next_ball_posx >= paddle_posx_i and next_ball_posx <= paddle_posx_i+40) then
                        ball_died_o <= '1'; --drives sound module and statemachine
                    end if;


                    --Now check paddle collisions. do this last so that it takes priority over walls
                    if (next_ball_posx+10) >= paddle_posx_i and next_ball_posx <= (paddle_posx_i + 40) then --we are within the paddles left and right bounds
                        if (next_ball_posy+10) >= 464 then -- if bottom of the ball is below the top of the paddle
                            
                            -- collision is happening
                            -- output sound command
                            ball_hit_paddle_o <= '1';
                            
                            -- paddle zone hit determines new velocity
                            if (next_ball_posx - paddle_posx_i) < 5 then
                                ball_velx_o <= to_signed(-7,5); 
                                ball_vely_o <= to_signed(-4,5); 
                                ball_vel_valid_o <= '1';
                            elsif (next_ball_posx - paddle_posx_i) < 15 then
                                ball_velx_o <= to_signed(-4,5); 
                                ball_vely_o <= to_signed(-7,5); 
                                ball_vel_valid_o <= '1';
                            elsif (next_ball_posx - paddle_posx_i) < 25 then
                                ball_velx_o <= to_signed(0,5); 
                                ball_vely_o <= to_signed(-8,5); 
                                ball_vel_valid_o <= '1';
                            elsif (next_ball_posx - paddle_posx_i) < 35 then
                                ball_velx_o <= to_signed(4,5); 
                                ball_vely_o <= to_signed(-7,5); 
                                ball_vel_valid_o <= '1';
                            elsif (next_ball_posx - paddle_posx_i) <= 40 then
                                ball_velx_o <= to_signed(7,5); 
                                ball_vely_o <= to_signed(-4,5); 
                                ball_vel_valid_o <= '1';
                            else 
                                ball_velx_o <= to_signed(0,5); 
                                ball_vely_o <= to_signed(-8,5); 
                            end if;
                                
                        end if;
                    end if;

                end if;  
             
            end if;
        end if;
    end process mainProc;

    --brick_state_o <= brick_state;

end architecture behavioral;