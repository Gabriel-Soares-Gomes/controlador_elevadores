library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity tb_global_scheduler is
end entity tb_global_scheduler;

architecture sim of tb_global_scheduler is

    constant CLK_PERIOD : time := 10 ns;
    constant ZERO_REQS  : request_vector_t := (others => '0');

    signal clk               : std_logic        := '0';
    signal rst               : std_logic        := '0';
    signal hall_call_up      : request_vector_t := (others => '0');
    signal hall_call_down    : request_vector_t := (others => '0');

    signal e0_floor          : floor_code_t     := (others => '0');
    signal e1_floor          : floor_code_t     := (others => '0');
    signal e2_floor          : floor_code_t     := (others => '0');
    signal e0_direction      : direction_t      := DIR_IDLE;
    signal e1_direction      : direction_t      := DIR_IDLE;
    signal e2_direction      : direction_t      := DIR_IDLE;
    signal e0_state          : elevator_state_t := IDLE;
    signal e1_state          : elevator_state_t := IDLE;
    signal e2_state          : elevator_state_t := IDLE;

    signal e0_service_done   : std_logic        := '0';
    signal e1_service_done   : std_logic        := '0';
    signal e2_service_done   : std_logic        := '0';
    signal e0_serviced_floor : floor_code_t     := (others => '0');
    signal e1_serviced_floor : floor_code_t     := (others => '0');
    signal e2_serviced_floor : floor_code_t     := (others => '0');

    signal e0_assign_valid   : std_logic;
    signal e1_assign_valid   : std_logic;
    signal e2_assign_valid   : std_logic;
    signal assign_floor      : floor_code_t;
    signal assign_direction  : direction_t;
    signal hall_up_pending   : request_vector_t;
    signal hall_down_pending : request_vector_t;

    signal sim_done          : boolean := false;

