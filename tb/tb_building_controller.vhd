library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity tb_building_controller is
end entity tb_building_controller;

architecture sim of tb_building_controller is

    constant CLK_PERIOD : time := 10 ns;
    constant ZERO_REQS  : request_vector_t := (others => '0');

    signal clk                  : std_logic        := '0';
    signal rst                  : std_logic        := '0';

    signal e0_local_req_valid   : std_logic        := '0';
    signal e0_local_req_floor   : floor_code_t     := (others => '0');
    signal e1_local_req_valid   : std_logic        := '0';
    signal e1_local_req_floor   : floor_code_t     := (others => '0');
    signal e2_local_req_valid   : std_logic        := '0';
    signal e2_local_req_floor   : floor_code_t     := (others => '0');

    signal hall_call_up         : request_vector_t := (others => '0');
    signal hall_call_down       : request_vector_t := (others => '0');

    signal e0_floor             : floor_code_t;
    signal e1_floor             : floor_code_t;
    signal e2_floor             : floor_code_t;
    signal e0_direction         : direction_t;
    signal e1_direction         : direction_t;
    signal e2_direction         : direction_t;
    signal e0_state             : elevator_state_t;
    signal e1_state             : elevator_state_t;
    signal e2_state             : elevator_state_t;
    signal e0_pending           : request_vector_t;
    signal e1_pending           : request_vector_t;
    signal e2_pending           : request_vector_t;
    signal e0_service_done      : std_logic;
    signal e1_service_done      : std_logic;
    signal e2_service_done      : std_logic;
    signal e0_serviced_floor    : floor_code_t;
    signal e1_serviced_floor    : floor_code_t;
    signal e2_serviced_floor    : floor_code_t;
    signal e0_invalid_local_req : std_logic;
    signal e1_invalid_local_req : std_logic;
    signal e2_invalid_local_req : std_logic;

    signal hall_up_pending      : request_vector_t;
    signal hall_down_pending    : request_vector_t;
    signal e0_assign_valid      : std_logic;
    signal e1_assign_valid      : std_logic;
    signal e2_assign_valid      : std_logic;
    signal assign_floor         : floor_code_t;
    signal assign_direction     : direction_t;

    signal sim_done             : boolean := false;

