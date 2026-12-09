library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity global_scheduler is
    port (
        clk               : in  std_logic;
        rst               : in  std_logic;
        hall_call_up      : in  request_vector_t; -- bit 32 ignorado
        hall_call_down    : in  request_vector_t; -- bit 0 ignorado
        -- Status dos elevadores
        e0_floor          : in  floor_code_t;
        e1_floor          : in  floor_code_t;
        e2_floor          : in  floor_code_t;
        e0_direction      : in  direction_t;
        e1_direction      : in  direction_t;
        e2_direction      : in  direction_t;
        e0_state          : in  elevator_state_t;
        e1_state          : in  elevator_state_t;
        e2_state          : in  elevator_state_t;
        -- Confirmacao de atendimento dos elevadores
        e0_service_done   : in  std_logic;
        e1_service_done   : in  std_logic;
        e2_service_done   : in  std_logic;
        e0_serviced_floor : in  floor_code_t;
        e1_serviced_floor : in  floor_code_t;
        e2_serviced_floor : in  floor_code_t;
        -- Atribuicoes (no maximo um valid ativo por ciclo)
        e0_assign_valid   : out std_logic;
        e1_assign_valid   : out std_logic;
        e2_assign_valid   : out std_logic;
        assign_floor      : out floor_code_t;
        assign_direction  : out direction_t;
        -- Observabilidade para verificacao
        hall_up_pending   : out request_vector_t;
        hall_down_pending : out request_vector_t
    );
end entity global_scheduler;

architecture structural of global_scheduler is

    -- Sinais de controle: PC -> PO
    signal register_calls_s      : std_logic := '0';
    signal commit_assignment_s   : std_logic := '0';
    signal clear_completed_s     : std_logic := '0';
    signal update_ages_s         : std_logic := '0';

    -- Sinais de status: PO -> PC
    signal has_unassigned_call_s : std_logic := '0';
    signal candidate_valid_s     : std_logic := '0';
    signal candidate_elevator_s  : integer range 0 to NUM_ELEVATORS - 1 := 0;
    signal candidate_floor_s     : floor_code_t := (others => '0');
    signal candidate_direction_s : direction_t := DIR_IDLE;

begin

    -- Instancia da Parte Operativa (PO) do escalonador global
    u_datapath : entity work.global_scheduler_datapath
        port map (
            clk                 => clk,
            rst                 => rst,
            hall_call_up        => hall_call_up,
            hall_call_down      => hall_call_down,
            e0_floor            => e0_floor,
            e1_floor            => e1_floor,
            e2_floor            => e2_floor,
            e0_direction        => e0_direction,
            e1_direction        => e1_direction,
            e2_direction        => e2_direction,
            e0_state            => e0_state,
            e1_state            => e1_state,
            e2_state            => e2_state,
            e0_service_done     => e0_service_done,
            e1_service_done     => e1_service_done,
            e2_service_done     => e2_service_done,
            e0_serviced_floor   => e0_serviced_floor,
            e1_serviced_floor   => e1_serviced_floor,
            e2_serviced_floor   => e2_serviced_floor,
            register_calls      => register_calls_s,
            commit_assignment   => commit_assignment_s,
            clear_completed     => clear_completed_s,
            update_ages         => update_ages_s,
            has_unassigned_call => has_unassigned_call_s,
            candidate_valid     => candidate_valid_s,
            candidate_elevator  => candidate_elevator_s,
            candidate_floor     => candidate_floor_s,
            candidate_direction => candidate_direction_s,
            hall_up_pending     => hall_up_pending,
            hall_down_pending   => hall_down_pending
        );

    -- Instancia da Parte de Controle (PC) do escalonador global
    u_control : entity work.global_scheduler_control
        port map (
            clk                 => clk,
            rst                 => rst,
            has_unassigned_call => has_unassigned_call_s,
            candidate_valid     => candidate_valid_s,
            candidate_elevator  => candidate_elevator_s,
            candidate_floor     => candidate_floor_s,
            candidate_direction => candidate_direction_s,
            register_calls      => register_calls_s,
            commit_assignment   => commit_assignment_s,
            clear_completed     => clear_completed_s,
            update_ages         => update_ages_s,
            e0_assign_valid     => e0_assign_valid,
            e1_assign_valid     => e1_assign_valid,
            e2_assign_valid     => e2_assign_valid,
            assign_floor        => assign_floor,
            assign_direction    => assign_direction
        );

end architecture structural;
