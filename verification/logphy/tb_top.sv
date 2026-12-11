module tb_top;
  timeunit 1ns; timeprecision 1ps;
  import uvm_pkg::*;
  import logphy_wake_pkg::*;

  logic clock = 1'b0;
  wire reset = ctrl.reset_request;
  logic clocks_ready = 1'b0;

  always #5ns clock = ~clock;

  // Create the four interface instances.
  ucie_rdi_if rdi (
      .reset(reset),
      .lclk (clock)
  );

  logical_phy_afe_if afe (
      .reset(reset),
      .clock(clock)
  );

  logical_phy_sideband_if sideband (
      .reset(reset),
      .clock(clock)
  );

  logical_phy_control_if ctrl (
      .clock(clock),
      .reset(reset)
  );

  logphy_wrapper dut (.*);
  logphy_assertions rdi_assertions (
      .rdi(rdi),
      .afe(afe),
      .lt_state(ctrl.status_ltState)
  );

  task automatic drive_rdi_idle();
    rdi.lp_irdy = 'b0;
    rdi.lp_valid = 'b0;
    rdi.lp_data = 'b0;
    rdi.lp_state_req = 'b0;
    rdi.lp_linkerror = 'b0;
    rdi.lp_stallack = 'b0;
    rdi.lp_clk_ack = 'b0;
    rdi.lp_wake_req = 'b0;
    rdi.lp_cfg = 'b0;
    rdi.lp_cfg_vld = 'b0;
    rdi.lp_cfg_crd = 'b0;
  endtask

  task automatic randomize_afe_inputs();
    afe.mainband_tx_ready = $urandom_range(1, 0);
    afe.mainband_rx_valid = $urandom_range(1, 0);

    foreach (afe.mainband_rx_bits_data[lane]) begin
      afe.mainband_rx_bits_data[lane] = $urandom();
    end

    afe.mainband_rx_bits_valid        = $urandom();
    afe.mainband_rx_bits_clkP         = $urandom();
    afe.mainband_rx_bits_clkN         = $urandom();
    afe.mainband_rx_bits_trk          = $urandom();

    afe.status_pllLock                = $urandom_range(1, 0);
    afe.status_clocksUngatedAndStable = $urandom_range(1, 0);
    afe.status_txSelfCalDone          = $urandom_range(1, 0);
  endtask

  task automatic randomize_sideband_inputs();
    sideband.sidebandLink_in_bits = $urandom_range(1, 0);
    sideband.sidebandLink_in_fwClock = $urandom_range(1, 0);
  endtask

  task automatic randomize_ctrl_inputs();
    ctrl.ctrl_pwrGood                                  = $urandom_range(1, 0);
    ctrl.ctrl_retryTrainingAmt                         = $urandom();

    ctrl.ctrl_localPhyParamSettings_valid              = $urandom_range(1, 0);
    ctrl.ctrl_localPhyParamSettings_bits_voltageSwing  = $urandom();
    ctrl.ctrl_localPhyParamSettings_bits_maxDataRate   = $urandom();
    ctrl.ctrl_localPhyParamSettings_bits_clockMode     = $urandom_range(1, 0);
    ctrl.ctrl_localPhyParamSettings_bits_clockPhase    = $urandom_range(1, 0);
    ctrl.ctrl_localPhyParamSettings_bits_ucieSx8       = $urandom_range(1, 0);
    ctrl.ctrl_localPhyParamSettings_bits_sbFeatExt     = $urandom_range(1, 0);
    ctrl.ctrl_localPhyParamSettings_bits_txAdjRuntime  = $urandom_range(1, 0);
    ctrl.ctrl_localPhyParamSettings_bits_moduleId      = $urandom();

    ctrl.ctrl_linkTrainingParameters_clockPhase        = $urandom();
    ctrl.ctrl_linkTrainingParameters_dataPattern       = $urandom();
    ctrl.ctrl_linkTrainingParameters_validPattern      = $urandom();
    ctrl.ctrl_linkTrainingParameters_patternMode       = $urandom_range(1, 0);
    ctrl.ctrl_linkTrainingParameters_iterationCount    = $urandom();
    ctrl.ctrl_linkTrainingParameters_idleCount         = $urandom();
    ctrl.ctrl_linkTrainingParameters_burstCount        = $urandom();
    ctrl.ctrl_linkTrainingParameters_maxErrorThreshold = $urandom();
    ctrl.ctrl_linkTrainingParameters_comparisonMode    = $urandom_range(1, 0);

    ctrl.ctrl_swStartLinkTraining                      = $urandom_range(1, 0);
    ctrl.ctrl_swRetrainRequest                         = $urandom_range(1, 0);
    ctrl.ctrl_linkOpParamOverride                      = $urandom_range(1, 0);
    ctrl.ctrl_clockPhaseSelect                         = $urandom();
    ctrl.ctrl_maxErrorThresholdPerLane                 = $urandom();
    ctrl.ctrl_changeInRuntimeLinkCtrlRegsDetected      = $urandom_range(1, 0);
    ctrl.ctrl_runtimeLinkCtrlBusyBit                   = $urandom_range(1, 0);
    ctrl.ctrl_runtimeRequestForRepair                  = $urandom_range(1, 0);
  endtask

  task automatic reset_dut();
    // drive all rdi lp signals to zero
    drive_rdi_idle();

    // randomize unrelated afe, sideband, ctrl input signals
    randomize_afe_inputs();
    randomize_sideband_inputs();
    randomize_ctrl_inputs();

    // trigger reset
    repeat (2) @(posedge clock);
    @(negedge clock);
    ctrl.reset_request = 1'b0;
  endtask

  initial begin
    if ($test$plusargs("dump_waves")) begin
      $dumpfile("logphy.vcd");
      $dumpvars(0, tb_top);
    end
  end

  initial begin
    uvm_config_db#(virtual ucie_rdi_if)::set(null, "uvm_test_top", "rdi", rdi);
    uvm_config_db#(virtual logical_phy_afe_if)::set(null, "uvm_test_top", "afe", afe);
    run_test("logphy_delayed_wake_test");
  end

  initial begin
    reset_dut();
  end
endmodule
