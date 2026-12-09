library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity elevator_control_unit is
    port (
        clk                   : in  std_logic;
        rst                   : in  std_logic;

        -- Sinais de status da PO e requisicoes
        current_direction     : in  direction_t;
        request_at_current    : in  std_logic;
        request_above         : in  std_logic;
        request_below         : in  std_logic;
        door_timer_done       : in  std_logic;
        local_request_valid   : in  std_logic;
        global_request_valid  : in  std_logic;
        local_floor_valid     : in  std_logic;
        global_floor_valid    : in  std_logic;

        -- Sinais de controle para a parte operativa (datapath)
        load_local_request    : out std_logic;
        load_global_request   : out std_logic;
        clear_current_request : out std_logic;
        move_up               : out std_logic;
        move_down             : out std_logic;
        door_timer_load       : out std_logic;
        door_timer_enable     : out std_logic;
        direction_load        : out std_logic;
        next_direction        : out direction_t;

        -- Saidas de estado
        current_state         : out elevator_state_t;
        service_done          : out std_logic
    );
end entity elevator_control_unit;