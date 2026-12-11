// --------------------------------------------------------
// RESET AGENT
// --------------------------------------------------------
class reset_agent extends uvm_agent;
  `uvm_component_utils(reset_agent)

  uvm_sequencer #(reset_plan) sequencer;
  reset_driver driver;
  reset_monitor monitor;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    sequencer = new("sequencer", this);
    driver = reset_driver::type_id::create("driver", this);
    monitor = reset_monitor::type_id::create("monitor", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    driver.seq_item_port.connect(sequencer.seq_item_export);
  endfunction
endclass
