
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all; 

use work.brick_types_pkg.all;

entity collisions is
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

        --Outputs   
        --brick_state_o           : out brick_state_t;            -- Updated brick state array.
        brick_clear_valid       : out std_logic;
        brick_clear_row         : out natural range 0 to BRICK_ROWS - 1;
        brick_clear_half_col    : out natural range 0 to BRICK_HALF_COLUMNS - 1;

        ball_velx_o             : out signed(4 downto 0);       -- Updated ball velocity after rebounds.
        ball_vely_o             : out signed(4 downto 0); 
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
    signal hor_line                : signed(10 downto 0); --probably can be less but fine for now
    signal vert_line               : signed(10 downto 0); --probably can be less but fine for now
begin

-- process(clk)
    mainProc : process(clk_i) begin
        if rising_edge(clk_i) then
            if rst_i = '1' then
                --idk clear signals
            else
                -- default values 
                brick_clear_valid   <= '0';
                ball_died_o         <= '0';
                ball_hit_wall_o     <= '0';
                ball_hit_paddle_o   <= '0';
                ball_hit_brick_o    <= '0';

                -- run collision checks
                next_ball_posx <= ball_posx_i + ball_velx_i;
                next_ball_posy <= ball_posy_i + ball_vely_i;

                left_check: for pixel in ball_posy_i to ball_posy_i + 10 loop

                    hor_line  <= pixel mod 8;
                    vert_line <= next_ball_posx mod 8;

                    if brick_state_i(hor_line)(vert_line) = '1' then --collision on left side
                        --invert x vel
                        ball_velx_o <= -ball_velx_i;
                        
                        --clear the brick NEED TO DECIDE IF WE DO THE OTHER HALF BRICK HERE FOR IN BRICKSTATE.VHD MY VOTE IS OVER THERE
                        brick_clear_row <= to_integer(hor_line);
                        brick_clear_half_col <= to_integer(vert_line);
                        brick_clear_valid <= '1';

                        --output sound signal
                        ball_hit_brick_o <= '1';

                        exit; --break the loop for now FUTURE FIX THIS LOOP COULD TOUCH MULTIPLE BRICKS AND NEED TO BREAK THEM
                    end if;
                    
                end loop left_check;

            end if;
        end if;
    end process mainProc;

--   if risingedge(clk) then
--     next_x = ball posx + velx
   
    
--     -- check left and right for x collisions
--     for pixel in posy to posy + 10 -- check the left line of the ball starting at top left and going down the side for the current y level with x time step
     
--       --if pixel is ontop of a brick pixel remove the brick and reflect x and break
--       horline = pixel mod 8 -- gives you the horizontal row you should be in
--       vertline = nextx mod 8 
--       if brick_state(horline,vertline) = '1' then
--         velx <= -velx
--         brick_state(horline,vertline) <= '0';
--         brick_sound_out <= '1'
--         break loop;
--       end if;
--     end loop;

--     -- do this for the  right line of the ball, just do the same but with next_x+10 

--     -- now enact the y time step and check the top and bottom (this is additive on the x time step)
--      next_y = ball posy + vely
--     -- top line check
--     for x_pixel in next_x to next_x +10 
--       horline = next_y mod 8
--       vertline = pixel mod 8
--       if brick_state(horline,vertline) = '1' then
--       vely <= -vely
--       brick_state(horline, vertline) <= '0'
--       brick_sound_out <= '1'
--       break
--     end loop;

--     -- do the same for the bottom line 

--     --Now check paddle collisions 
--     if next_x >= paddle posx and next_x <= paddleposx + 40 then -- check left bound and right bound 
--       if next_y <= top of paddle (~460) then
--         -- collision occurs now check where
--         ball_hit_paddle_sound <= '1';
--         x_diff = next_x - paddlex;
--         case x_diff
--           when x_diff < 5 
--             velocity = -7,4
--           when x_diff < 15
--             velocity = -4,7
--           ...
--         end case
--       end if;
--     end if;

--     --Now check wall and roof collisions 
--     --left wall and right wall
--     if next_x <= 0 then
--       velx <= -velx
--       wall sound
--     if next_x >= 630
--       velx <= -velx
--       wall sound
      
--     -- roof collision
--     if next_y < 0
--       vely <= -vely
--       wall sound

--   -- Check floor collision
--     if next_y > 470 and not ( next_x >= paddle posx and next_x <= paddleposx + 40) then if low to hit floor and not on the paddle x pos
--       output die sound
--       output ball disable (stop moving, statemachine will reset on new ball button press)
      
    
      
--   end if;

end architecture behavioral;