begin

    -- Instancia sob teste (Sistema completo do edificio)
    uut : entity work.building_controller
        port map (
            clk                  => clk,
            rst                  => rst,
            e0_local_req_valid   => e0_local_req_valid,
            e0_local_req_floor   => e0_local_req_floor,
            e1_local_req_valid   => e1_local_req_valid,
            e1_local_req_floor   => e1_local_req_floor,
            e2_local_req_valid   => e2_local_req_valid,
            e2_local_req_floor   => e2_local_req_floor,
            hall_call_up         => hall_call_up,
            hall_call_down       => hall_call_down,
            e0_floor             => e0_floor,
            e1_floor             => e1_floor,
            e2_floor             => e2_floor,
            e0_direction         => e0_direction,
            e1_direction         => e1_direction,
            e2_direction         => e2_direction,
            e0_state             => e0_state,
            e1_state             => e1_state,
            e2_state             => e2_state,
            e0_pending           => e0_pending,
            e1_pending           => e1_pending,
            e2_pending           => e2_pending,
            e0_service_done      => e0_service_done,
            e1_service_done      => e1_service_done,
            e2_service_done      => e2_service_done,
            e0_serviced_floor    => e0_serviced_floor,
            e1_serviced_floor    => e1_serviced_floor,
            e2_serviced_floor    => e2_serviced_floor,
            e0_invalid_local_req => e0_invalid_local_req,
            e1_invalid_local_req => e1_invalid_local_req,
            e2_invalid_local_req => e2_invalid_local_req,
            hall_up_pending      => hall_up_pending,
            hall_down_pending    => hall_down_pending,
            e0_assign_valid      => e0_assign_valid,
            e1_assign_valid      => e1_assign_valid,
            e2_assign_valid      => e2_assign_valid,
            assign_floor         => assign_floor,
            assign_direction     => assign_direction
        );

    -- Geracao de clock
    p_clk : process
    begin
        while not sim_done loop
            clk <= '0';
            wait for CLK_PERIOD / 2;
            clk <= '1';
            wait for CLK_PERIOD / 2;
        end loop;
        wait;
    end process p_clk;

    -- Monitor continuo de invariantes globais do edificio
    p_invariants : process(clk)
        variable v_prev_e0  : floor_code_t := (others => '0');
        variable v_prev_e1  : floor_code_t := (others => '0');
        variable v_prev_e2  : floor_code_t := (others => '0');
        variable v_asgn_cnt : natural range 0 to 3;
    begin
        if rising_edge(clk) then
            if rst = '1' then
                v_prev_e0 := (others => '0');
                v_prev_e1 := (others => '0');
                v_prev_e2 := (others => '0');
            else
                -- Limites de andar 0..32
                assert is_valid_floor(e0_floor)
                    report "INVARIANTE VIOLADA: e0_floor fora de 0..32" severity failure;
                assert is_valid_floor(e1_floor)
                    report "INVARIANTE VIOLADA: e1_floor fora de 0..32" severity failure;
                assert is_valid_floor(e2_floor)
                    report "INVARIANTE VIOLADA: e2_floor fora de 0..32" severity failure;

                -- Nunca entrar em OUT_OF_SERVICE na simulacao normal
                assert e0_state /= OUT_OF_SERVICE and e1_state /= OUT_OF_SERVICE and e2_state /= OUT_OF_SERVICE
                    report "INVARIANTE VIOLADA: elevador entrou em OUT_OF_SERVICE" severity failure;

                -- Velocidade maxima: 1 andar por ciclo
                assert to_integer(floor_distance(e0_floor, v_prev_e0)) <= 1
                    report "INVARIANTE VIOLADA: E0 saltou mais de 1 andar em 1 ciclo" severity failure;
                assert to_integer(floor_distance(e1_floor, v_prev_e1)) <= 1
                    report "INVARIANTE VIOLADA: E1 saltou mais de 1 andar em 1 ciclo" severity failure;
                assert to_integer(floor_distance(e2_floor, v_prev_e2)) <= 1
                    report "INVARIANTE VIOLADA: E2 saltou mais de 1 andar em 1 ciclo" severity failure;

                -- Exclusividade mutua das atribuicoes do escalonador
                v_asgn_cnt := 0;
                if e0_assign_valid = '1' then v_asgn_cnt := v_asgn_cnt + 1; end if;
                if e1_assign_valid = '1' then v_asgn_cnt := v_asgn_cnt + 1; end if;
                if e2_assign_valid = '1' then v_asgn_cnt := v_asgn_cnt + 1; end if;
                assert v_asgn_cnt <= 1
                    report "INVARIANTE VIOLADA: mais de um assign_valid ativo no mesmo ciclo"
                    severity failure;

                -- Limites de chamadas externas
                assert hall_up_pending(MAX_FLOOR) = '0'
                    report "INVARIANTE VIOLADA: hall_up_pending(32) ativo" severity failure;
                assert hall_down_pending(0) = '0'
                    report "INVARIANTE VIOLADA: hall_down_pending(0) ativo" severity failure;

                v_prev_e0 := e0_floor;
                v_prev_e1 := e1_floor;
                v_prev_e2 := e2_floor;
            end if;
        end if;
    end process p_invariants;

    -- Sequencia principal cobrindo TODOS os 12 cenarios obrigatorios
    p_stim : process

        procedure tick(constant n : positive := 1) is
        begin
            for i in 1 to n loop
                wait until rising_edge(clk);
                wait for 1 ns;
            end loop;
        end procedure tick;

        procedure apply_reset is
        begin
            rst                <= '1';
            e0_local_req_valid <= '0';
            e0_local_req_floor <= (others => '0');
            e1_local_req_valid <= '0';
            e1_local_req_floor <= (others => '0');
            e2_local_req_valid <= '0';
            e2_local_req_floor <= (others => '0');
            hall_call_up       <= (others => '0');
            hall_call_down     <= (others => '0');
            tick(2);
            rst <= '0';
            wait for 1 ns;
        end procedure apply_reset;

        procedure pulse_local_req(
            constant elev : integer range 0 to NUM_ELEVATORS - 1;
            constant fl   : natural range 0 to 63
        ) is
        begin
            case elev is
                when 0 =>
                    e0_local_req_valid <= '1';
                    e0_local_req_floor <= to_unsigned(fl, FLOOR_BITS);
                when 1 =>
                    e1_local_req_valid <= '1';
                    e1_local_req_floor <= to_unsigned(fl, FLOOR_BITS);
                when 2 =>
                    e2_local_req_valid <= '1';
                    e2_local_req_floor <= to_unsigned(fl, FLOOR_BITS);
            end case;
            tick(1);
            e0_local_req_valid <= '0';
            e1_local_req_valid <= '0';
            e2_local_req_valid <= '0';
            e0_local_req_floor <= (others => '0');
            e1_local_req_floor <= (others => '0');
            e2_local_req_floor <= (others => '0');
        end procedure pulse_local_req;

        procedure wait_all_idle(constant max_cycles : positive := 120) is
            variable v_done : boolean := false;
        begin
            for c in 1 to max_cycles loop
                if e0_state = IDLE and e1_state = IDLE and e2_state = IDLE and
                   e0_pending = ZERO_REQS and e1_pending = ZERO_REQS and e2_pending = ZERO_REQS and
                   hall_up_pending = ZERO_REQS and hall_down_pending = ZERO_REQS then
                    v_done := true;
                    exit;
                end if;
                tick(1);
            end loop;

            assert v_done
                report "TIMEOUT esperando todos os elevadores retornarem a IDLE sem pendencias"
                severity failure;
        end procedure wait_all_idle;

        -- Posiciona os 3 elevadores em andares desejados a partir do reset e aguarda IDLE
        procedure position_elevators(
            constant f0 : floor_int_t;
            constant f1 : floor_int_t;
            constant f2 : floor_int_t
        ) is
        begin
            apply_reset;
            if f0 > 0 then
                e0_local_req_valid <= '1';
                e0_local_req_floor <= to_unsigned(f0, FLOOR_BITS);
            end if;
            if f1 > 0 then
                e1_local_req_valid <= '1';
                e1_local_req_floor <= to_unsigned(f1, FLOOR_BITS);
            end if;
            if f2 > 0 then
                e2_local_req_valid <= '1';
                e2_local_req_floor <= to_unsigned(f2, FLOOR_BITS);
            end if;
            tick(1);
            e0_local_req_valid <= '0';
            e1_local_req_valid <= '0';
            e2_local_req_valid <= '0';
            e0_local_req_floor <= (others => '0');
            e1_local_req_floor <= (others => '0');
            e2_local_req_floor <= (others => '0');

            wait_all_idle(100);

            assert to_integer(e0_floor) = f0 and
                   to_integer(e1_floor) = f1 and
                   to_integer(e2_floor) = f2
                report "ERRO ao posicionar elevadores nas posicoes iniciais"
                severity failure;
        end procedure position_elevators;

        procedure wait_elev_service(
            constant elev           : integer range 0 to NUM_ELEVATORS - 1;
            constant expected_floor : floor_int_t;
            constant max_cycles     : positive := 80
        ) is
            variable v_done_sig : std_logic;
            variable v_fl_sig   : floor_code_t;
            variable v_found    : boolean := false;
        begin
            for c in 1 to max_cycles loop
                case elev is
                    when 0 => v_done_sig := e0_service_done; v_fl_sig := e0_serviced_floor;
                    when 1 => v_done_sig := e1_service_done; v_fl_sig := e1_serviced_floor;
                    when 2 => v_done_sig := e2_service_done; v_fl_sig := e2_serviced_floor;
                end case;

                if v_done_sig = '1' then
                    assert to_integer(v_fl_sig) = expected_floor
                        report "ERRO: E" & integer'image(elev) & " atendeu andar " &
                               integer'image(to_integer(v_fl_sig)) & ", esperado " &
                               integer'image(expected_floor)
                        severity failure;
                    v_found := true;
                    exit;
                end if;
                tick(1);
            end loop;

            assert v_found
                report "TIMEOUT esperando E" & integer'image(elev) &
                       " atender andar " & integer'image(expected_floor)
                severity failure;
        end procedure wait_elev_service;

        procedure wait_for_assignment(
            variable assigned_elev : out integer range 0 to NUM_ELEVATORS - 1;
            variable assigned_fl   : out floor_int_t;
            variable assigned_dir  : out direction_t;
            constant max_cycles    : positive := 15
        ) is
            variable v_found : boolean := false;
        begin
            assigned_elev := 0;
            assigned_fl   := 0;
            assigned_dir  := DIR_IDLE;

            for c in 1 to max_cycles loop
                if e0_assign_valid = '1' or e1_assign_valid = '1' or e2_assign_valid = '1' then
                    if e0_assign_valid = '1' then
                        assigned_elev := 0;
                    elsif e1_assign_valid = '1' then
                        assigned_elev := 1;
                    else
                        assigned_elev := 2;
                    end if;
                    assigned_fl  := to_integer(assign_floor);
                    assigned_dir := assign_direction;
                    v_found      := true;
                    exit;
                end if;
                tick(1);
            end loop;

            assert v_found
                report "TIMEOUT esperando atribuicao do escalonador global"
                severity failure;
        end procedure wait_for_assignment;

        variable v_elev             : integer range 0 to NUM_ELEVATORS - 1;
        variable v_fl               : floor_int_t;
        variable v_dir              : direction_t;
        variable v_door_cycles      : natural range 0 to 20;
        variable v_seen_up3         : boolean;
        variable v_seen_down11      : boolean;
        variable v_seen_up19        : boolean;
        variable v_seen_down27      : boolean;
        variable v_floor30_serviced : boolean;
        variable v_floor30_cycles   : natural range 0 to 500;
        variable v_injected_rounds  : natural range 0 to 20;

    begin
        report "==================================================================";
        report "INICIO DA VALIDACAO INTEGRADA: tb_building_controller (12 Cenarios)";
        report "==================================================================";

        ------------------------------------------------------------------------
        -- CENARIO 1: Inicializacao apos reset
        ------------------------------------------------------------------------
        report "[Cenario 1] Inicializacao apos reset...";
        apply_reset;

        assert to_integer(e0_floor) = 0 and to_integer(e1_floor) = 0 and to_integer(e2_floor) = 0
            report "Cenario 1 FALHOU: todos os elevadores devem iniciar no andar 0" severity failure;
        assert e0_state = IDLE and e1_state = IDLE and e2_state = IDLE
            report "Cenario 1 FALHOU: todos os elevadores devem iniciar em IDLE" severity failure;
        assert e0_direction = DIR_IDLE and e1_direction = DIR_IDLE and e2_direction = DIR_IDLE
            report "Cenario 1 FALHOU: todas as direcoes devem iniciar em DIR_IDLE" severity failure;
        assert e0_pending = ZERO_REQS and e1_pending = ZERO_REQS and e2_pending = ZERO_REQS
            report "Cenario 1 FALHOU: pendencias locais devem estar zeradas" severity failure;
        assert hall_up_pending = ZERO_REQS and hall_down_pending = ZERO_REQS
            report "Cenario 1 FALHOU: pendencias globais devem estar zeradas" severity failure;
        assert e0_assign_valid = '0' and e1_assign_valid = '0' and e2_assign_valid = '0'
            report "Cenario 1 FALHOU: nenhuma atribuicao pode estar ativa" severity failure;
        report "[Cenario 1] PASSOU.";

        ------------------------------------------------------------------------
        -- CENARIO 2: Solicitacao local simples (E0 -> andar 10)
        ------------------------------------------------------------------------
        report "[Cenario 2] Solicitacao local simples (E0 -> andar 10)...";
        apply_reset;
        pulse_local_req(0, 10);

        wait_elev_service(0, 10, 30);

        -- Valida exatamente DOOR_OPEN_TIME ciclos em DOOR_OPEN
        v_door_cycles := 0;
        tick(1);
        while e0_state = DOOR_OPEN loop
            v_door_cycles := v_door_cycles + 1;
            tick(1);
            exit when v_door_cycles = 20;
        end loop;
        assert v_door_cycles = DOOR_OPEN_TIME
            report "Cenario 2 FALHOU: tempo em DOOR_OPEN incorreto" severity failure;

        wait_all_idle(20);
        assert to_integer(e0_floor) = 10 and to_integer(e1_floor) = 0 and to_integer(e2_floor) = 0
            report "Cenario 2 FALHOU: posicoes finais inesperadas" severity failure;
        report "[Cenario 2] PASSOU.";

        ------------------------------------------------------------------------
        -- CENARIO 3: Multiplas solicitacoes locais (E0 no 0 -> 5, 12, 20)
        ------------------------------------------------------------------------
        report "[Cenario 3] Multiplas solicitacoes locais (E0: 0 -> 5, 12, 20)...";
        apply_reset;
        pulse_local_req(0, 20);
        pulse_local_req(0, 5);
        pulse_local_req(0, 12);

        wait_elev_service(0, 5, 30);
        tick(1);
        wait_elev_service(0, 12, 30);
        tick(1);
        wait_elev_service(0, 20, 30);
        tick(1);

        wait_all_idle(20);
        assert to_integer(e0_floor) = 20
            report "Cenario 3 FALHOU: E0 deveria encerrar no andar 20" severity failure;
        report "[Cenario 3] PASSOU.";

        ------------------------------------------------------------------------
        -- CENARIO 4: Direcoes opostas (E1 no 15 subindo -> 22 e 8; atende 22, depois 8)
        ------------------------------------------------------------------------
        report "[Cenario 4] Direcoes opostas (E1 no 15 subindo -> 22, depois 8)...";
        apply_reset;
        pulse_local_req(1, 15);
        wait_elev_service(1, 15, 30);
        tick(1); -- DOOR_OPEN no 15 com e1_direction = DIR_UP

        assert e1_state = DOOR_OPEN and e1_direction = DIR_UP
            report "Cenario 4 FALHOU: pre-condicao de E1 em DOOR_OPEN subindo no 15" severity failure;

        pulse_local_req(1, 8);
        pulse_local_req(1, 22);

        wait_elev_service(1, 22, 30);
        assert e1_direction = DIR_UP
            report "Cenario 4 FALHOU: E1 deveria estar subindo ao atender 22" severity failure;
        tick(1);

        wait_elev_service(1, 8, 40);
        assert e1_direction = DIR_DOWN
            report "Cenario 4 FALHOU: E1 deveria estar descendo ao atender 8" severity failure;
        tick(1);

        wait_all_idle(20);
        assert to_integer(e1_floor) = 8
            report "Cenario 4 FALHOU: E1 deveria encerrar no andar 8" severity failure;
        report "[Cenario 4] PASSOU.";

        ------------------------------------------------------------------------
        -- CENARIO 5: Chamada global no mesmo andar (E0 parado no 7 + subida no 7)
        ------------------------------------------------------------------------
        report "[Cenario 5] Chamada global no mesmo andar (E0 IDLE no 7 + up(7))...";
        position_elevators(7, 0, 0);

        hall_call_up(7) <= '1';
        tick(1);
        hall_call_up(7) <= '0';

        wait_for_assignment(v_elev, v_fl, v_dir);
        assert v_elev = 0 and v_fl = 7 and v_dir = DIR_UP
            report "Cenario 5 FALHOU: esperado E0 atribuido para up(7)" severity failure;

        wait_elev_service(0, 7, 10);
        tick(1);
        assert hall_up_pending(7) = '0'
            report "Cenario 5 FALHOU: hall_up_pending(7) nao foi limpa apos atendimento" severity failure;

        wait_all_idle(20);
        assert to_integer(e0_floor) = 7 and to_integer(e1_floor) = 0 and to_integer(e2_floor) = 0
            report "Cenario 5 FALHOU: apenas E0 deveria atender no proprio andar 7" severity failure;
        report "[Cenario 5] PASSOU.";

        ------------------------------------------------------------------------
        -- CENARIO 6: Escolha por proximidade (E0=2, E1=15, E2=28 parados; up(12) -> E1)
        ------------------------------------------------------------------------
        report "[Cenario 6] Escolha por proximidade (E0=2, E1=15, E2=28 parados; up(12) -> E1)...";
        position_elevators(2, 15, 28);

        hall_call_up(12) <= '1';
        tick(1);
        hall_call_up(12) <= '0';

        wait_for_assignment(v_elev, v_fl, v_dir);
        assert v_elev = 1 and v_fl = 12 and v_dir = DIR_UP
            report "Cenario 6 FALHOU: esperado E1 atribuido para up(12), obtido E" &
                   integer'image(v_elev) severity failure;

        wait_elev_service(1, 12, 20);
        tick(1);
        assert hall_up_pending(12) = '0'
            report "Cenario 6 FALHOU: hall_up_pending(12) nao foi limpa" severity failure;

        wait_all_idle(20);
        assert to_integer(e0_floor) = 2 and to_integer(e1_floor) = 12 and to_integer(e2_floor) = 28
            report "Cenario 6 FALHOU: somente E1 deveria se mover ate o 12" severity failure;
        report "[Cenario 6] PASSOU.";

        ------------------------------------------------------------------------
        -- CENARIO 7: Escolha por direcao (E0=4 subindo, E1=14 descendo, E2=25 parado; up(9) -> E0)
        ------------------------------------------------------------------------
        report "[Cenario 7] Escolha por direcao (E0=4 subindo, E1=14 descendo, E2=25 IDLE; up(9) -> E0)...";
        position_elevators(0, 18, 25);

        -- Dispara E0 (0 -> 20) e E1 (18 -> 2) no mesmo ciclo; E2 permanece no 25
        e0_local_req_valid <= '1';
        e0_local_req_floor <= to_unsigned(20, FLOOR_BITS);
        e1_local_req_valid <= '1';
        e1_local_req_floor <= to_unsigned(2, FLOOR_BITS);
        tick(1);
        e0_local_req_valid <= '0';
        e1_local_req_valid <= '0';

        -- Aguarda E0 chegar ao andar 2 (E1 no 16); 2 ciclos depois (no ST_ASSIGN) teremos E0=4 e E1=14!
        for c in 1 to 10 loop
            exit when to_integer(e0_floor) = 2 and e0_state = MOVING_UP;
            tick(1);
        end loop;

        hall_call_up(9) <= '1';
        tick(1);
        hall_call_up(9) <= '0';

        wait_for_assignment(v_elev, v_fl, v_dir);
        assert to_integer(e0_floor) = 4 and e0_state = MOVING_UP and
               to_integer(e1_floor) = 14 and e1_state = MOVING_DOWN and
               to_integer(e2_floor) = 25 and e2_state = IDLE
            report "Cenario 7 FALHOU: estado no instante da atribuicao divergiu do esperado"
            severity failure;
        assert v_elev = 0 and v_fl = 9 and v_dir = DIR_UP
            report "Cenario 7 FALHOU: esperado E0 atribuido para up(9), obtido E" &
                   integer'image(v_elev) severity failure;

        -- E0 deve interceptar e atender 9 no caminho para o 20!
        wait_elev_service(0, 9, 20);
        tick(1);
        assert hall_up_pending(9) = '0'
            report "Cenario 7 FALHOU: hall_up_pending(9) nao foi limpa apos atendimento de E0"
            severity failure;

        wait_all_idle(60);
        assert to_integer(e0_floor) = 20 and to_integer(e1_floor) = 2 and to_integer(e2_floor) = 25
            report "Cenario 7 FALHOU: destinos finais deveriam ser E0=20, E1=2, E2=25"
            severity failure;
        report "[Cenario 7] PASSOU.";

        ------------------------------------------------------------------------
        -- CENARIO 8: Chamadas concorrentes (up(3), down(11), up(19), down(27) em paralelo)
        ------------------------------------------------------------------------
        report "[Cenario 8] Chamadas concorrentes (up(3), down(11), up(19), down(27))...";
        position_elevators(0, 15, 30);

        hall_call_up(3)    <= '1';
        hall_call_down(11) <= '1';
        hall_call_up(19)   <= '1';
        hall_call_down(27) <= '1';
        tick(1);
        hall_call_up       <= (others => '0');
        hall_call_down     <= (others => '0');

        v_seen_up3    := false;
        v_seen_down11 := false;
        v_seen_up19   := false;
        v_seen_down27 := false;

        -- Verifica as 4 atribuicoes sem duplicacao
        for i in 1 to 4 loop
            wait_for_assignment(v_elev, v_fl, v_dir);
            if v_fl = 3 and v_dir = DIR_UP then
                assert not v_seen_up3 report "Cenario 8 FALHOU: up(3) duplicada" severity failure;
                v_seen_up3 := true;
            elsif v_fl = 11 and v_dir = DIR_DOWN then
                assert not v_seen_down11 report "Cenario 8 FALHOU: down(11) duplicada" severity failure;
                v_seen_down11 := true;
            elsif v_fl = 19 and v_dir = DIR_UP then
                assert not v_seen_up19 report "Cenario 8 FALHOU: up(19) duplicada" severity failure;
                v_seen_up19 := true;
            elsif v_fl = 27 and v_dir = DIR_DOWN then
                assert not v_seen_down27 report "Cenario 8 FALHOU: down(27) duplicada" severity failure;
                v_seen_down27 := true;
            else
                assert false report "Cenario 8 FALHOU: atribuicao inesperada" severity failure;
            end if;
            tick(1);
        end loop;

        assert v_seen_up3 and v_seen_down11 and v_seen_up19 and v_seen_down27
            report "Cenario 8 FALHOU: nem todas as 4 chamadas foram atribuidas" severity failure;

        wait_all_idle(80);
        report "[Cenario 8] PASSOU.";

        ------------------------------------------------------------------------
        -- CENARIO 9: Empate entre elevadores (E0=8, E1=12 parados; chamada no 10 -> E0)
        ------------------------------------------------------------------------
        report "[Cenario 9] Empate entre elevadores (E0=8, E1=12 parados; up(10) -> E0)...";
        position_elevators(8, 12, 25);

        hall_call_up(10) <= '1';
        tick(1);
        hall_call_up(10) <= '0';

        wait_for_assignment(v_elev, v_fl, v_dir);
        assert v_elev = 0 and v_fl = 10 and v_dir = DIR_UP
            report "Cenario 9 FALHOU: empate E0=8 vs E1=12 no 10 deveria escolher E0, obtido E" &
                   integer'image(v_elev) severity failure;

        wait_elev_service(0, 10, 20);
        tick(1);
        wait_all_idle(20);
        assert to_integer(e0_floor) = 10 and to_integer(e1_floor) = 12 and to_integer(e2_floor) = 25
            report "Cenario 9 FALHOU: somente E0 deveria atender o andar 10" severity failure;
        report "[Cenario 9] PASSOU.";

        ------------------------------------------------------------------------
        -- CENARIO 10: Limites de andar e invalidos (0, 32, 33..63, down(0), up(32))
        ------------------------------------------------------------------------
        report "[Cenario 10] Limites de andar e codigos/chamadas invalidas...";
        apply_reset;

        -- Codigos locais invalidos (33, 45, 63) e chamadas globais invalidas (down(0), up(32))
        e0_local_req_valid <= '1'; e0_local_req_floor <= to_unsigned(33, FLOOR_BITS);
        e1_local_req_valid <= '1'; e1_local_req_floor <= to_unsigned(45, FLOOR_BITS);
        e2_local_req_valid <= '1'; e2_local_req_floor <= to_unsigned(63, FLOOR_BITS);
        hall_call_down(0)  <= '1';
        hall_call_up(32)   <= '1';
        tick(1);
        e0_local_req_valid <= '0';
        e1_local_req_valid <= '0';
        e2_local_req_valid <= '0';
        hall_call_down(0)  <= '0';
        hall_call_up(32)   <= '0';

        assert e0_invalid_local_req = '1' and e1_invalid_local_req = '1' and e2_invalid_local_req = '1'
            report "Cenario 10 FALHOU: codigos 33, 45 e 63 deveriam ativar invalid_local_req"
            severity failure;
        assert e0_pending = ZERO_REQS and e1_pending = ZERO_REQS and e2_pending = ZERO_REQS
            report "Cenario 10 FALHOU: codigos invalidos nao podem alterar pendencias locais"
            severity failure;
        assert hall_up_pending = ZERO_REQS and hall_down_pending = ZERO_REQS
            report "Cenario 10 FALHOU: down(0) e up(32) devem ser ignorados"
            severity failure;

        tick(3);
        assert to_integer(e0_floor) = 0 and e0_state = IDLE
            report "Cenario 10 FALHOU: elevador nao pode sair do 0 com comandos invalidos"
            severity failure;

        -- Leva E0 ao limite superior (andar 32) e tenta comandos invalidos no topo
        pulse_local_req(0, 32);
        wait_elev_service(0, 32, 50);
        tick(1);
        wait_all_idle(20);
        assert to_integer(e0_floor) = 32
            report "Cenario 10 FALHOU: E0 deveria estar no andar 32" severity failure;

        e0_local_req_valid <= '1'; e0_local_req_floor <= to_unsigned(33, FLOOR_BITS);
        hall_call_up(32)   <= '1';
        tick(1);
        e0_local_req_valid <= '0';
        hall_call_up(32)   <= '0';

        assert e0_invalid_local_req = '1'
            report "Cenario 10 FALHOU: codigo 33 no topo deveria sinalizar invalid_local_req"
            severity failure;
        tick(3);
        assert to_integer(e0_floor) = 32 and e0_state = IDLE and hall_up_pending = ZERO_REQS
            report "Cenario 10 FALHOU: E0 nao pode ultrapassar o andar 32" severity failure;
        report "[Cenario 10] PASSOU.";

        ------------------------------------------------------------------------
        -- CENARIO 11: Sobrecarga dinamica (novos pedidos locais e globais durante deslocamento)
        ------------------------------------------------------------------------
        report "[Cenario 11] Sobrecarga dinamica durante deslocamento...";
        apply_reset;

        -- Dispara viagens iniciais para os 3 elevadores
        e0_local_req_valid <= '1'; e0_local_req_floor <= to_unsigned(25, FLOOR_BITS);
        e1_local_req_valid <= '1'; e1_local_req_floor <= to_unsigned(18, FLOOR_BITS);
        e2_local_req_valid <= '1'; e2_local_req_floor <= to_unsigned(30, FLOOR_BITS);
        tick(1);
        e0_local_req_valid <= '0';
        e1_local_req_valid <= '0';
        e2_local_req_valid <= '0';

        -- Quando E0 passar pelo andar 5 (em movimento), injeta pedidos locais e globais novos
        for c in 1 to 15 loop
            exit when to_integer(e0_floor) = 5 and e0_state = MOVING_UP;
            tick(1);
        end loop;
        assert e0_state = MOVING_UP and e1_state = MOVING_UP and e2_state = MOVING_UP
            report "Cenario 11 FALHOU: os 3 elevadores deveriam estar em MOVING_UP" severity failure;

        e0_local_req_valid <= '1'; e0_local_req_floor <= to_unsigned(10, FLOOR_BITS);
        hall_call_up(14)   <= '1';
        hall_call_down(22) <= '1';
        tick(1);
        e0_local_req_valid <= '0';
        hall_call_up(14)   <= '0';
        hall_call_down(22) <= '0';

        -- Mais alguns ciclos depois, injeta pedido em sentido oposto em E1 e nova chamada global
        tick(6);
        e1_local_req_valid <= '1'; e1_local_req_floor <= to_unsigned(4, FLOOR_BITS);
        hall_call_down(7)  <= '1';
        tick(1);
        e1_local_req_valid <= '0';
        hall_call_down(7)  <= '0';

        -- Todos os pedidos (iniciais + dinamicos) devem ser atendidos completamente
        wait_all_idle(160);
        report "[Cenario 11] PASSOU.";

        ------------------------------------------------------------------------
        -- CENARIO 12: Ausencia de starvation (andar 30 vs chamadas repetidas entre 2 e 8)
        ------------------------------------------------------------------------
        report "[Cenario 12] Ausencia de starvation (andar 30 vs chamadas repetidas entre 2 e 8)...";
        position_elevators(2, 5, 8);

        -- Injeta chamada distante no andar 30 junto com rajada de chamadas entre 2 e 8
        hall_call_down(30) <= '1';
        hall_call_up(2)    <= '1';
        hall_call_up(4)    <= '1';
        hall_call_up(6)    <= '1';
        hall_call_down(8)  <= '1';
        tick(1);
        hall_call_up       <= (others => '0');
        hall_call_down     <= (others => '0');

        v_floor30_serviced := false;
        v_floor30_cycles   := 0;
        v_injected_rounds  := 0;

        -- Mantem chamadas repetidas chegando entre 2 e 8 enquanto aguarda o atendimento do 30
        for c in 1 to 180 loop
            v_floor30_cycles := c;

            if (e0_service_done = '1' and to_integer(e0_serviced_floor) = 30) or
               (e1_service_done = '1' and to_integer(e1_serviced_floor) = 30) or
               (e2_service_done = '1' and to_integer(e2_serviced_floor) = 30) then
                v_floor30_serviced := true;
            end if;

            -- A cada 8 ciclos (ate 6 rodadas), reinjeta trafego pesado entre andares 2 e 8
            if (not v_floor30_serviced) and (c mod 8 = 0) and (v_injected_rounds < 6) then
                v_injected_rounds := v_injected_rounds + 1;
                hall_call_up(3)   <= '1';
                hall_call_down(5) <= '1';
                hall_call_up(7)   <= '1';
                tick(1);
                hall_call_up(3)   <= '0';
                hall_call_down(5) <= '0';
                hall_call_up(7)   <= '0';
            else
                tick(1);
            end if;

            exit when v_floor30_serviced and hall_down_pending(30) = '0';
        end loop;

        assert v_floor30_serviced and hall_down_pending(30) = '0'
            report "Cenario 12 FALHOU: chamada no andar 30 sofreu starvation!"
            severity failure;

        report "[Cenario 12] Andar 30 atendido com sucesso em " &
               integer'image(v_floor30_cycles) & " ciclos (sem starvation).";

        -- Aguarda conclusao limpa de todas as demais chamadas entre 2 e 8
        wait_all_idle(120);
        report "[Cenario 12] PASSOU.";

        report "==================================================================";
        report "TODOS OS 12 CENARIOS OBRIGATORIOS DE tb_building_controller PASSARAM!";
        report "==================================================================";

        sim_done <= true;
        wait;
    end process p_stim;

end architecture sim;
