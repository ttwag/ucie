// --------------------------------------------------------
// Shared LogPHY test setup
// --------------------------------------------------------
virtual class logphy_base_test extends uvm_test;
  logphy_env env;
  virtual logical_phy_control_if vif;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual logical_phy_control_if)::get(this, "", "control", vif))
      `uvm_fatal("VIF", "Missing local control interface")
    env = logphy_env::type_id::create("env", this);
  endfunction
endclass

// --------------------------------------------------------
// Constraint-random RESET test
// --------------------------------------------------------
class logphy_reset_test extends logphy_base_test;
  `uvm_component_utils(logphy_reset_test)

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  task run_phase(uvm_phase phase);
    logphy_reset_config config_item;
    logphy_reset_scenario_e selected = NO_TRIGGER;
    string mode = "random";
    int unsigned seed = 1;
    int unsigned override_count;
    bit random_scenario, sweep_scenarios;

    phase.raise_objection(this);
    config_item = logphy_reset_config::type_id::create("config");
    void'($value$plusargs("LOGPHY_SEED=%d", seed));
    void'($value$plusargs("LOGPHY_SCENARIO=%s", mode));
    random_scenario = mode == "random";
    sweep_scenarios = mode == "sweep";

    if (sweep_scenarios) begin
      config_item.min_cases = selected.num();
      config_item.max_cases = selected.num();
    end else begin
      if (!random_scenario) begin
        for (int index = 0; index < selected.num() && selected.name() != mode; index++)
          selected = selected.next();
        if (selected.name() != mode)
          `uvm_fatal("RESET_CONFIG", $sformatf("Unknown scenario %s", mode))
      end
      void'($value$plusargs("LOGPHY_MIN_CASES=%d", config_item.min_cases));
      void'($value$plusargs("LOGPHY_MAX_CASES=%d", config_item.max_cases));
      if ($value$plusargs("LOGPHY_CASES=%d", override_count)) begin
        config_item.min_cases = override_count;
        config_item.max_cases = override_count;
      end
    end

    if (config_item.min_cases == 0 || config_item.min_cases > config_item.max_cases ||
        config_item.max_cases > 100)
      `uvm_fatal("RESET_CONFIG", "Case bounds must satisfy 1 <= min <= max <= 100")
    config_item.srandom(seed);
    if (config_item.randomize() == 0)
      `uvm_fatal("RESET_RANDOMIZE", "Could not randomize case count")
    `uvm_info("RESET_RUN", $sformatf("seed=%0d mode=%s cases=%0d", seed, mode,
                                   config_item.case_count), UVM_LOW)

    for (int unsigned index = 0; index < config_item.case_count; index++) begin
      logphy_reset_case plan = logphy_reset_case::type_id::create($sformatf("plan_%0d", index));
      logphy_reset_sequence seq = logphy_reset_sequence::type_id::create($sformatf("seq_%0d", index));
      plan.srandom(seed + index + 1);
      if (random_scenario) begin
        if (plan.randomize() == 0)
          `uvm_fatal("RESET_RANDOMIZE", "Could not randomize RESET case")
      end else if ((plan.randomize() with { scenario == local::selected; }) == 0) begin
        `uvm_fatal("RESET_RANDOMIZE", "Could not randomize delays for selected RESET scenario")
      end
      `uvm_info("RESET_CASE", $sformatf("case=%0d %s", index + 1, plan.convert2string()), UVM_LOW)
      seq.vif = vif;
      seq.plan = plan;
      seq.scoreboard = env.reset_scoreboard;
      env.reset_coverage.begin_case();
      seq.start(env.sequencer);
      env.reset_coverage.record_case(plan, seq.passed);
      `uvm_info("RESET_RESULT", $sformatf("case=%0d scenario=%s result=%s", index + 1,
                                         plan.scenario.name(), seq.passed ? "PASS" : "FAIL"), UVM_LOW)
      if (sweep_scenarios)
        selected = selected.next();
    end
    if (sweep_scenarios && !env.reset_coverage.all_scenarios_passed())
      `uvm_error("RESET_COVERAGE", "Sweep did not pass every RESET scenario")

    phase.drop_objection(this);
  endtask
endclass
