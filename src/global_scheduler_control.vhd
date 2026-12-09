library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity global_scheduler_control is
    port (
        clk                   : in  std_logic;
        rst                   : in  std_logic;
        -- Sinais de status recebidos da PO
        has_unassigned_call   : in  std_logic;
        candidate_valid       : in  std_logic;
        candidate_elevator    : in  integer range 0 to NUM_ELEVATORS - 1;
        candidate_floor       : in  floor_code_t;
        candidate_direction   : in  direction_t;
        -- Sinais de controle para a PO
        register_calls        : out std_logic;
        commit_assignment     : out std_logic;
        clear_completed       : out std_logic;
        update_ages           : out std_logic;
        -- Saidas de atribuicao para os elevadores
        e0_assign_valid       : out std_logic;
        e1_assign_valid       : out std_logic;
        e2_assign_valid       : out std_logic;
        assign_floor          : out floor_code_t;
        assign_direction      : out direction_t
    );
end entity global_scheduler_control;