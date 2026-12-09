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

architecture rtl of global_scheduler_control is

    type sched_state_t is (
        ST_IDLE,
        ST_ASSIGN
    );

    signal state_reg  : sched_state_t := ST_IDLE;
    signal next_state : sched_state_t := ST_IDLE;

begin

    -- Processo 1 (Sequencial): registrador de estado da FSM do escalonador (reset sincrono)
    p_state_reg : process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state_reg <= ST_IDLE;
            else
                state_reg <= next_state;
            end if;
        end if;
    end process p_state_reg;

    -- Processo 2 (Combinacional): logica de proximo estado
    p_next_state : process(state_reg, has_unassigned_call, candidate_valid)
    begin
        next_state <= state_reg;

        case state_reg is
            when ST_IDLE =>
                if has_unassigned_call = '1' and candidate_valid = '1' then
                    next_state <= ST_ASSIGN;
                else
                    next_state <= ST_IDLE;
                end if;

            when ST_ASSIGN =>
                if has_unassigned_call = '1' and candidate_valid = '1' then
                    next_state <= ST_ASSIGN;
                else
                    next_state <= ST_IDLE;
                end if;
        end case;
    end process p_next_state;

    -- Processo 3 (Combinacional): geracao dos sinais de controle da PO e atribuicoes
    p_outputs : process(
        state_reg,
        has_unassigned_call,
        candidate_valid,
        candidate_elevator,
        candidate_floor,
        candidate_direction
    )
    begin
        -- Sinais de manutencao continua da PO (sem perda de pulsos de entrada)
        register_calls    <= '1';
        clear_completed   <= '1';
        update_ages       <= '1';

        -- Valores padrao seguros de atribuicao
        commit_assignment <= '0';
        e0_assign_valid   <= '0';
        e1_assign_valid   <= '0';
        e2_assign_valid   <= '0';
        assign_floor      <= (others => '0');
        assign_direction  <= DIR_IDLE;

        case state_reg is
            when ST_IDLE =>
                null;

            when ST_ASSIGN =>
                if has_unassigned_call = '1' and candidate_valid = '1' then
                    commit_assignment <= '1';
                    assign_floor      <= candidate_floor;
                    assign_direction  <= candidate_direction;

                    -- Exclusividade mutua: no maximo um elevador recebe valid por ciclo
                    case candidate_elevator is
                        when 0 =>
                            e0_assign_valid <= '1';
                        when 1 =>
                            e1_assign_valid <= '1';
                        when 2 =>
                            e2_assign_valid <= '1';
                    end case;
                end if;
        end case;
    end process p_outputs;

end architecture rtl;
