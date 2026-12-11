// --------------------------------------------------------
// RESET ENVIRONMENT
// --------------------------------------------------------
class reset_env extends uvm_env;
  `uvm_component_utils(reset_env)

  reset_agent agent;
  reset_scoreboard scoreboard;
  reset_coverage coverage;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    agent = reset_agent::type_id::create("agent", this);
    scoreboard = reset_scoreboard::type_id::create("scoreboard", this);
    coverage = reset_coverage::type_id::create("coverage", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    agent.monitor.samples.connect(coverage.analysis_export);
    agent.monitor.samples.connect(scoreboard.samples);
    agent.driver.trial_started.connect(scoreboard.trial_started);
    agent.driver.trial_started.connect(coverage.trial_started);
    scoreboard.results.connect(coverage.results);
    scoreboard.results.connect(agent.driver.results);
  endfunction
endclass
