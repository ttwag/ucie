package logphy_uvm_pkg;
  timeunit 1ns;
  timeprecision 1ps;

  import uvm_pkg::*;
  `include "uvm_macros.svh"

  localparam int unsigned RESET_WAIT_CYCLES = 3_200_000;
  localparam logic [3:0] LT_RESET = 4'h0;
  localparam logic [3:0] LT_SBINIT = 4'h1;
  localparam logic [3:0] RDI_RESET = 4'h0;
  localparam logic [3:0] RDI_NOP = 4'h0;
  localparam logic [3:0] RDI_ACTIVE_REQ = 4'h1;
  localparam bit [63:0] SBINIT_PATTERN = 64'h5555_5555_5555_5555;

  typedef enum int {
    NO_TRIGGER, EARLY_TRIGGER, NO_POWER, NO_PLL, SOFTWARE_START, ADAPTER_START,
    REMOTE_START, REMOTE_INCOMPLETE
  } logphy_reset_scenario_e;

  typedef enum int {SW_TRIGGER, RDI_TRIGGER, REMOTE_TRIGGER} logphy_trigger_e;
  typedef enum int {PREPARE_PINS, ASSERT_RESET, RELEASE_RESET, SEND_TRIGGER}
      logphy_pin_action_e;

  typedef struct packed {
    logic reset_asserted;
    logic [3:0] lt_state, rdi_state, rdi_request;
    logic [4:0] substate;
    logic [3:0] freq_sel;
    logic inband_present, tx_ready, rx_valid;
    logic training_timeout, fatal_training_error;
    logic mainband_enabled, sideband_enabled;
    logic sideband_tx_activity;
  } logphy_reset_sample_t;

  // --------------------------------------------------------
  // RESET run configuration
  // --------------------------------------------------------
  class logphy_reset_config extends uvm_object;
    `uvm_object_utils(logphy_reset_config)

    rand int unsigned case_count;
    int unsigned min_cases = 4;
    int unsigned max_cases = 8;

    constraint count_c { case_count inside {[min_cases:max_cases]}; }

    function new(string name = "logphy_reset_config");
      super.new(name);
    endfunction
  endclass

  `include "logphy_uvm_sequence_item.svh"
  `include "logphy_uvm_sequencer.svh"
  `include "logphy_uvm_driver.svh"
  `include "logphy_uvm_agent.svh"
  `include "logphy_uvm_monitor.svh"
  `include "logphy_uvm_scoreboard.svh"
  `include "logphy_uvm_coverage.svh"
  `include "logphy_uvm_env.svh"
  `include "logphy_uvm_sequence.svh"
  `include "logphy_uvm_test.svh"
endpackage
