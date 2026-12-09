library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity elevator_datapath is
    port (
        clk                    : in  std_logic;
        rst                    : in  std_logic;

        -- Entradas de dados
        local_request_valid    : in  std_logic;
        local_request_floor    : in  floor_code_t;
        global_request_valid   : in  std_logic;
        global_request_floor   : in  floor_code_t;
        global_request_dir     : in  direction_t;

        -- Sinais de controle recebidos da PC
        load_local_request     : in  std_logic;
        load_global_request    : in  std_logic;
        clear_current_request  : in  std_logic;
        move_up                : in  std_logic;
        move_down              : in  std_logic;
        door_timer_load        : in  std_logic;
        door_timer_enable      : in  std_logic;
        direction_load         : in  std_logic;
        next_direction         : in  direction_t;

        -- Sinais de status para a parte de controle (control_unit) e modulo superior (building_controller)
        current_floor          : out floor_code_t;
        current_direction      : out direction_t;
        request_at_current     : out std_logic;
        request_above          : out std_logic;
        request_below          : out std_logic;
        door_timer_done        : out std_logic;
        local_floor_valid      : out std_logic;
        global_floor_valid     : out std_logic;
        invalid_local_request  : out std_logic;
        invalid_global_request : out std_logic;
        
        pending_requests       : out request_vector_t;
        serviced_floor         : out floor_code_t
    );
end entity elevator_datapath;

architecture rtl of elevator_datapath is

    subtype door_timer_t is natural range 0 to DOOR_OPEN_TIME;

    -- Registradores da Parte Operativa (PO)
    signal floor_reg          : floor_code_t     := (others => '0');
    signal dir_reg            : direction_t      := DIR_IDLE;
    signal req_reg            : request_vector_t := (others => '0');
    signal door_timer_reg     : door_timer_t     := 0;
    signal serviced_floor_reg : floor_code_t     := (others => '0');
    signal invalid_local_reg  : std_logic        := '0';
    signal invalid_global_reg : std_logic        := '0';

    -- Sinais combinacionais de validacao de faixa
    signal local_valid_s      : std_logic;
    signal global_valid_s     : std_logic;

begin

    -- Validacao combinacional de andares recebidos (0..32; 33..63 invalidos)
    -- Para chamadas globais, bloqueia tambem descida no andar 0 e subida no andar 32.
    local_valid_s <= '1' when is_valid_floor(local_request_floor) else '0';

    global_valid_s <= '1' when (
        is_valid_floor(global_request_floor) and
        not (global_request_floor = to_unsigned(MAX_FLOOR, FLOOR_BITS) and global_request_dir = DIR_UP) and
        not (global_request_floor = to_unsigned(0, FLOOR_BITS) and global_request_dir = DIR_DOWN)
    ) else '0';

    local_floor_valid  <= local_valid_s;
    global_floor_valid <= global_valid_s;

    -- Processo sequencial principal da PO (reset sincrono ativo alto)
    p_datapath_regs : process(clk)
        variable v_reqs       : request_vector_t;
        variable v_cur_floor  : floor_int_t;
        variable v_req_floor  : floor_int_t;
    begin
        if rising_edge(clk) then
            if rst = '1' then
                floor_reg          <= (others => '0');
                dir_reg            <= DIR_IDLE;
                req_reg            <= (others => '0');
                door_timer_reg     <= 0;
                serviced_floor_reg <= (others => '0');
                invalid_local_reg  <= '0';
                invalid_global_reg <= '0';
            else
                -- 1. Atualizacao do registrador de andar (protecao rigida nos limites 0 e 32)
                if move_up = '1' and move_down = '0' then
                    if floor_reg < to_unsigned(MAX_FLOOR, FLOOR_BITS) then
                        floor_reg <= floor_reg + 1;
                    end if;
                elsif move_down = '1' and move_up = '0' then
                    if floor_reg > to_unsigned(0, FLOOR_BITS) then
                        floor_reg <= floor_reg - 1;
                    end if;
                end if;

                -- 2. Atualizacao do registrador de direcao
                if direction_load = '1' then
                    dir_reg <= next_direction;
                end if;

                -- 3. Atualizacao do vetor de requisicoes pendentes (33 bits)
                v_reqs := req_reg;

                if clear_current_request = '1' then
                    if is_valid_floor(floor_reg) then
                        v_cur_floor := to_integer(floor_reg);
                        v_reqs(v_cur_floor) := '0';
                    end if;
                    serviced_floor_reg <= floor_reg;
                end if;

                if load_local_request = '1' and local_valid_s = '1' then
                    v_req_floor := to_integer(local_request_floor);
                    v_reqs(v_req_floor) := '1';
                end if;

                if load_global_request = '1' and global_valid_s = '1' then
                    v_req_floor := to_integer(global_request_floor);
                    v_reqs(v_req_floor) := '1';
                end if;

                req_reg <= v_reqs;

                -- 4. Temporizador de porta aberta (DOOR_OPEN_TIME ciclos)
                if door_timer_load = '1' then
                    if DOOR_OPEN_TIME > 0 then
                        door_timer_reg <= DOOR_OPEN_TIME - 1;
                    else
                        door_timer_reg <= 0;
                    end if;
                elsif door_timer_enable = '1' then
                    if door_timer_reg > 0 then
                        door_timer_reg <= door_timer_reg - 1;
                    end if;
                end if;

                -- 5. Sinalizacao sincrona de requisicoes invalidas (pulso de 1 ciclo)
                if local_request_valid = '1' and local_valid_s = '0' then
                    invalid_local_reg <= '1';
                else
                    invalid_local_reg <= '0';
                end if;

                if global_request_valid = '1' and global_valid_s = '0' then
                    invalid_global_reg <= '1';
                else
                    invalid_global_reg <= '0';
                end if;
            end if;
        end if;
    end process p_datapath_regs;

    -- Logica de comparacao de requisicoes em relacao ao andar atual (Combinacional)
    p_request_status : process(floor_reg, req_reg)
        variable v_cur   : floor_int_t;
        variable v_above : std_logic;
        variable v_below : std_logic;
    begin
        v_above := '0';
        v_below := '0';

        if is_valid_floor(floor_reg) then
            v_cur := to_integer(floor_reg);
            request_at_current <= req_reg(v_cur);

            for i in 0 to MAX_FLOOR loop
                if req_reg(i) = '1' then
                    if i > v_cur then
                        v_above := '1';
                    elsif i < v_cur then
                        v_below := '1';
                    end if;
                end if;
            end loop;
        else
            request_at_current <= '0';
        end if;

        request_above <= v_above;
        request_below <= v_below;
    end process p_request_status;

    -- Saidas da Parte Operativa
    current_floor          <= floor_reg;
    current_direction      <= dir_reg;
    door_timer_done        <= '1' when door_timer_reg = 0 else '0';
    invalid_local_request  <= invalid_local_reg;
    invalid_global_request <= invalid_global_reg;
    pending_requests       <= req_reg;
    serviced_floor         <= floor_reg when clear_current_request = '1' else serviced_floor_reg;

end architecture rtl;
