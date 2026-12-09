library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package elevator_pkg is

    -- Constantes do sistema
    constant NUM_FLOORS      : natural := 33;              -- Andares 0 a 32
    constant MAX_FLOOR       : natural := NUM_FLOORS - 1;  -- 32
    constant NUM_ELEVATORS   : natural := 3;               -- E0, E1, E2
    constant FLOOR_BITS      : natural := 6;               -- 6 bits (0..63; 33..63 invalidos)
    constant DOOR_OPEN_TIME  : natural := 3;               -- Ciclos em DOOR_OPEN
    constant MAX_WAIT_CYCLES : natural := 20;              -- Limiar anti-starvation


    -- Tipos e subtipos (todos com faixa explicitamente definida)
    subtype floor_int_t      is integer range 0 to MAX_FLOOR;
    subtype floor_code_t     is unsigned(FLOOR_BITS - 1 downto 0);
    subtype request_vector_t is std_logic_vector(NUM_FLOORS - 1 downto 0);
    subtype age_count_t      is unsigned(7 downto 0);      -- 0 a 255 ciclos

    type age_array_t is array (0 to MAX_FLOOR) of age_count_t;
    type assigned_array_t is array (0 to NUM_ELEVATORS - 1) of request_vector_t;

    type direction_t is (
        DIR_DOWN,
        DIR_IDLE,
        DIR_UP
    );

    type elevator_state_t is (
        IDLE,
        MOVING_UP,
        MOVING_DOWN,
        DOOR_OPENING,
        DOOR_OPEN,
        DOOR_CLOSING,
        OUT_OF_SERVICE
    );


    -- Funcoes auxiliares puras
    function is_valid_floor(f : floor_code_t) return boolean;
    function floor_distance(a, b : floor_code_t) return floor_code_t;

end package elevator_pkg;

package body elevator_pkg is

    function is_valid_floor(f : floor_code_t) return boolean is
    begin
        if is_x(std_logic_vector(f)) then
            return false;
        end if;
        return (to_integer(f) <= MAX_FLOOR);
    end function is_valid_floor;

    function floor_distance(a, b : floor_code_t) return floor_code_t is
    begin
        if a >= b then
            return a - b;
        else
            return b - a;
        end if;
    end function floor_distance;

end package body elevator_pkg;