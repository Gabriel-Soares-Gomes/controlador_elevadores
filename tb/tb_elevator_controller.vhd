library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity tb_elevator_controller is
end entity tb_elevator_controller;

architecture sim of tb_elevator_controller is

    constant CLK_PERIOD : time := 10 ns;
    constant ZERO_REQS  : request_vector_t := (others => '0');

    signal clk                    : std_logic        := '0';
    signal rst                    : std_logic        := '0';
    signal local_request_valid    : std_logic        := '0';
    signal local_request_floor    : floor_code_t     := (others => '0');
    signal assigned_request_valid : std_logic        := '0';
    signal assigned_request_floor : floor_code_t     := (others => '0');
    signal assigned_direction     : direction_t      := DIR_IDLE;

    signal current_floor          : floor_code_t;
    signal current_direction      : direction_t;
    signal current_state          : elevator_state_t;
    signal pending_requests       : request_vector_t;
    signal service_done           : std_logic;
    signal serviced_floor         : floor_code_t;
    signal invalid_local_request  : std_logic;
    signal invalid_global_request : std_logic;

    signal sim_done               : boolean := false;

begin

    -- Instancia sob teste (UUT)
    uut : entity work.elevator_controller
        port map (
            clk                    => clk,
            rst                    => rst,
            local_request_valid    => local_request_valid,
            local_request_floor    => local_request_floor,
            assigned_request_valid => assigned_request_valid,
            assigned_request_floor => assigned_request_floor,
            assigned_direction     => assigned_direction,
            current_floor          => current_floor,
            current_direction      => current_direction,
            current_state          => current_state,
            pending_requests       => pending_requests,
            service_done           => service_done,
            serviced_floor         => serviced_floor,
            invalid_local_request  => invalid_local_request,
            invalid_global_request => invalid_global_request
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

    -- Monitor continuo de invariantes de seguranca
    p_invariants : process(clk)
        variable v_prev_floor : floor_code_t := (others => '0');
        variable v_diff       : floor_code_t;
    begin
        if rising_edge(clk) then
            if rst = '1' then
                v_prev_floor := (others => '0');
            else
                assert is_valid_floor(current_floor)
                    report "INVARIANTE VIOLADA: current_floor fora do intervalo 0..32 (" &
                           integer'image(to_integer(current_floor)) & ")"
                    severity failure;

                assert current_state /= OUT_OF_SERVICE
                    report "INVARIANTE VIOLADA: elevador entrou indevidamente em OUT_OF_SERVICE"
                    severity failure;

                v_diff := floor_distance(current_floor, v_prev_floor);
                assert to_integer(v_diff) <= 1
                    report "INVARIANTE VIOLADA: salto maior que 1 andar em um ciclo (" &
                           integer'image(to_integer(v_prev_floor)) & " -> " &
                           integer'image(to_integer(current_floor)) & ")"
                    severity failure;

                v_prev_floor := current_floor;
            end if;
        end if;
    end process p_invariants;

    -- Sequencia de testes automatizados (Cenarios 1, 2, 3, 4 e parte local do 10)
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
            rst                    <= '1';
            local_request_valid    <= '0';
            local_request_floor    <= (others => '0');
            assigned_request_valid <= '0';
            assigned_request_floor <= (others => '0');
            assigned_direction     <= DIR_IDLE;
            tick(2);
            rst <= '0';
            wait for 1 ns;
        end procedure apply_reset;

        procedure pulse_local_req(constant fl : natural range 0 to 63) is
        begin
            local_request_valid <= '1';
            local_request_floor <= to_unsigned(fl, FLOOR_BITS);
            tick(1);
            local_request_valid <= '0';
            local_request_floor <= (others => '0');
        end procedure pulse_local_req;

        procedure pulse_global_req(
            constant fl  : natural range 0 to 63;
            constant dir : direction_t
        ) is
        begin
            assigned_request_valid <= '1';
            assigned_request_floor <= to_unsigned(fl, FLOOR_BITS);
            assigned_direction     <= dir;
            tick(1);
            assigned_request_valid <= '0';
            assigned_request_floor <= (others => '0');
            assigned_direction     <= DIR_IDLE;
        end procedure pulse_global_req;

        procedure wait_for_service(
            constant expected_floor : floor_int_t;
            constant max_cycles     : positive := 80
        ) is
            variable v_found : boolean := false;
        begin
            for c in 1 to max_cycles loop
                if service_done = '1' then
                    assert to_integer(serviced_floor) = expected_floor
                        report "ERRO DE ORDEM/ANDAR: esperado atendimento no andar " &
                               integer'image(expected_floor) & ", obtido " &
                               integer'image(to_integer(serviced_floor))
                        severity failure;
                    assert to_integer(current_floor) = expected_floor
                        report "ERRO: current_floor difere de serviced_floor durante service_done"
                        severity failure;
                    assert current_state = DOOR_OPENING
                        report "ERRO: service_done ativo fora de DOOR_OPENING"
                        severity failure;
                    v_found := true;
                    exit;
                end if;
                tick(1);
            end loop;

            assert v_found
                report "TIMEOUT esperando atendimento no andar " & integer'image(expected_floor)
                severity failure;
        end procedure wait_for_service;

        procedure wait_for_idle(constant max_cycles : positive := 80) is
            variable v_reached : boolean := false;
        begin
            for c in 1 to max_cycles loop
                if current_state = IDLE then
                    v_reached := true;
                    exit;
                end if;
                tick(1);
            end loop;

            assert v_reached
                report "TIMEOUT esperando retorno ao estado IDLE"
                severity failure;
        end procedure wait_for_idle;

        variable v_door_open_cycles : natural range 0 to 20 := 0;

    begin
        report "==========================================================";
        report "INICIO DOS TESTES UNITARIOS: tb_elevator_controller";
        report "==========================================================";

        ------------------------------------------------------------------------
        -- CENARIO 1: Inicializacao apos reset
        ------------------------------------------------------------------------
        report "[Cenario 1] Inicializacao apos reset...";
        apply_reset;

        assert to_integer(current_floor) = 0
            report "Cenario 1 FALHOU: andar inicial deve ser 0"
            severity failure;
        assert current_state = IDLE
            report "Cenario 1 FALHOU: estado inicial deve ser IDLE"
            severity failure;
        assert current_direction = DIR_IDLE
            report "Cenario 1 FALHOU: direcao inicial deve ser DIR_IDLE"
            severity failure;
        assert pending_requests = ZERO_REQS
            report "Cenario 1 FALHOU: pending_requests deve ser todo zero"
            severity failure;
        assert service_done = '0'
            report "Cenario 1 FALHOU: service_done deve ser 0 apos reset"
            severity failure;
        assert invalid_local_request = '0' and invalid_global_request = '0'
            report "Cenario 1 FALHOU: flags de erro devem ser 0 apos reset"
            severity failure;
        report "[Cenario 1] PASSOU.";

        ------------------------------------------------------------------------
        -- CENARIO 2: Solicitacao local simples (andar 0 -> andar 10)
        ------------------------------------------------------------------------
        report "[Cenario 2] Solicitacao local simples (0 -> 10) + ciclo de porta...";
        pulse_local_req(10);

        assert pending_requests(10) = '1'
            report "Cenario 2 FALHOU: pedido do andar 10 nao foi registrado"
            severity failure;

        -- Proximo ciclo: transicao IDLE -> MOVING_UP com direcao DIR_UP
        tick(1);
        assert current_state = MOVING_UP
            report "Cenario 2 FALHOU: deveria entrar em MOVING_UP"
            severity failure;
        assert current_direction = DIR_UP
            report "Cenario 2 FALHOU: direcao deveria ser DIR_UP"
            severity failure;

        -- Espera chegar e atender no andar 10
        wait_for_service(10, 30);

        -- Verifica exatamente DOOR_OPEN_TIME ciclos em DOOR_OPEN
        v_door_open_cycles := 0;
        tick(1); -- sai de DOOR_OPENING -> entra em DOOR_OPEN
        assert pending_requests(10) = '0'
            report "Cenario 2 FALHOU: bit do andar 10 nao foi limpo apos DOOR_OPENING"
            severity failure;
        assert service_done = '0'
            report "Cenario 2 FALHOU: service_done deve durar apenas 1 ciclo"
            severity failure;

        while current_state = DOOR_OPEN loop
            v_door_open_cycles := v_door_open_cycles + 1;
            tick(1);
            exit when v_door_open_cycles = 20;
        end loop;

        assert v_door_open_cycles = DOOR_OPEN_TIME
            report "Cenario 2 FALHOU: tempo em DOOR_OPEN esperado=" &
                   integer'image(DOOR_OPEN_TIME) & ", obtido=" &
                   integer'image(v_door_open_cycles)
            severity failure;

        assert current_state = DOOR_CLOSING
            report "Cenario 2 FALHOU: deveria entrar em DOOR_CLOSING apos DOOR_OPEN"
            severity failure;

        tick(1); -- sai de DOOR_CLOSING -> IDLE
        assert current_state = IDLE
            report "Cenario 2 FALHOU: deveria retornar a IDLE apos fechar porta"
            severity failure;
        assert current_direction = DIR_IDLE
            report "Cenario 2 FALHOU: direcao deveria retornar a DIR_IDLE"
            severity failure;
        assert pending_requests = ZERO_REQS
            report "Cenario 2 FALHOU: ainda existem pedidos pendentes"
            severity failure;
        report "[Cenario 2] PASSOU.";

        ------------------------------------------------------------------------
        -- CENARIO 3: Multiplas solicitacoes locais (andar 0 -> 5, 12, 20)
        ------------------------------------------------------------------------
        report "[Cenario 3] Multiplas solicitacoes locais (0 -> 5, 12, 20)...";
        apply_reset;

        -- Envia fora de ordem (20, 5, 12) para validar varredura ordenada na subida
        pulse_local_req(20);
        pulse_local_req(5);
        pulse_local_req(12);

        wait_for_service(5, 30);
        tick(1);
        wait_for_service(12, 30);
        tick(1);
        wait_for_service(20, 30);
        tick(1);

        wait_for_idle(20);
        assert to_integer(current_floor) = 20
            report "Cenario 3 FALHOU: andar final deveria ser 20"
            severity failure;
        assert pending_requests = ZERO_REQS
            report "Cenario 3 FALHOU: pedidos pendentes nao zeraram"
            severity failure;
        report "[Cenario 3] PASSOU.";

        ------------------------------------------------------------------------
        -- CENARIO 4: Solicitacoes em direcoes opostas (no 15 subindo -> 22, depois 8)
        ------------------------------------------------------------------------
        report "[Cenario 4] Direcoes opostas (no 15 subindo -> atende 22, depois 8)...";
        apply_reset;

        -- Leva o elevador subindo ate o andar 15
        pulse_local_req(15);
        wait_for_service(15, 30);
        tick(1); -- agora em DOOR_OPEN no andar 15, com current_direction = DIR_UP

        assert current_state = DOOR_OPEN and current_direction = DIR_UP
            report "Cenario 4 FALHOU: pre-condicao (DOOR_OPEN no 15 com DIR_UP) nao satisfeita"
            severity failure;

        -- Injeta pedido abaixo (8) e acima (22) enquanto o elevador esta subindo no andar 15
        pulse_local_req(8);
        pulse_local_req(22);

        -- Deve manter DIR_UP e atender 22 primeiro, depois inverter para DIR_DOWN e atender 8
        wait_for_service(22, 30);
        assert current_direction = DIR_UP
            report "Cenario 4 FALHOU: deveria estar com DIR_UP ao atender 22"
            severity failure;
        tick(1);

        wait_for_service(8, 40);
        assert current_direction = DIR_DOWN
            report "Cenario 4 FALHOU: deveria estar com DIR_DOWN ao atender 8"
            severity failure;
        tick(1);

        wait_for_idle(20);
        assert to_integer(current_floor) = 8
            report "Cenario 4 FALHOU: andar final deveria ser 8"
            severity failure;
        assert pending_requests = ZERO_REQS
            report "Cenario 4 FALHOU: pedidos pendentes nao zeraram"
            severity failure;
        report "[Cenario 4] PASSOU.";

        ------------------------------------------------------------------------
        -- CENARIO 10 (Parte Local): Limites de andar (0 e 32) e codigos invalidos (33..63)
        ------------------------------------------------------------------------
        report "[Cenario 10 - Local] Limites 0/32 e codigos invalidos 33..63...";
        apply_reset;

        -- No andar 0: codigos locais invalidos (33, 45, 63)
        pulse_local_req(33);
        assert invalid_local_request = '1'
            report "Cenario 10 FALHOU: codigo 33 deveria ativar invalid_local_request"
            severity failure;
        assert pending_requests = ZERO_REQS
            report "Cenario 10 FALHOU: codigo 33 nao pode alterar pending_requests"
            severity failure;

        pulse_local_req(45);
        assert invalid_local_request = '1'
            report "Cenario 10 FALHOU: codigo 45 deveria ativar invalid_local_request"
            severity failure;

        pulse_local_req(63);
        assert invalid_local_request = '1'
            report "Cenario 10 FALHOU: codigo 63 deveria ativar invalid_local_request"
            severity failure;

        tick(1);
        assert invalid_local_request = '0'
            report "Cenario 10 FALHOU: invalid_local_request deve voltar a 0 sem erro"
            severity failure;

        -- No andar 0: chamada global invalida (andar 0 descendo e andar 40)
        pulse_global_req(0, DIR_DOWN);
        assert invalid_global_request = '1'
            report "Cenario 10 FALHOU: chamada global down(0) deveria ativar invalid_global_request"
            severity failure;
        assert pending_requests = ZERO_REQS
            report "Cenario 10 FALHOU: chamada global down(0) deve ser ignorada"
            severity failure;

        pulse_global_req(40, DIR_UP);
        assert invalid_global_request = '1'
            report "Cenario 10 FALHOU: chamada global andar 40 deveria ativar invalid_global_request"
            severity failure;

        tick(2);
        assert to_integer(current_floor) = 0 and current_state = IDLE
            report "Cenario 10 FALHOU: elevador nao pode descer abaixo de 0 nem sair de IDLE"
            severity failure;

        -- Sobe ate o limite superior (andar 32)
        pulse_local_req(32);
        wait_for_service(32, 50);
        tick(1);
        wait_for_idle(20);
        assert to_integer(current_floor) = 32
            report "Cenario 10 FALHOU: elevador deveria estar no andar 32"
            severity failure;

        -- No andar 32: tenta pedido local 33 e chamada global up(32)
        pulse_local_req(33);
        assert invalid_local_request = '1'
            report "Cenario 10 FALHOU: codigo 33 no topo deveria ativar invalid_local_request"
            severity failure;

        pulse_global_req(32, DIR_UP);
        assert invalid_global_request = '1'
            report "Cenario 10 FALHOU: chamada global up(32) deveria ativar invalid_global_request"
            severity failure;

        tick(3);
        assert to_integer(current_floor) = 32 and current_state = IDLE
            report "Cenario 10 FALHOU: elevador nao pode ultrapassar o andar 32"
            severity failure;
        assert pending_requests = ZERO_REQS
            report "Cenario 10 FALHOU: requisicoes invalidas no topo devem ser ignoradas"
            severity failure;
        report "[Cenario 10 - Local] PASSOU.";

        ------------------------------------------------------------------------
        -- TESTE EXTRA: Atendimento no mesmo andar + intercepcao dinamica global
        ------------------------------------------------------------------------
        report "[Teste Extra] Mesmo andar em IDLE + intercepcao dinamica em movimento...";
        -- No andar 32 em IDLE, solicita o proprio andar 32
        pulse_local_req(32);
        wait_for_service(32, 10);
        tick(1);
        wait_for_idle(15);
        assert to_integer(current_floor) = 32
            report "Teste Extra FALHOU: atendimento no mesmo andar alterou floor"
            severity failure;

        -- Desce do 32 ao 0; ao passar pelo andar 20, injeta atribuicao global no andar 14
        pulse_local_req(0);
        for c in 1 to 30 loop
            tick(1);
            if to_integer(current_floor) = 20 then
                pulse_global_req(14, DIR_DOWN);
                exit;
            end if;
        end loop;

        -- Deve interceptar o andar 14 antes de chegar ao andar 0
        wait_for_service(14, 30);
        tick(1);
        wait_for_service(0, 30);
        tick(1);
        wait_for_idle(20);
        assert to_integer(current_floor) = 0
            report "Teste Extra FALHOU: deveria encerrar no andar 0"
            severity failure;
        report "[Teste Extra] PASSOU.";

        report "==========================================================";
        report "TODOS OS TESTES DE tb_elevator_controller PASSARAM!";
        report "==========================================================";

        sim_done <= true;
        wait;
    end process p_stim;

end architecture sim;
