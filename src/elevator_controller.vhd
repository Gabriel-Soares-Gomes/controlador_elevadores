library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.elevator_pkg.all;

entity elevator_controller is
    port (
        clk                    : in  std_logic;
        rst                    : in  std_logic;
        local_request_valid    : in  std_logic;
        local_request_floor    : in  floor_code_t;
        assigned_request_valid : in  std_logic;
        assigned_request_floor : in  floor_code_t;
        assigned_direction     : in  direction_t;
        current_floor          : out floor_code_t;
        current_direction      : out direction_t;
        current_state          : out elevator_state_t;
        pending_requests       : out request_vector_t;
        service_done           : out std_logic;
        serviced_floor         : out floor_code_t;
        invalid_local_request  : out std_logic;
        invalid_global_request : out std_logic
    );
end entity elevator_controller;

architecture structural of elevator_controller is

    -- Sinais de status: PO -> PC
    signal current_direction_s     : direction_t;
    signal request_at_current_s    : std_logic;
    signal request_above_s         : std_logic;
    signal request_below_s         : std_logic;
    signal door_timer_done_s       : std_logic;
    signal local_floor_valid_s     : std_logic;
    signal global_floor_valid_s    : std_logic;

    -- Sinais de controle: PC -> PO
    signal load_local_request_s    : std_logic;
    signal load_global_request_s   : std_logic;
    signal clear_current_request_s : std_logic;
    signal move_up_s               : std_logic;
    signal move_down_s             : std_logic;
    signal door_timer_load_s       : std_logic;
    signal door_timer_enable_s     : std_logic;
    signal direction_load_s        : std_logic;
    signal next_direction_s        : direction_t;

begin

    -- Instancia da Parte Operativa (PO)
    u_datapath : entity work.elevator_datapath
        port map (
            clk                    => clk,
            rst                    => rst,
            local_request_valid    => local_request_valid,
            local_request_floor    => local_request_floor,
            global_request_valid   => assigned_request_valid,
            global_request_floor   => assigned_request_floor,
            global_request_dir     => assigned_direction,
            load_local_request     => load_local_request_s,
            load_global_request    => load_global_request_s,
            clear_current_request  => clear_current_request_s,
            move_up                => move_up_s,
            move_down              => move_down_s,
            door_timer_load        => door_timer_load_s,
            door_timer_enable      => door_timer_enable_s,
            direction_load         => direction_load_s,
            next_direction         => next_direction_s,
            current_floor          => current_floor,
            current_direction      => current_direction_s,
            request_at_current     => request_at_current_s,
            request_above          => request_above_s,
            request_below          => request_below_s,
            door_timer_done        => door_timer_done_s,
            local_floor_valid      => local_floor_valid_s,
            global_floor_valid     => global_floor_valid_s,
            invalid_local_request  => invalid_local_request,
            invalid_global_request => invalid_global_request,
            pending_requests       => pending_requests,
            serviced_floor         => serviced_floor
        );

    -- Instancia da Parte de Controle (PC)
    u_control_unit : entity work.elevator_control_unit
        port map (
            clk                   => clk,
            rst                   => rst,
            current_direction     => current_direction_s,
            request_at_current    => request_at_current_s,
            request_above         => request_above_s,
            request_below         => request_below_s,
            door_timer_done       => door_timer_done_s,
            local_request_valid   => local_request_valid,
            global_request_valid  => assigned_request_valid,
            local_floor_valid     => local_floor_valid_s,
            global_floor_valid    => global_floor_valid_s,
            load_local_request    => load_local_request_s,
            load_global_request   => load_global_request_s,
            clear_current_request => clear_current_request_s,
            move_up               => move_up_s,
            move_down             => move_down_s,
            door_timer_load       => door_timer_load_s,
            door_timer_enable     => door_timer_enable_s,
            direction_load        => direction_load_s,
            next_direction        => next_direction_s,
            current_state         => current_state,
            service_done          => service_done
        );

    current_direction <= current_direction_s;

end architecture structural;
