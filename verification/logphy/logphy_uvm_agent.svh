// --------------------------------------------------------
// Local control agent
// --------------------------------------------------------
class logphy_control_agent extends uvm_agent;
  `uvm_component_utils(logphy_control_agent)

  logphy_pin_sequencer sequencer;
  logphy_control_driver driver;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (get_is_active() == UVM_ACTIVE) begin
      sequencer = logphy_pin_sequencer::type_id::create("sequencer", this);
      driver = logphy_control_driver::type_id::create("driver", this);
    end
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if (get_is_active() == UVM_ACTIVE)
      driver.seq_item_port.connect(sequencer.seq_item_export);
  endfunction
endclass

// --------------------------------------------------------
// RDI Adapter agent
// --------------------------------------------------------
class logphy_rdi_agent extends uvm_agent;
  `uvm_component_utils(logphy_rdi_agent)

  logphy_pin_sequencer sequencer;
  logphy_rdi_driver driver;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (get_is_active() == UVM_ACTIVE) begin
      sequencer = logphy_pin_sequencer::type_id::create("sequencer", this);
      driver = logphy_rdi_driver::type_id::create("driver", this);
    end
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if (get_is_active() == UVM_ACTIVE)
      driver.seq_item_port.connect(sequencer.seq_item_export);
  endfunction
endclass

// --------------------------------------------------------
// Electrical PHY and remote partner agent
// --------------------------------------------------------
class logphy_remote_agent extends uvm_agent;
  `uvm_component_utils(logphy_remote_agent)

  logphy_pin_sequencer sequencer;
  logphy_remote_driver driver;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (get_is_active() == UVM_ACTIVE) begin
      sequencer = logphy_pin_sequencer::type_id::create("sequencer", this);
      driver = logphy_remote_driver::type_id::create("driver", this);
    end
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if (get_is_active() == UVM_ACTIVE)
      driver.seq_item_port.connect(sequencer.seq_item_export);
  endfunction
endclass
