// --------------------------------------------------------
// RESET functional coverage subscriber
// --------------------------------------------------------
class logphy_reset_coverage extends uvm_subscriber #(logphy_reset_sample_t);
  `uvm_component_utils(logphy_reset_coverage)

  bit collecting, saw_reset_asserted, saw_reset_released, saw_exit;
  int unsigned resets_asserted, resets_released, exits;
  int unsigned passed[logphy_reset_scenario_e];

  covergroup pins_cg with function sample(logphy_reset_sample_t observed, bit entered_sbinit);
    option.per_instance = 1;
    reset_phase: coverpoint observed.reset_asserted iff (observed.lt_state == LT_RESET) {
      bins asserted = {1};
      bins released = {0};
    }
    phy_state: coverpoint observed.lt_state {
      bins reset_state = {LT_RESET};
      bins sbinit_state = {LT_SBINIT};
    }
    adapter_request: coverpoint observed.rdi_request iff
        (!observed.reset_asserted && observed.lt_state == LT_RESET) {
      bins nop = {RDI_NOP};
      bins active_request = {RDI_ACTIVE_REQ};
    }
    reset_exit: coverpoint entered_sbinit {
      bins reset_to_sbinit = {1};
    }
  endgroup

  covergroup cases_cg with function sample(logphy_reset_scenario_e scenario,
                                         logphy_trigger_e trigger,
                                         bit entered_sbinit, int unsigned remote_gap);
    option.per_instance = 1;
    scenario_pass: coverpoint scenario {
      bins no_trigger = {NO_TRIGGER};
      bins early_trigger = {EARLY_TRIGGER};
      bins no_power = {NO_POWER};
      bins no_pll = {NO_PLL};
      bins software_start = {SOFTWARE_START};
      bins adapter_start = {ADAPTER_START};
      bins remote_start = {REMOTE_START};
      bins remote_incomplete = {REMOTE_INCOMPLETE};
    }
    successful_trigger: coverpoint trigger iff (entered_sbinit) {
      bins software = {SW_TRIGGER};
      bins adapter = {RDI_TRIGGER};
      bins remote = {REMOTE_TRIGGER};
    }
    remote_spacing: coverpoint remote_gap iff (scenario == REMOTE_START) {
      bins short_gap = {[32:63]};
      bins long_gap = {[64:96]};
    }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    pins_cg = new;
    cases_cg = new;
  endfunction

  function void begin_case();
    collecting = 1;
    saw_reset_asserted = 0;
    saw_reset_released = 0;
    saw_exit = 0;
  endfunction

  function void write(logphy_reset_sample_t sample);
    bit entered_sbinit;
    if (!collecting || (!saw_reset_asserted && sample.reset_asserted !== 1'b1))
      return;
    entered_sbinit = sample.lt_state === LT_SBINIT && saw_reset_released && !saw_exit;
    pins_cg.sample(sample, entered_sbinit);

    if (sample.lt_state === LT_RESET) begin
      if (sample.reset_asserted)
        saw_reset_asserted = 1;
      else if (saw_reset_asserted)
        saw_reset_released = 1;
    end
    if (entered_sbinit) begin
      exits++;
      saw_exit = 1;
    end
  endfunction

  function void record_case(logphy_reset_case plan, bit success);
    collecting = 0;
    if (!success)
      return;
    resets_asserted += int'(saw_reset_asserted);
    resets_released += int'(saw_reset_released);
    passed[plan.scenario]++;
    cases_cg.sample(plan.scenario, plan.trigger, saw_exit, plan.remote_word_gap);
  endfunction

  function bit all_scenarios_passed();
    logphy_reset_scenario_e scenario = NO_TRIGGER;
    return passed.num() == scenario.num();
  endfunction

  function void report_phase(uvm_phase phase);
    logphy_reset_scenario_e scenario = NO_TRIGGER;
    string summary = "";
    super.report_phase(phase);
    for (int index = 0; index < scenario.num(); index++) begin
      int unsigned count = passed.exists(scenario) ? passed[scenario] : 0;
      summary = {summary, $sformatf(" %s=%0d", scenario.name(), count)};
      scenario = scenario.next();
    end
    `uvm_info("RESET_COVERAGE", $sformatf(
        "Reset assertions=%0d releases=%0d observed RESET->SBINIT=%0d. Passing scenarios:%s",
        resets_asserted, resets_released, exits, summary), UVM_LOW)
  endfunction
endclass
