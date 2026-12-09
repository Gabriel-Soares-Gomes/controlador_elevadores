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

architecture rtl of global_scheduler_datapath is

    -- Constante de saturacao para contadores de idade de 8 bits (255)
    constant MAX_AGE : age_count_t := (others => '1');

    -- Tipos auxiliares indexados por elevador (0..2)
    type floor_array_t is array (0 to NUM_ELEVATORS - 1) of floor_code_t;
    type dir_array_t   is array (0 to NUM_ELEVATORS - 1) of direction_t;
    type state_array_t is array (0 to NUM_ELEVATORS - 1) of elevator_state_t;
    type std_array_t   is array (0 to NUM_ELEVATORS - 1) of std_logic;

    -- Registradores da Parte Operativa (PO) do escalonador
    signal pending_up_reg    : request_vector_t := (others => '0');
    signal pending_down_reg  : request_vector_t := (others => '0');
    signal assigned_up_reg   : assigned_array_t := (others => (others => '0'));
    signal assigned_down_reg : assigned_array_t := (others => (others => '0'));
    signal age_up_reg        : age_array_t      := (others => (others => '0'));
    signal age_down_reg      : age_array_t      := (others => (others => '0'));

    -- Vetores agrupados dos elevadores (combinacionais)
    signal elev_floors_s        : floor_array_t := (others => (others => '0'));
    signal elev_dirs_s          : dir_array_t   := (others => DIR_IDLE);
    signal elev_states_s        : state_array_t := (others => IDLE);
    signal elev_service_done_s  : std_array_t   := (others => '0');
    signal elev_serviced_fl_s   : floor_array_t := (others => (others => '0'));

    -- Chamadas pendentes ainda nao atribuidas a nenhum elevador
    signal unassigned_up_s      : request_vector_t := (others => '0');
    signal unassigned_down_s    : request_vector_t := (others => '0');

    -- Sinais internos da logica combinacional de selecao de candidato
    signal has_unassigned_s     : std_logic := '0';
    signal cand_valid_s         : std_logic := '0';
    signal cand_elev_s          : integer range 0 to NUM_ELEVATORS - 1 := 0;
    signal cand_floor_s         : floor_code_t := (others => '0');
    signal cand_dir_s           : direction_t := DIR_IDLE;