begin

    -- Instancia sob teste (UUT)
    uut : entity work.global_scheduler
        port map (
            clk               => clk,
            rst               => rst,
            hall_call_up      => hall_call_up,
            hall_call_down    => hall_call_down,
            e0_floor          => e0_floor,
            e1_floor          => e1_floor,
            e2_floor          => e2_floor,
            e0_direction      => e0_direction,
            e1_direction      => e1_direction,
            e2_direction      => e2_direction,
            e0_state          => e0_state,
            e1_state          => e1_state,
            e2_state          => e2_state,
            e0_service_done   => e0_service_done,
            e1_service_done   => e1_service_done,
            e2_service_done   => e2_service_done,
            e0_serviced_floor => e0_serviced_floor,
            e1_serviced_floor => e1_serviced_floor,
            e2_serviced_floor => e2_serviced_floor,
            e0_assign_valid   => e0_assign_valid,
            e1_assign_valid   => e1_assign_valid,
            e2_assign_valid   => e2_assign_valid,
            assign_floor      => assign_floor,
            assign_direction  => assign_direction,
            hall_up_pending   => hall_up_pending,
            hall_down_pending => hall_down_pending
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

    -- Monitor continuo de invariantes globais
    p_invariants : process(clk)
        variable v_active_cnt : natural range 0 to 3;
    begin
        if rising_edge(clk) then
            if rst = '0' then
                v_active_cnt := 0;
                if e0_assign_valid = '1' then v_active_cnt := v_active_cnt + 1; end if;
                if e1_assign_valid = '1' then v_active_cnt := v_active_cnt + 1; end if;
                if e2_assign_valid = '1' then v_active_cnt := v_active_cnt + 1; end if;

                assert v_active_cnt <= 1
                    report "INVARIANTE VIOLADA: mais de um assign_valid ativo no mesmo ciclo!"
                    severity failure;

                assert not (e0_assign_valid = '1' and e0_state = OUT_OF_SERVICE)
                    report "INVARIANTE VIOLADA: atribuicao enviada para E0 em OUT_OF_SERVICE!"
                    severity failure;
                assert not (e1_assign_valid = '1' and e1_state = OUT_OF_SERVICE)
                    report "INVARIANTE VIOLADA: atribuicao enviada para E1 em OUT_OF_SERVICE!"
                    severity failure;
                assert not (e2_assign_valid = '1' and e2_state = OUT_OF_SERVICE)
                    report "INVARIANTE VIOLADA: atribuicao enviada para E2 em OUT_OF_SERVICE!"
                    severity failure;

                assert hall_up_pending(MAX_FLOOR) = '0'
                    report "INVARIANTE VIOLADA: hall_up_pending(32) deveria ser sempre 0!"
                    severity failure;
                assert hall_down_pending(0) = '0'
                    report "INVARIANTE VIOLADA: hall_down_pending(0) deveria ser sempre 0!"
                    severity failure;
            end if;
        end if;
    end process p_invariants;

    -- Sequencia de testes unitarios do escalonador global
    p_stim : process

        procedure tick(constant n : positive := 1) is
        begin
            for i in 1 to n loop
                wait until rising_edge(clk);
                wait for 1 ns;
            end loop;
        end procedure tick;

        procedure set_elevators(
            constant f0 : floor_int_t; constant s0 : elevator_state_t; constant d0 : direction_t;
            constant f1 : floor_int_t; constant s1 : elevator_state_t; constant d1 : direction_t;
            constant f2 : floor_int_t; constant s2 : elevator_state_t; constant d2 : direction_t
        ) is
        begin
            e0_floor     <= to_unsigned(f0, FLOOR_BITS);
            e0_state     <= s0;
            e0_direction <= d0;

            e1_floor     <= to_unsigned(f1, FLOOR_BITS);
            e1_state     <= s1;
            e1_direction <= d1;

            e2_floor     <= to_unsigned(f2, FLOOR_BITS);
            e2_state     <= s2;
            e2_direction <= d2;
        end procedure set_elevators;

        procedure apply_reset is
        begin
            rst               <= '1';
            hall_call_up      <= (others => '0');
            hall_call_down    <= (others => '0');
            e0_service_done   <= '0';
            e1_service_done   <= '0';
            e2_service_done   <= '0';
            e0_serviced_floor <= (others => '0');
            e1_serviced_floor <= (others => '0');
            e2_serviced_floor <= (others => '0');
            set_elevators(0, IDLE, DIR_IDLE, 0, IDLE, DIR_IDLE, 0, IDLE, DIR_IDLE);
            tick(2);
            rst <= '0';
            wait for 1 ns;
        end procedure apply_reset;

        procedure wait_for_assignment(
            variable assigned_elev  : out integer range 0 to NUM_ELEVATORS - 1;
            variable assigned_fl    : out floor_int_t;
            variable assigned_dir   : out direction_t;
            constant max_cycles     : positive := 10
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
                report "TIMEOUT esperando atribuicao do escalonador global!"
                severity failure;
        end procedure wait_for_assignment;

        variable v_elev : integer range 0 to NUM_ELEVATORS - 1;
        variable v_fl   : floor_int_t;
        variable v_dir  : direction_t;

        variable v_seen_up3    : boolean;
        variable v_seen_down11 : boolean;
        variable v_seen_up19   : boolean;
        variable v_seen_down27 : boolean;

    begin
        report "==========================================================";
        report "INICIO DOS TESTES UNITARIOS: tb_global_scheduler";
        report "==========================================================";

        ------------------------------------------------------------------------
        -- TESTE 1: Inicializacao apos reset
        ------------------------------------------------------------------------
        report "[Teste 1] Reset sincrono...";
        apply_reset;

        assert hall_up_pending = ZERO_REQS and hall_down_pending = ZERO_REQS
            report "Teste 1 FALHOU: pendencias deveriam estar zeradas apos reset"
            severity failure;
        assert e0_assign_valid = '0' and e1_assign_valid = '0' and e2_assign_valid = '0'
            report "Teste 1 FALHOU: nenhum assign_valid pode estar ativo apos reset"
            severity failure;
        report "[Teste 1] PASSOU.";

        ------------------------------------------------------------------------
        -- TESTE 2: Regra 1 - Mesmo andar em IDLE (Cenario 5)
        ------------------------------------------------------------------------
        report "[Teste 2] Regra 1 - Chamada no mesmo andar (E0 IDLE no 7, up(7))...";
        apply_reset;
        set_elevators(
            7,  IDLE, DIR_IDLE,
            0,  IDLE, DIR_IDLE,
            15, IDLE, DIR_IDLE
        );
        hall_call_up(7) <= '1';
        tick(1);
        hall_call_up(7) <= '0';

        wait_for_assignment(v_elev, v_fl, v_dir);
        assert v_elev = 0 and v_fl = 7 and v_dir = DIR_UP
            report "Teste 2 FALHOU: esperado E0 no andar 7 DIR_UP, obtido E" &
                   integer'image(v_elev) & " andar " & integer'image(v_fl)
            severity failure;
        report "[Teste 2] PASSOU.";

        ------------------------------------------------------------------------
        -- TESTE 3: Regra 3 - Proximidade (Cenario 6)
        ------------------------------------------------------------------------
        report "[Teste 3] Regra 3 - Proximidade (E0=2, E1=15, E2=28 parados; up(12) -> E1)...";
        apply_reset;
        set_elevators(
            2,  IDLE, DIR_IDLE,
            15, IDLE, DIR_IDLE,
            28, IDLE, DIR_IDLE
        );
        hall_call_up(12) <= '1';
        tick(1);
        hall_call_up(12) <= '0';

        wait_for_assignment(v_elev, v_fl, v_dir);
        assert v_elev = 1 and v_fl = 12 and v_dir = DIR_UP
            report "Teste 3 FALHOU: esperado E1 (mais proximo), obtido E" &
                   integer'image(v_elev)
            severity failure;
        report "[Teste 3] PASSOU.";

        ------------------------------------------------------------------------
        -- TESTE 4: Regra 2 - Direcao compativel (Cenario 7 + caso ja passou)
        ------------------------------------------------------------------------
        report "[Teste 4] Regra 2 - Direcao compativel (E0=4 subindo, E1=14 descendo, E2=25 IDLE; up(9) -> E0)...";
        apply_reset;
        set_elevators(
            4,  MOVING_UP,   DIR_UP,
            14, MOVING_DOWN, DIR_DOWN,
            25, IDLE,        DIR_IDLE
        );
        hall_call_up(9) <= '1';
        tick(1);
        hall_call_up(9) <= '0';

        wait_for_assignment(v_elev, v_fl, v_dir);
        assert v_elev = 0 and v_fl = 9 and v_dir = DIR_UP
            report "Teste 4a FALHOU: esperado E0 (subindo abaixo do 9), obtido E" &
                   integer'image(v_elev)
            severity failure;

        -- Subteste 4b: E0 ja passou do andar 9 (E0=12 subindo), E2=11 IDLE -> E2 mais proximo!
        apply_reset;
        set_elevators(
            12, MOVING_UP,   DIR_UP,
            14, MOVING_DOWN, DIR_DOWN,
            11, IDLE,        DIR_IDLE
        );
        hall_call_up(9) <= '1';
        tick(1);
        hall_call_up(9) <= '0';

        wait_for_assignment(v_elev, v_fl, v_dir);
        assert v_elev = 2 and v_fl = 9 and v_dir = DIR_UP
            report "Teste 4b FALHOU: E0 ja passou do 9, esperado E2 (mais proximo), obtido E" &
                   integer'image(v_elev)
            severity failure;

        -- Subteste 4c: chamada de descida down(9) com E1=14 descendo vs E0=10 IDLE -> E1 (Regra 2)!
        apply_reset;
        set_elevators(
            10, IDLE,        DIR_IDLE,
            14, MOVING_DOWN, DIR_DOWN,
            2,  MOVING_UP,   DIR_UP
        );
        hall_call_down(9) <= '1';
        tick(1);
        hall_call_down(9) <= '0';

        wait_for_assignment(v_elev, v_fl, v_dir);
        assert v_elev = 1 and v_fl = 9 and v_dir = DIR_DOWN
            report "Teste 4c FALHOU: esperado E1 (descendo acima do 9), obtido E" &
                   integer'image(v_elev)
            severity failure;
        report "[Teste 4] PASSOU.";

        ------------------------------------------------------------------------
        -- TESTE 5: Regra 4 - Desempate deterministico (E0 > E1 > E2) + OUT_OF_SERVICE
        ------------------------------------------------------------------------
        report "[Teste 5] Regra 4 - Desempate (E0=8, E1=12 -> E0) e protecao OUT_OF_SERVICE...";
        apply_reset;
        set_elevators(
            8,  IDLE, DIR_IDLE,
            12, IDLE, DIR_IDLE,
            25, IDLE, DIR_IDLE
        );
        hall_call_up(10) <= '1';
        tick(1);
        hall_call_up(10) <= '0';

        wait_for_assignment(v_elev, v_fl, v_dir);
        assert v_elev = 0 and v_fl = 10
            report "Teste 5a FALHOU: empate E0=8 vs E1=12 no 10 deveria escolher E0"
            severity failure;

        -- Mesmo empate com E0 em OUT_OF_SERVICE -> deve escolher E1 (e nunca E0)
        apply_reset;
        set_elevators(
            10, OUT_OF_SERVICE, DIR_IDLE,
            8,  IDLE,           DIR_IDLE,
            12, IDLE,           DIR_IDLE
        );
        hall_call_up(10) <= '1';
        tick(1);
        hall_call_up(10) <= '0';

        wait_for_assignment(v_elev, v_fl, v_dir);
        assert v_elev = 1 and v_fl = 10
            report "Teste 5b FALHOU: com E0 OUT_OF_SERVICE, empate E1=8 vs E2=12 deveria escolher E1"
            severity failure;
        report "[Teste 5] PASSOU.";

        ------------------------------------------------------------------------
        -- TESTE 6: Bloqueio de duplicacao e confirmacao exclusiva (service_done)
        ------------------------------------------------------------------------
        report "[Teste 6] Sem duplicacao + limpeza somente pelo elevador atribuido...";
        apply_reset;
        set_elevators(
            2,  IDLE, DIR_IDLE,
            15, IDLE, DIR_IDLE,
            28, IDLE, DIR_IDLE
        );
        hall_call_up(15) <= '1';
        tick(1);
        hall_call_up(15) <= '0';

        wait_for_assignment(v_elev, v_fl, v_dir);
        assert v_elev = 1 and v_fl = 15
            report "Teste 6 FALHOU: esperado E1 no andar 15"
            severity failure;

        -- Apos a borda de commit, nenhuma nova atribuicao deve ser emitida nos proximos ciclos
        tick(1);
        for c in 1 to 4 loop
            assert e0_assign_valid = '0' and e1_assign_valid = '0' and e2_assign_valid = '0'
                report "Teste 6 FALHOU: atribuicao duplicada para chamada ja atribuida!"
                severity failure;
            assert hall_up_pending(15) = '1'
                report "Teste 6 FALHOU: chamada nao pode sumir antes de service_done!"
                severity failure;
            tick(1);
        end loop;

        -- Elevador ERRADO (E0) confirma atendimento no 15 -> chamada DEVE permanecer pendente!
        e0_service_done   <= '1';
        e0_serviced_floor <= to_unsigned(15, FLOOR_BITS);
        tick(1);
        e0_service_done   <= '0';
        assert hall_up_pending(15) = '1'
            report "Teste 6 FALHOU: service_done de elevador nao atribuido apagou a chamada!"
            severity failure;

        -- Elevador CERTO (E1) confirma atendimento no 15 -> chamada DEVE ser removida!
        e1_service_done   <= '1';
        e1_serviced_floor <= to_unsigned(15, FLOOR_BITS);
        tick(1);
        e1_service_done   <= '0';
        assert hall_up_pending(15) = '0'
            report "Teste 6 FALHOU: service_done do elevador atribuido (E1) nao limpou a chamada!"
            severity failure;
        report "[Teste 6] PASSOU.";

        ------------------------------------------------------------------------
        -- TESTE 7: Limites globais invalidos - up(32) e down(0) (Cenario 10)
        ------------------------------------------------------------------------
        report "[Teste 7] Limites globais invalidos (hall_call_up(32) e hall_call_down(0))...";
        apply_reset;
        hall_call_up(32)  <= '1';
        hall_call_down(0) <= '1';
        tick(1);
        hall_call_up(32)  <= '0';
        hall_call_down(0) <= '0';

        for c in 1 to 5 loop
            assert hall_up_pending = ZERO_REQS and hall_down_pending = ZERO_REQS
                report "Teste 7 FALHOU: up(32) ou down(0) foram registrados indevidamente!"
                severity failure;
            assert e0_assign_valid = '0' and e1_assign_valid = '0' and e2_assign_valid = '0'
                report "Teste 7 FALHOU: chamada invalida gerou atribuicao!"
                severity failure;
            tick(1);
        end loop;
        report "[Teste 7] PASSOU.";

        ------------------------------------------------------------------------
        -- TESTE 8: Chamadas concorrentes em paralelo (Cenario 8)
        ------------------------------------------------------------------------
        report "[Teste 8] Chamadas concorrentes (up(3), down(11), up(19), down(27))...";
        apply_reset;
        set_elevators(
            0,  IDLE, DIR_IDLE,
            15, IDLE, DIR_IDLE,
            30, IDLE, DIR_IDLE
        );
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

        -- Deve atribuir exatamente as 4 chamadas (1 por ciclo, sem duplicatas)
        for i in 1 to 4 loop
            wait_for_assignment(v_elev, v_fl, v_dir);
            if v_fl = 3 and v_dir = DIR_UP then
                assert not v_seen_up3 report "Teste 8 FALHOU: up(3) duplicada!" severity failure;
                assert v_elev = 0 report "Teste 8 FALHOU: up(3) deveria ir para E0" severity failure;
                v_seen_up3 := true;
            elsif v_fl = 11 and v_dir = DIR_DOWN then
                assert not v_seen_down11 report "Teste 8 FALHOU: down(11) duplicada!" severity failure;
                assert v_elev = 1 report "Teste 8 FALHOU: down(11) deveria ir para E1" severity failure;
                v_seen_down11 := true;
            elsif v_fl = 19 and v_dir = DIR_UP then
                assert not v_seen_up19 report "Teste 8 FALHOU: up(19) duplicada!" severity failure;
                assert v_elev = 1 report "Teste 8 FALHOU: up(19) deveria ir para E1" severity failure;
                v_seen_up19 := true;
            elsif v_fl = 27 and v_dir = DIR_DOWN then
                assert not v_seen_down27 report "Teste 8 FALHOU: down(27) duplicada!" severity failure;
                assert v_elev = 2 report "Teste 8 FALHOU: down(27) deveria ir para E2" severity failure;
                v_seen_down27 := true;
            else
                assert false
                    report "Teste 8 FALHOU: atribuicao inesperada no andar " & integer'image(v_fl)
                    severity failure;
            end if;
            tick(1);
        end loop;

        assert v_seen_up3 and v_seen_down11 and v_seen_up19 and v_seen_down27
            report "Teste 8 FALHOU: nem todas as 4 chamadas concorrentes foram atribuidas!"
            severity failure;

        -- Apos as 4 atribuicoes, nenhuma outra deve ocorrer
        for c in 1 to 3 loop
            assert e0_assign_valid = '0' and e1_assign_valid = '0' and e2_assign_valid = '0'
                report "Teste 8 FALHOU: atribuicao extra indevida apos 4 chamadas!"
                severity failure;
            tick(1);
        end loop;
        report "[Teste 8] PASSOU.";

        ------------------------------------------------------------------------
        -- TESTE 9: Anti-starvation / Envelhecimento (MAX_WAIT_CYCLES = 20)
        ------------------------------------------------------------------------
        report "[Teste 9] Anti-starvation (chamada no 30 envelhece >= 20 ciclos vs novas em 2,4,6)...";
        apply_reset;

        -- Deixa os 3 elevadores indisponiveis temporariamente para acumular idade no andar 30
        set_elevators(
            5, OUT_OF_SERVICE, DIR_IDLE,
            2, OUT_OF_SERVICE, DIR_IDLE,
            8, OUT_OF_SERVICE, DIR_IDLE
        );
        hall_call_down(30) <= '1';
        tick(1);
        hall_call_down(30) <= '0';

        -- Aguarda MAX_WAIT_CYCLES ciclos com a chamada pendente sem poder ser atribuida
        tick(MAX_WAIT_CYCLES);

        -- Libera elevadores e injeta chamadas jovens em andares menores (2, 4, 6)
        -- E0=5 descendo, E1=2 IDLE (livre!), E2=8 descendo
        set_elevators(
            5, MOVING_DOWN, DIR_DOWN,
            2, IDLE,        DIR_IDLE,
            8, MOVING_DOWN, DIR_DOWN
        );
        hall_call_up(2) <= '1';
        hall_call_up(4) <= '1';
        hall_call_up(6) <= '1';
        tick(1);
        hall_call_up <= (others => '0');

        -- A chamada urgente down(30) DEVE furar a fila na frente de 2, 4 e 6
        -- e priorizar o elevador IDLE (E1) em vez de E2 (mais proximo porem descendo para longe)!
        wait_for_assignment(v_elev, v_fl, v_dir);
        assert v_fl = 30 and v_dir = DIR_DOWN
            report "Teste 9 FALHOU: chamada envelhecida no 30 deveria ter prioridade sobre 2,4,6; obtido andar " &
                   integer'image(v_fl)
            severity failure;
        assert v_elev = 1
            report "Teste 9 FALHOU: chamada urgente no 30 deveria preferir elevador IDLE (E1), obtido E" &
                   integer'image(v_elev)
            severity failure;
        report "[Teste 9] PASSOU.";

        report "==========================================================";
        report "TODOS OS TESTES DE tb_global_scheduler PASSARAM!";
        report "==========================================================";

        sim_done <= true;
        wait;
    end process p_stim;

end architecture sim;
