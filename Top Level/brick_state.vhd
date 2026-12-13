library ieee;
use ieee.std_logic_1164.all;
use work.brick_types_pkg.all;

entity brick_state is
    port (
        clk             : in  std_logic;
        rst             : in  std_logic;
        brick_state_in  : in  brick_state_t;
        valid_state_in  : in  std_logic;
        --Pulse clear_valid to remove the addressed half-brick
        clear_valid     : in  std_logic;
        clear_row       : in  natural range 0 to BRICK_ROWS - 1;
        clear_half_col  : in  natural range 0 to BRICK_HALF_COLUMNS - 1;
        brick_state_out : out brick_state_t
    );
end entity brick_state;

architecture rtl of brick_state is
    signal current_bricks : brick_state_t;
begin
    --Reset restores the initial layout
    --"clear" request removes one half-brick

    process (clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                current_bricks <= INITIAL_BRICK_STATE;
            elsif clear_valid = '1' then
                current_bricks(clear_row)(clear_half_col) <= '0';
                
                --clear attached half brick
                 if clear_row mod 2 = 0 then --even row else odd
                    if clear_half_col mod 2 = 0 then -- even column else odd
                        current_bricks(clear_row)(clear_half_col+1) <= '0';
                    else 
                        current_bricks(clear_row)(clear_half_col-1) <= '0';
                    end if;

                else --odd row 

                    if clear_half_col mod 2 = 0 and clear_half_col /= 0 then -- even column and not the first column
                        current_bricks(clear_row)(clear_half_col-1) <= '0';
                    elsif clear_half_col mod 2 = 1 and clear_half_col /= 79 then -- odd column and not the last one
                        current_bricks(clear_row)(clear_half_col+1) <= '0';
                    end if;
                end if;

            elsif valid_state_in = '1' then
                current_bricks <= brick_state_in;
            end if;
        end if;
    end process;

    brick_state_out <= current_bricks;
end architecture rtl;