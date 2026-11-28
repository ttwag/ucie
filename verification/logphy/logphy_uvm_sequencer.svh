// --------------------------------------------------------
// Pin command sequencer
// --------------------------------------------------------
class logphy_pin_sequencer extends uvm_sequencer #(logphy_pin_item);
  `uvm_component_utils(logphy_pin_sequencer)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
endclass

// --------------------------------------------------------
// Virtual sequencer for the LogPHY agents
// --------------------------------------------------------
class logphy_virtual_sequencer extends uvm_sequencer #(uvm_sequence_item);
  `uvm_component_utils(logphy_virtual_sequencer)

  logphy_pin_sequencer control, rdi, remote;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction
endclass
