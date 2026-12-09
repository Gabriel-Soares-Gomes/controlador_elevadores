library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity building_controller is
    port (
        clk                   : in  std_logic;
        rst                   : in  std_logic;

        -- Solicitacoes locais das cabines (E0, E1, E2)
        e0_local_req_valid    : in  std_logic;
        e0_local_req_floor    : in  floor_code_t;
        e1_local_req_valid    : in  std_logic;
        e1_local_req_floor    : in  floor_code_t;
        e2_local_req_valid    : in  std_logic;
        e2_local_req_floor    : in  floor_code_t;

        -- Chamadas externas nos andares (bit 32 de up e bit 0 de down ignorados)
        hall_call_up          : in  request_vector_t;
        hall_call_down        : in  request_vector_t;

        -- Status dos elevadores (observabilidade)
        e0_floor              : out floor_code_t;
        e1_floor              : out floor_code_t;
        e2_floor              : out floor_code_t;
        e0_direction          : out direction_t;
        e1_direction          : out direction_t;
        e2_direction          : out direction_t;
        e0_state              : out elevator_state_t;
        e1_state              : out elevator_state_t;
        e2_state              : out elevator_state_t;
        e0_pending            : out request_vector_t;
        e1_pending            : out request_vector_t;
        e2_pending            : out request_vector_t;
        e0_service_done       : out std_logic;
        e1_service_done       : out std_logic;
        e2_service_done       : out std_logic;
        e0_serviced_floor     : out floor_code_t;
        e1_serviced_floor     : out floor_code_t;
        e2_serviced_floor     : out floor_code_t;
        e0_invalid_local_req  : out std_logic;
        e1_invalid_local_req  : out std_logic;
        e2_invalid_local_req  : out std_logic;

        -- Observabilidade do escalonador global
        hall_up_pending       : out request_vector_t;
        hall_down_pending     : out request_vector_t;
        e0_assign_valid       : out std_logic;
        e1_assign_valid       : out std_logic;
        e2_assign_valid       : out std_logic;
        assign_floor          : out floor_code_t;
        assign_direction      : out direction_t
    );
end entity building_controller;
