// --------------------------------------------------------
// RESET status and interface monitor
// --------------------------------------------------------
class logphy_reset_monitor extends uvm_monitor;
  `uvm_component_utils(logphy_reset_monitor)

  virtual logical_phy_status_if status_vif;
  virtual ucie_rdi_if rdi_vif;
  virtual logical_phy_analog_if analog_vif;
  uvm_analysis_port #(logphy_reset_sample_t) samples;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    samples = new("samples", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual logical_phy_status_if)::get(this, "", "status", status_vif) ||
        !uvm_config_db#(virtual ucie_rdi_if)::get(this, "", "rdi", rdi_vif) ||
        !uvm_config_db#(virtual logical_phy_analog_if)::get(this, "", "analog", analog_vif))
      `uvm_fatal("VIF", "Missing status, RDI, or electrical PHY interface")
  endfunction

  function logphy_reset_sample_t sample_pins();
    logphy_reset_sample_t sample;
    sample.reset_asserted = rdi_vif.reset;
    sample.lt_state = status_vif.training.ltState;
    sample.substate = status_vif.training.currentState;
    sample.rdi_state = rdi_vif.pl_state_sts;
    sample.rdi_request = rdi_vif.lp_state_req;
    sample.freq_sel = status_vif.link.freqSel;
    sample.inband_present = rdi_vif.pl_inband_pres;
    sample.tx_ready = rdi_vif.pl_trdy;
    sample.rx_valid = rdi_vif.pl_valid;
    sample.training_timeout = status_vif.training.trainingTimedout;
    sample.fatal_training_error = status_vif.training.fatalTrainingError;
    sample.mainband_enabled = |{analog_vif.ctrl.mbTxDataEn, analog_vif.ctrl.mbTxClkEn,
                                 analog_vif.ctrl.mbTxValidEn, analog_vif.ctrl.mbTxTrackEn,
                                 analog_vif.ctrl.mbRxDataEn, analog_vif.ctrl.mbRxClkEn,
                                 analog_vif.ctrl.mbRxValidEn, analog_vif.ctrl.mbRxTrackEn};
    sample.sideband_enabled = &{analog_vif.ctrl.sbTxDataEn, analog_vif.ctrl.sbTxClkEn,
                                 analog_vif.ctrl.sbRxDataEn, analog_vif.ctrl.sbRxClkEn};
    sample.sideband_tx_activity = |{analog_vif.sideband_tx.d0, analog_vif.sideband_tx.d1,
                                     analog_vif.sideband_tx.fwClockD0,
                                     analog_vif.sideband_tx.fwClockD1};
    return sample;
  endfunction

  task run_phase(uvm_phase phase);
    logphy_reset_sample_t previous, sample;
    bit sampled;
    forever begin
      @(posedge status_vif.clock);
      sample = sample_pins();
      // Publish while reset is held so a test armed mid-reset gets a sample.
      if (!sampled || sample.reset_asserted || sample !== previous) begin
        samples.write(sample);
        previous = sample;
        sampled = 1;
      end
    end
  endtask
endclass
