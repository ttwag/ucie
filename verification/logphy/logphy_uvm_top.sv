module logphy_uvm_top;
  timeunit 1ns;
  timeprecision 1ps;

  import uvm_pkg::*;
  import logphy_uvm_pkg::*;

  bit clock = 0;
  always #625ps clock = ~clock;

  logphy_reset_if reset_control();
  logical_phy_control_if control(clock);
  ucie_rdi_if rdi(.reset(reset_control.reset), .lclk(clock));
  logical_phy_status_if status(clock);
  logical_phy_analog_if analog(clock);

  logphy_wrapper dut(.reset_control(reset_control), .rdi(rdi), .ctrl(control),
                     .status(status), .analog(analog));

  initial begin
    uvm_config_db#(virtual ucie_rdi_if)::set(null, "uvm_test_top.env.*", "rdi", rdi);
    uvm_config_db#(virtual logical_phy_control_if)::set(null, "uvm_test_top*", "control", control);
    uvm_config_db#(virtual logphy_reset_if)::set(null, "uvm_test_top.env.*", "reset", reset_control);
    uvm_config_db#(virtual logical_phy_status_if)::set(null, "uvm_test_top.env.*", "status", status);
    uvm_config_db#(virtual logical_phy_analog_if)::set(null, "uvm_test_top.env.*", "analog", analog);
    run_test("logphy_reset_test");
  end

  initial begin
    #500ms;
    $fatal(1, "LogPHY RESET testbench watchdog expired");
  end
endmodule
