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
        e0_pending        : in  request_vector_t;
        e1_pending        : in  request_vector_t;
        e2_pending        : in  request_vector_t;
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