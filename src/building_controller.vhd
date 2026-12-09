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

architecture structural of building_controller is

    -- Sinais internos de status dos elevadores (Elevadores -> Escalonador e Saidas)
    signal e0_floor_s          : floor_code_t     := (others => '0');
    signal e1_floor_s          : floor_code_t     := (others => '0');
    signal e2_floor_s          : floor_code_t     := (others => '0');
    signal e0_direction_s      : direction_t      := DIR_IDLE;
    signal e1_direction_s      : direction_t      := DIR_IDLE;
    signal e2_direction_s      : direction_t      := DIR_IDLE;
    signal e0_state_s          : elevator_state_t := IDLE;
    signal e1_state_s          : elevator_state_t := IDLE;
    signal e2_state_s          : elevator_state_t := IDLE;
    signal e0_service_done_s   : std_logic        := '0';
    signal e1_service_done_s   : std_logic        := '0';
    signal e2_service_done_s   : std_logic        := '0';
    signal e0_serviced_floor_s : floor_code_t     := (others => '0');
    signal e1_serviced_floor_s : floor_code_t     := (others => '0');
    signal e2_serviced_floor_s : floor_code_t     := (others => '0');

    -- Sinais internos de atribuicao (Escalonador -> Elevadores e Saidas)
    signal e0_assign_valid_s   : std_logic        := '0';
    signal e1_assign_valid_s   : std_logic        := '0';
    signal e2_assign_valid_s   : std_logic        := '0';
    signal assign_floor_s      : floor_code_t     := (others => '0');
    signal assign_direction_s  : direction_t      := DIR_IDLE;

begin

    -- Instancia do Controlador Local do Elevador E0
    u_elevator_0 : entity work.elevator_controller
        port map (
            clk                    => clk,
            rst                    => rst,
            local_request_valid    => e0_local_req_valid,
            local_request_floor    => e0_local_req_floor,
            assigned_request_valid => e0_assign_valid_s,
            assigned_request_floor => assign_floor_s,
            assigned_direction     => assign_direction_s,
            current_floor          => e0_floor_s,
            current_direction      => e0_direction_s,
            current_state          => e0_state_s,
            pending_requests       => e0_pending,
            service_done           => e0_service_done_s,
            serviced_floor         => e0_serviced_floor_s,
            invalid_local_request  => e0_invalid_local_req,
            invalid_global_request => open
        );

    -- Instancia do Controlador Local do Elevador E1
    u_elevator_1 : entity work.elevator_controller
        port map (
            clk                    => clk,
            rst                    => rst,
            local_request_valid    => e1_local_req_valid,
            local_request_floor    => e1_local_req_floor,
            assigned_request_valid => e1_assign_valid_s,
            assigned_request_floor => assign_floor_s,
            assigned_direction     => assign_direction_s,
            current_floor          => e1_floor_s,
            current_direction      => e1_direction_s,
            current_state          => e1_state_s,
            pending_requests       => e1_pending,
            service_done           => e1_service_done_s,
            serviced_floor         => e1_serviced_floor_s,
            invalid_local_request  => e1_invalid_local_req,
            invalid_global_request => open
        );

    -- Instancia do Controlador Local do Elevador E2
    u_elevator_2 : entity work.elevator_controller
        port map (
            clk                    => clk,
            rst                    => rst,
            local_request_valid    => e2_local_req_valid,
            local_request_floor    => e2_local_req_floor,
            assigned_request_valid => e2_assign_valid_s,
            assigned_request_floor => assign_floor_s,
            assigned_direction     => assign_direction_s,
            current_floor          => e2_floor_s,
            current_direction      => e2_direction_s,
            current_state          => e2_state_s,
            pending_requests       => e2_pending,
            service_done           => e2_service_done_s,
            serviced_floor         => e2_serviced_floor_s,
            invalid_local_request  => e2_invalid_local_req,
            invalid_global_request => open
        );

    -- Instancia do Escalonador Global (PO + PC)
    u_global_scheduler : entity work.global_scheduler
        port map (
            clk               => clk,
            rst               => rst,
            hall_call_up      => hall_call_up,
            hall_call_down    => hall_call_down,
            e0_floor          => e0_floor_s,
            e1_floor          => e1_floor_s,
            e2_floor          => e2_floor_s,
            e0_direction      => e0_direction_s,
            e1_direction      => e1_direction_s,
            e2_direction      => e2_direction_s,
            e0_state          => e0_state_s,
            e1_state          => e1_state_s,
            e2_state          => e2_state_s,
            e0_service_done   => e0_service_done_s,
            e1_service_done   => e1_service_done_s,
            e2_service_done   => e2_service_done_s,
            e0_serviced_floor => e0_serviced_floor_s,
            e1_serviced_floor => e1_serviced_floor_s,
            e2_serviced_floor => e2_serviced_floor_s,
            e0_assign_valid   => e0_assign_valid_s,
            e1_assign_valid   => e1_assign_valid_s,
            e2_assign_valid   => e2_assign_valid_s,
            assign_floor      => assign_floor_s,
            assign_direction  => assign_direction_s,
            hall_up_pending   => hall_up_pending,
            hall_down_pending => hall_down_pending
        );

    -- Saidas de observabilidade do modulo de topo
    e0_floor          <= e0_floor_s;
    e1_floor          <= e1_floor_s;
    e2_floor          <= e2_floor_s;
    e0_direction      <= e0_direction_s;
    e1_direction      <= e1_direction_s;
    e2_direction      <= e2_direction_s;
    e0_state          <= e0_state_s;
    e1_state          <= e1_state_s;
    e2_state          <= e2_state_s;
    e0_service_done   <= e0_service_done_s;
    e1_service_done   <= e1_service_done_s;
    e2_service_done   <= e2_service_done_s;
    e0_serviced_floor <= e0_serviced_floor_s;
    e1_serviced_floor <= e1_serviced_floor_s;
    e2_serviced_floor <= e2_serviced_floor_s;
    e0_assign_valid   <= e0_assign_valid_s;
    e1_assign_valid   <= e1_assign_valid_s;
    e2_assign_valid   <= e2_assign_valid_s;
    assign_floor      <= assign_floor_s;
    assign_direction  <= assign_direction_s;

end architecture structural;

