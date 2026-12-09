library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity elevator_control_unit is
    port (
        clk                   : in  std_logic;
        rst                   : in  std_logic;

        -- Sinais de status da PO e requisicoes
        current_direction     : in  direction_t;
        request_at_current    : in  std_logic;
        request_above         : in  std_logic;
        request_below         : in  std_logic;
        door_timer_done       : in  std_logic;
        local_request_valid   : in  std_logic;
        global_request_valid  : in  std_logic;
        local_floor_valid     : in  std_logic;
        global_floor_valid    : in  std_logic;

        -- Sinais de controle para a parte operativa (datapath)
        load_local_request    : out std_logic;
        load_global_request   : out std_logic;
        clear_current_request : out std_logic;
        move_up               : out std_logic;
        move_down             : out std_logic;
        door_timer_load       : out std_logic;
        door_timer_enable     : out std_logic;
        direction_load        : out std_logic;
        next_direction        : out direction_t;

        -- Saidas de estado
        current_state         : out elevator_state_t;
        service_done          : out std_logic
    );
end entity elevator_control_unit;

architecture rtl of elevator_control_unit is

    signal state_reg  : elevator_state_t := IDLE;
    signal next_state : elevator_state_t := IDLE;

begin

    -- Processo 1 (Sequencial): registrador de estado da maquina de estados
    p_state_reg : process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                state_reg <= IDLE;
            else
                state_reg <= next_state;
            end if;
        end if;
    end process p_state_reg;

    -- Processo 2 (Combinacional): logica de proximo estado
    p_next_state : process(
        state_reg,
        current_direction,
        request_at_current,
        request_above,
        request_below,
        door_timer_done
    )
    begin
        next_state <= state_reg;

        case state_reg is
            when IDLE =>
                if request_at_current = '1' then
                    next_state <= DOOR_OPENING;
                elsif request_above = '1' then
                    next_state <= MOVING_UP;
                elsif request_below = '1' then
                    next_state <= MOVING_DOWN;
                else
                    next_state <= IDLE;
                end if;

            when MOVING_UP =>
                if request_at_current = '1' then
                    next_state <= DOOR_OPENING;
                elsif request_above = '1' then
                    next_state <= MOVING_UP;
                elsif request_below = '1' then
                    next_state <= MOVING_DOWN;
                else
                    next_state <= IDLE;
                end if;

            when MOVING_DOWN =>
                if request_at_current = '1' then
                    next_state <= DOOR_OPENING;
                elsif request_below = '1' then
                    next_state <= MOVING_DOWN;
                elsif request_above = '1' then
                    next_state <= MOVING_UP;
                else
                    next_state <= IDLE;
                end if;

            when DOOR_OPENING =>
                next_state <= DOOR_OPEN;

            when DOOR_OPEN =>
                if door_timer_done = '1' then
                    next_state <= DOOR_CLOSING;
                else
                    next_state <= DOOR_OPEN;
                end if;

            when DOOR_CLOSING =>
                -- Politica local: mantem direcao enquanto houver pedidos no mesmo sentido
                if request_at_current = '1' then
                    next_state <= DOOR_OPENING;
                elsif current_direction = DIR_UP then
                    if request_above = '1' then
                        next_state <= MOVING_UP;
                    elsif request_below = '1' then
                        next_state <= MOVING_DOWN;
                    else
                        next_state <= IDLE;
                    end if;
                elsif current_direction = DIR_DOWN then
                    if request_below = '1' then
                        next_state <= MOVING_DOWN;
                    elsif request_above = '1' then
                        next_state <= MOVING_UP;
                    else
                        next_state <= IDLE;
                    end if;
                else
                    -- current_direction = DIR_IDLE
                    if request_above = '1' then
                        next_state <= MOVING_UP;
                    elsif request_below = '1' then
                        next_state <= MOVING_DOWN;
                    else
                        next_state <= IDLE;
                    end if;
                end if;

            when OUT_OF_SERVICE =>
                next_state <= OUT_OF_SERVICE;
        end case;
    end process p_next_state;

    -- Processo 3 (Combinacional): geracao dos sinais de controle para a PO e saidas
    p_outputs : process(
        state_reg,
        current_direction,
        request_at_current,
        request_above,
        request_below,
        local_request_valid,
        global_request_valid,
        local_floor_valid,
        global_floor_valid
    )
    begin
        -- Valores padrao
        load_local_request    <= '0';
        load_global_request   <= '0';
        clear_current_request <= '0';
        move_up               <= '0';
        move_down             <= '0';
        door_timer_load       <= '0';
        door_timer_enable     <= '0';
        direction_load        <= '0';
        next_direction        <= current_direction;
        service_done          <= '0';

        -- Registro continuo de pedidos validos em todos os estados operacionais
        if state_reg /= OUT_OF_SERVICE then
            if local_request_valid = '1' and local_floor_valid = '1' then
                load_local_request <= '1';
            end if;
            if global_request_valid = '1' and global_floor_valid = '1' then
                load_global_request <= '1';
            end if;
        end if;

        case state_reg is
            when IDLE =>
                if request_at_current = '1' then
                    -- Atende no andar atual sem deslocamento
                    direction_load <= '0';
                elsif request_above = '1' then
                    direction_load <= '1';
                    next_direction <= DIR_UP;
                elsif request_below = '1' then
                    direction_load <= '1';
                    next_direction <= DIR_DOWN;
                elsif current_direction /= DIR_IDLE then
                    direction_load <= '1';
                    next_direction <= DIR_IDLE;
                end if;

            when MOVING_UP =>
                if request_at_current = '1' then
                    move_up <= '0';
                elsif request_above = '1' then
                    move_up <= '1';
                elsif request_below = '1' then
                    direction_load <= '1';
                    next_direction <= DIR_DOWN;
                else
                    direction_load <= '1';
                    next_direction <= DIR_IDLE;
                end if;

            when MOVING_DOWN =>
                if request_at_current = '1' then
                    move_down <= '0';
                elsif request_below = '1' then
                    move_down <= '1';
                elsif request_above = '1' then
                    direction_load <= '1';
                    next_direction <= DIR_UP;
                else
                    direction_load <= '1';
                    next_direction <= DIR_IDLE;
                end if;

            when DOOR_OPENING =>
                clear_current_request <= '1';
                door_timer_load       <= '1';
                service_done          <= '1';

            when DOOR_OPEN =>
                door_timer_enable <= '1';

            when DOOR_CLOSING =>
                if request_at_current = '1' then
                    direction_load <= '0';
                elsif current_direction = DIR_UP then
                    if request_above = '1' then
                        direction_load <= '0';
                    elsif request_below = '1' then
                        direction_load <= '1';
                        next_direction <= DIR_DOWN;
                    else
                        direction_load <= '1';
                        next_direction <= DIR_IDLE;
                    end if;
                elsif current_direction = DIR_DOWN then
                    if request_below = '1' then
                        direction_load <= '0';
                    elsif request_above = '1' then
                        direction_load <= '1';
                        next_direction <= DIR_UP;
                    else
                        direction_load <= '1';
                        next_direction <= DIR_IDLE;
                    end if;
                else
                    if request_above = '1' then
                        direction_load <= '1';
                        next_direction <= DIR_UP;
                    elsif request_below = '1' then
                        direction_load <= '1';
                        next_direction <= DIR_DOWN;
                    else
                        direction_load <= '0';
                    end if;
                end if;

            when OUT_OF_SERVICE =>
                -- Estado seguro: nenhuma movimentacao ou carga de pedidos
                null;
        end case;
    end process p_outputs;

    current_state <= state_reg;

end architecture rtl;
