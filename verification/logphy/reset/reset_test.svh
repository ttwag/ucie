// --------------------------------------------------------
// RESET TEST
// --------------------------------------------------------
class reset_test extends uvm_test;
  `uvm_component_utils(reset_test)

  reset_env env;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    env = reset_env::type_id::create("env", this);
  endfunction

  task run_phase(uvm_phase phase);
    reset_sequence seq = reset_sequence::type_id::create("reset_trials");
    phase.raise_objection(this);
    seq.start(env.agent.sequencer);
    phase.drop_objection(this);
  endtask
endclass
