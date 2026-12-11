// --------------------------------------------------------
// RESET DRIVER
// --------------------------------------------------------
class reset_driver extends uvm_driver #(reset_plan);
  `uvm_component_utils(reset_driver)

  virtual logical_phy_control_if control;
  virtual ucie_rdi_if rdi;
  virtual logical_phy_afe_if afe;
  uvm_analysis_port #(reset_plan) trial_started;
  uvm_analysis_imp_result #(reset_result_t, reset_driver) results;
  bit trial_complete;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    trial_started = new("trial_started", this);
    results = new("results", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual logical_phy_control_if)::get(this, "", "control", control) ||
        !uvm_config_db#(virtual ucie_rdi_if)::get(this, "", "rdi", rdi) ||
        !uvm_config_db#(virtual logical_phy_afe_if)::get(this, "", "afe", afe))
      `uvm_fatal("RESET_DRIVER", "Missing control, RDI, or AFE interface")
  endfunction

  // Continuously driving task
  task run_phase(uvm_phase phase);
    assert_reset();
    rdi.lp_state_req = RDI_NOP;
    afe.status_pllLock = 0;
    forever begin
      reset_plan plan;
      seq_item_port.get_next_item(plan);
      trial_complete = 0;
      trial_started.write(plan);
      drive_reset(plan);
      if (plan.scenario != NO_TRIGGER) begin
        repeat (MIN_RESET_CYCLES + plan.guard_offset) @(negedge control.clock);
        drive_trigger(plan);
      end
      wait (trial_complete);
      seq_item_port.item_done();
    end
  endtask

  // Driving the software/adapter trigger based on the plan
  task drive_trigger(reset_plan plan);
    repeat (plan.trigger_dispatch_cycles()) @(negedge control.clock);
    if (plan.trigger == SW_TRIGGER) begin
      control.ctrl_swStartLinkTraining = 1;
      @(negedge control.clock);
      control.ctrl_swStartLinkTraining = 0;
    end else begin
      rdi.lp_state_req = RDI_ACTIVE_REQ;
    end
  endtask

  function void write_result(reset_result_t result);
    trial_complete = result.passed;
  endfunction

  // Reset the DUT
  task drive_reset(reset_plan plan);
    @(negedge control.clock);
    assert_reset();
    rdi.lp_state_req = RDI_NOP;
    afe.status_pllLock = plan.pll_locked();
    repeat (plan.reset_cycles) @(negedge control.clock);
    control.ctrl_pwrGood = plan.power_good();
    control.reset_request = 0;
  endtask

  function void assert_reset();
    control.reset_request = 1'b1;
    control.ctrl_pwrGood = 1'b0;
    control.ctrl_swStartLinkTraining = 1'b0;
  endfunction
endclass
