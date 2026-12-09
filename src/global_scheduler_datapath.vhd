library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity global_scheduler_datapath is
    port (
        clk                   : in  std_logic;
        rst                   : in  std_logic;

        -- Chamadas externas e status dos elevadores
        hall_call_up          : in  request_vector_t;
        hall_call_down        : in  request_vector_t;
        e0_floor              : in  floor_code_t;
        e1_floor              : in  floor_code_t;
        e2_floor              : in  floor_code_t;
        e0_direction          : in  direction_t;
        e1_direction          : in  direction_t;
        e2_direction          : in  direction_t;
        e0_state              : in  elevator_state_t;
        e1_state              : in  elevator_state_t;
        e2_state              : in  elevator_state_t;
        e0_service_done       : in  std_logic;
        e1_service_done       : in  std_logic;
        e2_service_done       : in  std_logic;
        e0_serviced_floor     : in  floor_code_t;
        e1_serviced_floor     : in  floor_code_t;
        e2_serviced_floor     : in  floor_code_t;

        -- Sinais de controle recebidos da PC
        register_calls        : in  std_logic; -- registra novas chamadas externas
        commit_assignment     : in  std_logic; -- marca chamada candidata como atribuida
        clear_completed       : in  std_logic; -- remove chamadas com service_done
        update_ages           : in  std_logic; -- incrementa contadores anti-starvation

        -- Sinais de status enviados a PC
        has_unassigned_call   : out std_logic;
        candidate_valid       : out std_logic;
        candidate_elevator    : out integer range 0 to NUM_ELEVATORS - 1;
        candidate_floor       : out floor_code_t;
        candidate_direction   : out direction_t;
        
        -- Observabilidade para o modulo superior
        hall_up_pending       : out request_vector_t;
        hall_down_pending     : out request_vector_t
    );
end entity global_scheduler_datapath;