begin

    -- Agrupamento das entradas dos 3 elevadores em arrays para iteracao limpa
    elev_floors_s(0)       <= e0_floor;
    elev_floors_s(1)       <= e1_floor;
    elev_floors_s(2)       <= e2_floor;

    elev_dirs_s(0)         <= e0_direction;
    elev_dirs_s(1)         <= e1_direction;
    elev_dirs_s(2)         <= e2_direction;

    elev_states_s(0)       <= e0_state;
    elev_states_s(1)       <= e1_state;
    elev_states_s(2)       <= e2_state;

    elev_service_done_s(0) <= e0_service_done;
    elev_service_done_s(1) <= e1_service_done;
    elev_service_done_s(2) <= e2_service_done;

    elev_serviced_fl_s(0)  <= e0_serviced_floor;
    elev_serviced_fl_s(1)  <= e1_serviced_floor;
    elev_serviced_fl_s(2)  <= e2_serviced_floor;

    -- Calculo combinacional das chamadas pendentes ainda nao atribuidas
    -- Bloqueia duplicacao: uma chamada ja atribuida a qualquer elevador sai desta mascara.
    unassigned_up_s <= pending_up_reg and not (
        assigned_up_reg(0) or assigned_up_reg(1) or assigned_up_reg(2)
    );
    unassigned_down_s <= pending_down_reg and not (
        assigned_down_reg(0) or assigned_down_reg(1) or assigned_down_reg(2)
    );

    -- Processo sequencial principal da PO (reset sincrono ativo alto)
    p_scheduler_regs : process(clk)
        variable v_pend_up   : request_vector_t;
        variable v_pend_down : request_vector_t;
        variable v_asgn_up   : assigned_array_t;
        variable v_asgn_down : assigned_array_t;
        variable v_age_up    : age_array_t;
        variable v_age_down  : age_array_t;
        variable v_fl        : floor_int_t;
    begin
        if rising_edge(clk) then
            if rst = '1' then
                pending_up_reg    <= (others => '0');
                pending_down_reg  <= (others => '0');
                assigned_up_reg   <= (others => (others => '0'));
                assigned_down_reg <= (others => (others => '0'));
                age_up_reg        <= (others => (others => '0'));
                age_down_reg      <= (others => (others => '0'));
            else
                v_pend_up   := pending_up_reg;
                v_pend_down := pending_down_reg;
                v_asgn_up   := assigned_up_reg;
                v_asgn_down := assigned_down_reg;
                v_age_up    := age_up_reg;
                v_age_down  := age_down_reg;

                -- 1. Limpeza de chamadas concluidas (somente pelo elevador atribuido)
                if clear_completed = '1' then
                    for e in 0 to NUM_ELEVATORS - 1 loop
                        if elev_service_done_s(e) = '1' and is_valid_floor(elev_serviced_fl_s(e)) then
                            v_fl := to_integer(elev_serviced_fl_s(e));
                            if v_asgn_up(e)(v_fl) = '1' then
                                v_asgn_up(e)(v_fl) := '0';
                                v_pend_up(v_fl)    := '0';
                                v_age_up(v_fl)     := (others => '0');
                            end if;
                            if v_asgn_down(e)(v_fl) = '1' then
                                v_asgn_down(e)(v_fl) := '0';
                                v_pend_down(v_fl)    := '0';
                                v_age_down(v_fl)     := (others => '0');
                            end if;
                        end if;
                    end loop;
                end if;

                -- 2. Confirmacao de nova atribuicao decidida pela PC
                if commit_assignment = '1' and cand_valid_s = '1' then
                    if is_valid_floor(cand_floor_s) then
                        v_fl := to_integer(cand_floor_s);
                        if cand_dir_s = DIR_UP then
                            v_asgn_up(cand_elev_s)(v_fl) := '1';
                        elsif cand_dir_s = DIR_DOWN then
                            v_asgn_down(cand_elev_s)(v_fl) := '1';
                        end if;
                    end if;
                end if;

                -- 3. Registro de novas chamadas externas (ignora up(32) e down(0))
                if register_calls = '1' then
                    for f in 0 to MAX_FLOOR loop
                        if f < MAX_FLOOR and hall_call_up(f) = '1' then
                            v_pend_up(f) := '1';
                        end if;
                        if f > 0 and hall_call_down(f) = '1' then
                            v_pend_down(f) := '1';
                        end if;
                    end loop;
                end if;

                -- Garantia explicita nos bits de fronteira invalidos
                v_pend_up(MAX_FLOOR) := '0';
                v_pend_down(0)       := '0';

                -- 4. Atualizacao dos contadores de idade anti-starvation (com saturacao em 255)
                if update_ages = '1' then
                    for f in 0 to MAX_FLOOR loop
                        if v_pend_up(f) = '1' then
                            if v_age_up(f) < MAX_AGE then
                                v_age_up(f) := v_age_up(f) + 1;
                            end if;
                        else
                            v_age_up(f) := (others => '0');
                        end if;

                        if v_pend_down(f) = '1' then
                            if v_age_down(f) < MAX_AGE then
                                v_age_down(f) := v_age_down(f) + 1;
                            end if;
                        else
                            v_age_down(f) := (others => '0');
                        end if;
                    end loop;
                end if;

                pending_up_reg    <= v_pend_up;
                pending_down_reg  <= v_pend_down;
                assigned_up_reg   <= v_asgn_up;
                assigned_down_reg <= v_asgn_down;
                age_up_reg        <= v_age_up;
                age_down_reg      <= v_age_down;
            end if;
        end if;
    end process p_scheduler_regs;

    -- Processo combinacional de selecao da chamada prioritaria e do melhor elevador
    p_select_candidate : process(
        unassigned_up_s,
        unassigned_down_s,
        age_up_reg,
        age_down_reg,
        elev_floors_s,
        elev_dirs_s,
        elev_states_s
    )
        subtype tier_t is integer range 1 to 5;

        variable v_found_call   : boolean;
        variable v_urgent_found : boolean;
        variable v_best_age     : age_count_t;
        variable v_sel_floor    : floor_int_t;
        variable v_sel_dir      : direction_t;
        variable v_sel_fl_code  : floor_code_t;

        variable v_found_elev   : boolean;
        variable v_best_tier    : tier_t;
        variable v_best_dist    : floor_code_t;
        variable v_best_elev    : integer range 0 to NUM_ELEVATORS - 1;
        variable v_cur_tier     : tier_t;
        variable v_cur_dist     : floor_code_t;
    begin
        v_found_call   := false;
        v_urgent_found := false;
        v_best_age     := (others => '0');
        v_sel_floor    := 0;
        v_sel_dir      := DIR_IDLE;

        -- Etapa A: Seleciona qual chamada nao atribuida despachar neste ciclo
        -- 1a prioridade: chamadas com idade >= MAX_WAIT_CYCLES (maior idade vence)
        for f in 0 to MAX_FLOOR loop
            if unassigned_up_s(f) = '1' and to_integer(age_up_reg(f)) >= MAX_WAIT_CYCLES then
                if (not v_urgent_found) or (age_up_reg(f) > v_best_age) then
                    v_urgent_found := true;
                    v_found_call   := true;
                    v_best_age     := age_up_reg(f);
                    v_sel_floor    := f;
                    v_sel_dir      := DIR_UP;
                end if;
            end if;

            if unassigned_down_s(f) = '1' and to_integer(age_down_reg(f)) >= MAX_WAIT_CYCLES then
                if (not v_urgent_found) or (age_down_reg(f) > v_best_age) then
                    v_urgent_found := true;
                    v_found_call   := true;
                    v_best_age     := age_down_reg(f);
                    v_sel_floor    := f;
                    v_sel_dir      := DIR_DOWN;
                end if;
            end if;
        end loop;

        -- 2a prioridade (fluxo normal): menor andar disponivel (UP antes de DOWN)
        if not v_urgent_found then
            for f in 0 to MAX_FLOOR loop
                if unassigned_up_s(f) = '1' then
                    v_found_call := true;
                    v_sel_floor  := f;
                    v_sel_dir    := DIR_UP;
                    exit;
                elsif unassigned_down_s(f) = '1' then
                    v_found_call := true;
                    v_sel_floor  := f;
                    v_sel_dir    := DIR_DOWN;
                    exit;
                end if;
            end loop;
        end if;

        -- Etapa B: Aplica cascata heuristica para escolher o melhor elevador
        v_found_elev  := false;
        v_best_tier   := 5;
        v_best_dist   := (others => '1');
        v_best_elev   := 0;
        v_sel_fl_code := to_unsigned(v_sel_floor, FLOOR_BITS);

        if v_found_call then
            for e in 0 to NUM_ELEVATORS - 1 loop
                -- Nunca atribui a elevador fora de servico
                if elev_states_s(e) /= OUT_OF_SERVICE then
                    v_cur_dist := floor_distance(elev_floors_s(e), v_sel_fl_code);

                    -- Regra 1: Elevador IDLE no mesmo andar da chamada
                    if elev_states_s(e) = IDLE and elev_floors_s(e) = v_sel_fl_code then
                        v_cur_tier := 1;
                    -- Regra 2: Em movimento na direcao compativel e ainda nao passou pelo andar
                    elsif (v_sel_dir = DIR_UP and
                           elev_states_s(e) = MOVING_UP and
                           elev_dirs_s(e) = DIR_UP and
                           elev_floors_s(e) < v_sel_fl_code) or
                          (v_sel_dir = DIR_DOWN and
                           elev_states_s(e) = MOVING_DOWN and
                           elev_dirs_s(e) = DIR_DOWN and
                           elev_floors_s(e) > v_sel_fl_code) then
                        v_cur_tier := 2;
                    -- Prioridade anti-starvation: em chamada urgente, prefere elevador IDLE
                    elsif v_urgent_found and elev_states_s(e) = IDLE then
                        v_cur_tier := 3;
                    -- Regra 3: Qualquer elevador disponivel mais proximo
                    else
                        v_cur_tier := 4;
                    end if;

                    -- Regra 4: Comparacao estrita (<) garante desempate deterministico E0 > E1 > E2
                    if (not v_found_elev) or
                       (v_cur_tier < v_best_tier) or
                       (v_cur_tier = v_best_tier and v_cur_dist < v_best_dist) then
                        v_found_elev := true;
                        v_best_tier  := v_cur_tier;
                        v_best_dist  := v_cur_dist;
                        v_best_elev  := e;
                    end if;
                end if;
            end loop;
        end if;

        if v_found_call then
            has_unassigned_s <= '1';
        else
            has_unassigned_s <= '0';
        end if;

        if v_found_call and v_found_elev then
            cand_valid_s <= '1';
            cand_elev_s  <= v_best_elev;
            cand_floor_s <= v_sel_fl_code;
            cand_dir_s   <= v_sel_dir;
        else
            cand_valid_s <= '0';
            cand_elev_s  <= 0;
            cand_floor_s <= (others => '0');
            cand_dir_s   <= DIR_IDLE;
        end if;
    end process p_select_candidate;

    -- Saidas de status para a PC e observabilidade
    has_unassigned_call <= has_unassigned_s;
    candidate_valid     <= cand_valid_s;
    candidate_elevator  <= cand_elev_s;
    candidate_floor     <= cand_floor_s;
    candidate_direction <= cand_dir_s;
    hall_up_pending     <= pending_up_reg;
    hall_down_pending   <= pending_down_reg;

end architecture rtl;
