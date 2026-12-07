library ieee;
use ieee.std_logic_1164.all;

package brick_types_pkg is
    --The grid stores one state bit for each half-brick
    constant HALF_BRICK_SIZE : positive := 8;
    constant BRICK_HALF_COLUMNS : positive := 80;
    constant BRICK_ROWS : positive := 30;

    subtype brick_row_t is
        std_logic_vector(BRICK_HALF_COLUMNS - 1 downto 0);
    type brick_state_t is array (0 to BRICK_ROWS - 1) of brick_row_t;

    --Start with every half-brick active
    constant INITIAL_BRICK_STATE : brick_state_t :=
        (others => (others => '1'));
end package brick_types_pkg;
