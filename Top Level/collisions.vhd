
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
        brick_state_o           : out brick_state_t;            -- Updated brick state array.
        brick_valid             : out std_logic;
        --brick_clear_valid       : out std_logic;
        --brick_clear_row         : out natural range 0 to BRICK_ROWS - 1;
        --brick_clear_half_col    : out natural range 0 to BRICK_HALF_COLUMNS - 1;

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

    signal next_ball_posx          : signed(10 downto 0);
    signal next_ball_posy          : signed(10 downto 0);
    --signal hor_line                : signed(10 downto 0); --probably can be less but fine for now
    --signal vert_line               : signed(10 downto 0); --probably can be less but fine for now
    signal brick_state             : brick_state_t;

begin

-- process(clk)
    mainProc : process(clk_i) 
        variable hor_line   : signed(10 downto 0) := (others => '0');
        variable vert_line  : signed(10 downto 0) := (others => '0');

    begin
        if rising_edge(clk_i) then
            if rst_i = '1' then
                hor_line        := (others => '0');
                vert_line       := (others => '0');
                --next_ball_posx  <= (others => '0');
                --next_ball_posy  <= (others => '0');
            else
                -- default values 
                --brick_clear_valid   <= '0';
                ball_died_o         <= '0';
                ball_hit_wall_o     <= '0';
                ball_hit_paddle_o   <= '0';
                ball_hit_brick_o    <= '0';
                brick_valid         <= '0';
                ball_vel_valid_o    <= '0';
                ball_velx_o         <= ball_velx_i;
                ball_vely_o         <= ball_vely_i;
                
                if update_i = '0' then -- constantly update the brick state until we get update flag then run collisions
                    brick_state         <= brick_state_i;
                else
                    

                    -- run collision checks
                    next_ball_posx <= ball_posx_i + ball_velx_i;
                    next_ball_posy <= ball_posy_i + ball_vely_i;

                    left_check: for offset in 0 to 9 loop

                        hor_line  := (ball_posy_i + offset) / 8;
                        vert_line := next_ball_posx / 8;

                        if hor_line >= 0 and hor_line <= 29 and vert_line >= 0 and vert_line <= 79 then --bound check

                            if brick_state(to_integer(hor_line))(to_integer(vert_line)) = '1' then --collision on left side
                                --invert x vel
                                ball_velx_o <= -ball_velx_i;
                                ball_vel_valid_o <= '1';
                                
                                --clear the brick 
                                brick_state(to_integer(hor_line))(to_integer(vert_line)) <= '0';
                                brick_valid <= '1';
                                -- clear attached half brick
                                if hor_line(0) = '0' then --even row else odd
                                    if vert_line(0) = '0' then -- even column else odd
                                        brick_state(to_integer(hor_line))(to_integer(vert_line)+1) <= '0';
                                    else 
                                        brick_state(to_integer(hor_line))(to_integer(vert_line)-1) <= '0';
                                    end if;

                                else --odd row 

                                    if vert_line(0) = '0' and vert_line /= 0 then -- even column and not the first column
                                        brick_state(to_integer(hor_line))(to_integer(vert_line)-1) <= '0';
                                    elsif vert_line(0) = '1' and vert_line /= 79 then -- odd column and not the last one
                                        brick_state(to_integer(hor_line))(to_integer(vert_line)+1) <= '0';
                                    end if;
                                end if;

                                --brick_clear_row <= to_integer(hor_line);
                                --brick_clear_half_col <= to_integer(vert_line);
                                --brick_clear_valid <= '1';

                                --output sound signal
                                ball_hit_brick_o <= '1';

                                --exit; --break the loop for now FUTURE FIX THIS LOOP COULD TOUCH MULTIPLE BRICKS AND NEED TO BREAK THEM
                            end if;
                        end if;
                        
                    end loop left_check;


                    right_check: for offset in 0 to 9 loop

                        hor_line  := (ball_posy_i + offset) / 8;
                        vert_line := (next_ball_posx + 10) / 8;

                        if hor_line >= 0 and hor_line <= 29 and vert_line >= 0 and vert_line <= 79 then --bound check

                            if brick_state(to_integer(hor_line))(to_integer(vert_line)) = '1' then --collision on left side
                                --invert x vel
                                ball_velx_o <= -ball_velx_i;
                                ball_vel_valid_o <= '1';
                                
                                --clear the brick 
                                brick_state(to_integer(hor_line))(to_integer(vert_line)) <= '0';
                                brick_valid <= '1';
                                -- clear attached half brick
                                if hor_line(0) = '0' then --even row else odd
                                    if vert_line(0) = '0' then -- even column else odd
                                        brick_state(to_integer(hor_line))(to_integer(vert_line)+1) <= '0';
                                    else 
                                        brick_state(to_integer(hor_line))(to_integer(vert_line)-1) <= '0';
                                    end if;

                                else --odd row 

                                    if vert_line(0) = '0' and vert_line /= 0 then -- even column and not the first column
                                        brick_state(to_integer(hor_line))(to_integer(vert_line)-1) <= '0';
                                    elsif vert_line(0) = '1' and vert_line /= 79 then -- odd column and not the last one
                                        brick_state(to_integer(hor_line))(to_integer(vert_line)+1) <= '0';
                                    end if;
                                end if;

                                -- brick_clear_row <= to_integer(hor_line);
                                -- brick_clear_half_col <= to_integer(vert_line);
                                -- brick_clear_valid <= '1';

                                --output sound signal
                                ball_hit_brick_o <= '1';

                                --exit; --break the loop for now FUTURE FIX THIS LOOP COULD TOUCH MULTIPLE BRICKS AND NEED TO BREAK THEM
                            end if;
                        end if;
                        
                    end loop right_check;

                    top_check: for offset in 0 to 9 loop

                        hor_line  := next_ball_posy / 8;
                        vert_line := (next_ball_posx + offset) / 8;

                        if hor_line >= 0 and hor_line <= 29 and vert_line >= 0 and vert_line <= 79 then --bound check

                            if brick_state(to_integer(hor_line))(to_integer(vert_line)) = '1' then --collision on left side
                                --invert x vel
                                ball_vely_o <= -ball_vely_i;
                                ball_vel_valid_o <= '1';
                                
                                --clear the brick 
                                brick_state(to_integer(hor_line))(to_integer(vert_line)) <= '0';
                                brick_valid <= '1';
                                -- clear attached half brick
                                if hor_line(0) = '0' then --even row else odd
                                    if vert_line(0) = '0' then -- even column else odd
                                        brick_state(to_integer(hor_line))(to_integer(vert_line)+1) <= '0';
                                    else 
                                        brick_state(to_integer(hor_line))(to_integer(vert_line)-1) <= '0';
                                    end if;

                                else --odd row 

                                    if vert_line(0) = '0' and vert_line /= 0 then -- even column and not the first column
                                        brick_state(to_integer(hor_line))(to_integer(vert_line)-1) <= '0';
                                    elsif vert_line(0) = '1' and vert_line /= 79 then -- odd column and not the last one
                                        brick_state(to_integer(hor_line))(to_integer(vert_line)+1) <= '0';
                                    end if;
                                end if;

                                -- brick_clear_row <= to_integer(hor_line);
                                -- brick_clear_half_col <= to_integer(vert_line);
                                -- brick_clear_valid <= '1';

                                --output sound signal
                                ball_hit_brick_o <= '1';

                                --exit; --break the loop for now FUTURE FIX THIS LOOP COULD TOUCH MULTIPLE BRICKS AND NEED TO BREAK THEM
                            end if;
                        end if;
                        
                    end loop top_check;

                    bottom_check: for offset in 0 to 9 loop

                        hor_line  := (next_ball_posy + 10) / 8;
                        vert_line := (next_ball_posx + offset) / 8;

                        if hor_line >= 0 and hor_line <= 29 and vert_line >= 0 and vert_line <= 79 then --bound check

                            if brick_state(to_integer(hor_line))(to_integer(vert_line)) = '1' then --collision on left side
                                --invert x vel
                                ball_vely_o <= -ball_vely_i;
                                ball_vel_valid_o <= '1';
                                
                                --clear the brick 
                                brick_state(to_integer(hor_line))(to_integer(vert_line)) <= '0';
                                brick_valid <= '1';
                                -- clear attached half brick
                                if hor_line(0) = '0' then --even row else odd
                                    if vert_line(0) = '0' then -- even column else odd
                                        brick_state(to_integer(hor_line))(to_integer(vert_line)+1) <= '0';
                                    else 
                                        brick_state(to_integer(hor_line))(to_integer(vert_line)-1) <= '0';
                                    end if;

                                else --odd row 

                                    if vert_line(0) = '0' and vert_line /= 0 then -- even column and not the first column
                                        brick_state(to_integer(hor_line))(to_integer(vert_line)-1) <= '0';
                                    elsif vert_line(0) = '1' and vert_line /= 79 then -- odd column and not the last one
                                        brick_state(to_integer(hor_line))(to_integer(vert_line)+1) <= '0';
                                    end if;
                                end if;

                                -- brick_clear_row <= to_integer(hor_line);
                                -- brick_clear_half_col <= to_integer(vert_line);
                                -- brick_clear_valid <= '1';

                                --output sound signal
                                ball_hit_brick_o <= '1';

                                --exit; --break the loop for now FUTURE FIX THIS LOOP COULD TOUCH MULTIPLE BRICKS AND NEED TO BREAK THEM
                            end if;
                        end if;
                        
                    end loop bottom_check;


                    --Now check paddle collisions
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

                    
                end if;
            end if;
        end if;
    end process mainProc;

    brick_state_o <= brick_state;

end architecture behavioral;