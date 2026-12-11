package reset_pkg;
  timeunit 1ps;
  timeprecision 1ps;

  import uvm_pkg::*;
  `include "uvm_macros.svh"

  // Clock and Randomization Parameters
  localparam time CLOCK_PERIOD = 1250ps;
  localparam time MIN_RESET_TIME = 4ms;
  localparam time MAX_RESET_TIME = 8ms; // Not specified in the spec, used for tb only
  localparam int  MAX_RESET_CASES = 1000;
  localparam int  MIN_RESET_CYCLES = int'(MIN_RESET_TIME / CLOCK_PERIOD);
  localparam int  EARLIEST_GUARD_OFFSET = -MIN_RESET_CYCLES;
  localparam int  LATEST_GUARD_OFFSET = int'((MAX_RESET_TIME - MIN_RESET_TIME) / CLOCK_PERIOD) - 10; // Leave room for sampling results

  // State Parameters
  localparam logic [3:0] LT_RESET = 4'h0;        // control.status_ltState
  localparam logic [3:0] LT_SBINIT = 4'h1;       // control.status_ltState
  localparam logic [3:0] RDI_RESET = 4'h0;       // PL status on rdi.pl_state_sts
  localparam logic [3:0] RDI_NOP = 4'h0;         // LP request on rdi.lp_state_req
  localparam logic [3:0] RDI_ACTIVE_REQ = 4'h1;  // LP request on rdi.lp_state_req

  function automatic void initialize_idle_inputs(
    virtual logical_phy_control_if control,
    virtual ucie_rdi_if rdi,
    virtual logical_phy_afe_if afe,
    virtual logical_phy_sideband_if sideband
  );
    // Start in reset with power-good and software start deasserted.
    control.reset_request = 1'b1;
    control.ctrl_pwrGood = '0;
    control.ctrl_swStartLinkTraining = '0;

    // Use a zero retry budget and leave parameter updates and runtime requests inactive.
    control.ctrl_retryTrainingAmt = '0;
    control.ctrl_localPhyParamSettings_valid = '0;
    control.ctrl_localPhyParamSettings_bits_voltageSwing = '0;
    control.ctrl_localPhyParamSettings_bits_maxDataRate = '0;
    control.ctrl_localPhyParamSettings_bits_clockMode = '0;
    control.ctrl_localPhyParamSettings_bits_clockPhase = '0;
    control.ctrl_localPhyParamSettings_bits_ucieSx8 = '0;
    control.ctrl_localPhyParamSettings_bits_sbFeatExt = '0;
    control.ctrl_localPhyParamSettings_bits_txAdjRuntime = '0;
    control.ctrl_localPhyParamSettings_bits_moduleId = '0;
    control.ctrl_linkTrainingParameters_clockPhase = '0;
    control.ctrl_linkTrainingParameters_dataPattern = '0;
    control.ctrl_linkTrainingParameters_validPattern = '0;
    control.ctrl_linkTrainingParameters_patternMode = '0;
    control.ctrl_linkTrainingParameters_iterationCount = '0;
    control.ctrl_linkTrainingParameters_idleCount = '0;
    control.ctrl_linkTrainingParameters_burstCount = '0;
    control.ctrl_linkTrainingParameters_maxErrorThreshold = '0;
    control.ctrl_linkTrainingParameters_comparisonMode = '0;
    control.ctrl_swRetrainRequest = '0;
    control.ctrl_linkOpParamOverride = '0;
    control.ctrl_clockPhaseSelect = '0;
    control.ctrl_maxErrorThresholdPerLane = '0;
    control.ctrl_changeInRuntimeLinkCtrlRegsDetected = '0;
    control.ctrl_runtimeLinkCtrlBusyBit = '0;
    control.ctrl_runtimeRequestForRepair = '0;

    // The Adapter starts idle and sends no traffic during these tests.
    rdi.lp_irdy = '0;
    rdi.lp_valid = '0;
    rdi.lp_data = '0;
    rdi.lp_state_req = RDI_NOP;
    rdi.lp_linkerror = '0;
    rdi.lp_stallack = '0;
    rdi.lp_clk_ack = '0;
    rdi.lp_wake_req = '0;
    rdi.lp_cfg = '0;
    rdi.lp_cfg_vld = '0;
    rdi.lp_cfg_crd = '0;

    // Hold the remote lanes idle and keep the local mainband transmitter ready.
    afe.mainband_rx_valid = '0;
    afe.mainband_rx_bits_valid = '0;
    afe.mainband_rx_bits_clkP = '0;
    afe.mainband_rx_bits_clkN = '0;
    afe.mainband_rx_bits_trk = '0;
    afe.mainband_rx_bits_data = '{default:'0};
    afe.status_pllLock = '0;
    afe.status_clocksUngatedAndStable = '0;
    afe.status_txSelfCalDone = '0;
    afe.mainband_tx_ready = 1'b1;
    sideband.sidebandLink_in_bits = '0;
    sideband.sidebandLink_in_fwClock = '0;
  endfunction

  typedef enum int {SW_TRIGGER, RDI_TRIGGER} reset_trigger_e;
  typedef enum int {NO_TRIGGER, EARLY_TRIGGER, NO_POWER, NO_PLL, SOFTWARE_START, ADAPTER_START} reset_scenario_e;

  typedef struct packed {
    logic reset_asserted, power_good, pll_locked, software_start;
    logic [3:0] lt_state, rdi_state, rdi_request;
    logic [4:0] substate;
  } reset_sample_t;

  typedef struct packed {
    reset_scenario_e scenario;
    reset_trigger_e trigger;
    bit passed, observed_rdi, entered_sbinit;
    int signed observed_offset;
  } reset_result_t;

  `uvm_analysis_imp_decl(_trial_started)

  `include "reset_plan.svh"
  `include "reset_coverage.svh"
  `include "reset_scoreboard.svh"
  `include "reset_driver.svh"
  `include "reset_monitor.svh"
  `include "reset_agent.svh"
  `include "reset_sequence.svh"
  `include "reset_env.svh"
  `include "reset_test.svh"
endpackage
