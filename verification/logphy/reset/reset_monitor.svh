// --------------------------------------------------------
// RESET MONITOR
// --------------------------------------------------------
class reset_monitor extends uvm_monitor;
  `uvm_component_utils(reset_monitor)

  virtual logical_phy_control_if control;
  virtual ucie_rdi_if rdi;
  virtual logical_phy_afe_if afe;
  uvm_analysis_port #(reset_sample_t) samples;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    samples = new("samples", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual logical_phy_control_if)::get(this, "", "control", control) ||
        !uvm_config_db#(virtual ucie_rdi_if)::get(this, "", "rdi", rdi) ||
        !uvm_config_db#(virtual logical_phy_afe_if)::get(this, "", "afe", afe))
      `uvm_fatal("RESET_MONITOR", "Missing control, RDI, or AFE interface")
  endfunction

  task run_phase(uvm_phase phase);
    bit was_in_reset;
    forever begin
      reset_sample_t sample;
      bit in_reset, settling;

      @(posedge control.clock);
      sample = '{reset_asserted: control.reset,
                 power_good: control.ctrl_pwrGood,
                 pll_locked: afe.status_pllLock,
                 software_start: control.ctrl_swStartLinkTraining,
                 lt_state: control.status_ltState,
                 substate: control.status_currentState,
                 rdi_state: rdi.pl_state_sts,
                 rdi_request: rdi.lp_state_req};

      in_reset = sample.reset_asserted === 1'b1;
      settling = in_reset && !was_in_reset;
      was_in_reset = in_reset;

      // Give synchronous reset one edge to settle before checking every sample.
      if (!settling) samples.write(sample);
    end
  endtask
endclass
