library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity elevator_controller is
    port (
        clk                    : in  std_logic;
        rst                    : in  std_logic;
        local_request_valid    : in  std_logic;
        local_request_floor    : in  floor_code_t;
        assigned_request_valid : in  std_logic;
        assigned_request_floor : in  floor_code_t;
        assigned_direction     : in  direction_t;
        current_floor          : out floor_code_t;
        current_direction      : out direction_t;
        current_state          : out elevator_state_t;
        pending_requests       : out request_vector_t;
        service_done           : out std_logic;
        serviced_floor         : out floor_code_t;
        invalid_local_request  : out std_logic;
        invalid_global_request : out std_logic
    );
end entity elevator_controller;