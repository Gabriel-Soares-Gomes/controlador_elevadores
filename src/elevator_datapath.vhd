library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity elevator_datapath is
    port (
        clk                    : in  std_logic;
        rst                    : in  std_logic;

        -- Entradas de dados
        local_request_valid    : in  std_logic;
        local_request_floor    : in  floor_code_t;
        global_request_valid   : in  std_logic;
        global_request_floor   : in  floor_code_t;
        global_request_dir     : in  direction_t;

        -- Sinais de controle recebidos da PC
        load_local_request     : in  std_logic;
        load_global_request    : in  std_logic;
        clear_current_request  : in  std_logic;
        move_up                : in  std_logic;
        move_down              : in  std_logic;
        door_timer_load        : in  std_logic;
        door_timer_enable      : in  std_logic;
        direction_load         : in  std_logic;
        next_direction         : in  direction_t;

        -- Sinais de status para a parte de controle (control_unit) e modulo superior (building_controller)
        current_floor          : out floor_code_t;
        current_direction      : out direction_t;
        request_at_current     : out std_logic;
        request_above          : out std_logic;
        request_below          : out std_logic;
        door_timer_done        : out std_logic;
        local_floor_valid      : out std_logic;
        global_floor_valid     : out std_logic;
        invalid_local_request  : out std_logic;
        invalid_global_request : out std_logic;
        
        pending_requests       : out request_vector_t;
        serviced_floor         : out floor_code_t
    );
end entity elevator_datapath;