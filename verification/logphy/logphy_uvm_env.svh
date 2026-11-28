// --------------------------------------------------------
// LogPHY UVM environment
// --------------------------------------------------------
class logphy_env extends uvm_env;
  `uvm_component_utils(logphy_env)

  logphy_control_agent control;
  logphy_rdi_agent rdi;
  logphy_remote_agent remote;
  logphy_reset_monitor reset_monitor;
  logphy_reset_scoreboard reset_scoreboard;
  logphy_reset_coverage reset_coverage;
  logphy_virtual_sequencer sequencer;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    control = logphy_control_agent::type_id::create("control", this);
    rdi = logphy_rdi_agent::type_id::create("rdi", this);
    remote = logphy_remote_agent::type_id::create("remote", this);
    reset_monitor = logphy_reset_monitor::type_id::create("reset_monitor", this);
    reset_scoreboard = logphy_reset_scoreboard::type_id::create("reset_scoreboard", this);
    reset_coverage = logphy_reset_coverage::type_id::create("reset_coverage", this);
    sequencer = logphy_virtual_sequencer::type_id::create("sequencer", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    sequencer.control = control.sequencer;
    sequencer.rdi = rdi.sequencer;
    sequencer.remote = remote.sequencer;
    reset_monitor.samples.connect(reset_scoreboard.samples);
    reset_monitor.samples.connect(reset_coverage.analysis_export);
  endfunction
endclass
