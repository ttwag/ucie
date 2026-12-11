module reset_top;
  timeunit 1ps;
  timeprecision 1ps;

  import uvm_pkg::*;
  import reset_pkg::*;

  // Budget for each trial's deadline after release, plus 32 cycles for reset and setup.
  localparam time WATCHDOG_LIMIT = time'(MAX_RESET_CASES) * (MAX_RESET_TIME + 32 * CLOCK_PERIOD);

  bit clock = 0;
  always #(CLOCK_PERIOD / 2) clock = ~clock;
  wire reset = control.reset_request;

  logical_phy_control_if control(.clock(clock), .reset(reset));
  ucie_rdi_if rdi(.reset(reset), .lclk(clock));
  logical_phy_afe_if afe(.reset(reset), .clock(clock));
  logical_phy_sideband_if sideband(.reset(reset), .clock(clock));
  logphy_wrapper dut(.rdi(rdi), .ctrl(control), .afe(afe), .sideband(sideband));

  initial begin
    initialize_idle_inputs(control, rdi, afe, sideband);
    uvm_config_db#(virtual logical_phy_control_if)::set(null, "uvm_test_top*", "control", control);
    uvm_config_db#(virtual ucie_rdi_if)::set(null, "uvm_test_top.*", "rdi", rdi);
    uvm_config_db#(virtual logical_phy_afe_if)::set(null, "uvm_test_top.*", "afe", afe);
    uvm_config_db#(virtual logical_phy_sideband_if)::set(null, "uvm_test_top.*", "sideband", sideband);
    run_test("reset_test");
  end

  initial begin
    #WATCHDOG_LIMIT;
    $fatal(1, "RESET test watchdog expired");
  end
endmodule
