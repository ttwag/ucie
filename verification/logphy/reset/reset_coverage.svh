// --------------------------------------------------------
// RESET COVERAGE
// --------------------------------------------------------
`uvm_analysis_imp_decl(_result)

class reset_coverage extends uvm_subscriber #(reset_sample_t);
  `uvm_component_utils(reset_coverage)

  uvm_analysis_imp_trial_started #(reset_plan, reset_coverage) trial_started;
  uvm_analysis_imp_result #(reset_result_t, reset_coverage) results;

  bit collecting, saw_asserted_reset, saw_released_reset, saw_sbinit;

  covergroup reset_cg with function sample(
      reset_scenario_e scenario, bit from_rdi, int signed offset, bit entered_sbinit);
    option.per_instance = 1;

    scenario_pass: coverpoint scenario {
      bins no_trigger = {NO_TRIGGER};
      bins early_trigger = {EARLY_TRIGGER};
      bins no_power = {NO_POWER};
      bins no_pll = {NO_PLL};
      bins software_start = {SOFTWARE_START};
      bins adapter_start = {ADAPTER_START};
    }

    timing_case: coverpoint scenario iff (scenario != NO_TRIGGER) {
      bins early_trigger = {EARLY_TRIGGER};
      bins no_power = {NO_POWER};
      bins no_pll = {NO_PLL};
      bins software_start = {SOFTWARE_START};
      bins adapter_start = {ADAPTER_START};
    }
    near_guard: coverpoint (offset inside {[-16:16]}) iff (scenario != NO_TRIGGER) {
      bins far_window = {0};
      bins near_window = {1};
    }
    scenario_by_window: cross timing_case, near_guard;

    early_trigger_source: coverpoint from_rdi iff (scenario == EARLY_TRIGGER) {
      bins software = {0};
      bins adapter = {1};
    }
    early_trigger_by_window: cross early_trigger_source, near_guard iff (scenario == EARLY_TRIGGER);

    blocked_condition: coverpoint scenario iff (scenario inside {NO_POWER, NO_PLL}) {
      bins power = {NO_POWER};
      bins pll = {NO_PLL};
    }
    blocked_trigger: coverpoint from_rdi iff (scenario inside {NO_POWER, NO_PLL}) {
      bins software = {0};
      bins adapter = {1};
    }
    blocked_condition_by_trigger: cross blocked_condition, blocked_trigger;
    terminal_state: coverpoint entered_sbinit {
      bins stayed_in_reset = {0};
      bins entered_sbinit = {1};
    }
  endgroup

  covergroup pins_cg with function sample(reset_sample_t observed, bit entered_sbinit);
    option.per_instance = 1;

    reset_phase: coverpoint observed.reset_asserted iff (observed.lt_state == LT_RESET) {
      bins asserted = {1};
      bins released = {0};
    }

    phy_state: coverpoint observed.lt_state {
      bins reset_state = {LT_RESET};
      bins sbinit_state = {LT_SBINIT};
    }

    adapter_request: coverpoint observed.rdi_request iff (!observed.reset_asserted && observed.lt_state == LT_RESET) {
      bins nop = {RDI_NOP};
      bins active_request = {RDI_ACTIVE_REQ};
    }

    reset_exit: coverpoint entered_sbinit {
      bins reset_to_sbinit = {1};
    }
  endgroup

  covergroup cases_cg with function sample(reset_scenario_e scenario, reset_trigger_e trigger, bit entered_sbinit);
    option.per_instance = 1;

    scenario_pass: coverpoint scenario {
      bins no_trigger = {NO_TRIGGER};
      bins early_trigger = {EARLY_TRIGGER};
      bins no_power = {NO_POWER};
      bins no_pll = {NO_PLL};
      bins software_start = {SOFTWARE_START};
      bins adapter_start = {ADAPTER_START};
    }

    successful_trigger: coverpoint trigger iff (entered_sbinit) {
      bins software = {SW_TRIGGER};
      bins adapter = {RDI_TRIGGER};
    }
  endgroup

  function new(string name, uvm_component parent);
    super.new(name, parent);
    trial_started = new("trial_started", this);
    results = new("results", this);
    reset_cg = new;
    pins_cg = new;
    cases_cg = new;
  endfunction

  function void write_trial_started(reset_plan plan);
    collecting = 1;
    saw_asserted_reset = 0;
    saw_released_reset = 0;
    saw_sbinit = 0;
  endfunction

  function void write(reset_sample_t sample);
    bit entered_sbinit;
    if (!collecting || saw_sbinit || (!saw_asserted_reset && sample.reset_asserted !== 1'b1))
      return;
    saw_asserted_reset = 1;
    saw_released_reset |= sample.reset_asserted === 1'b0 && sample.lt_state === LT_RESET;
    entered_sbinit = sample.lt_state === LT_SBINIT && saw_released_reset;
    pins_cg.sample(sample, entered_sbinit);
    saw_sbinit |= entered_sbinit;
  endfunction

  function void write_result(reset_result_t result);
    collecting = 0;
    if (result.passed) begin
      reset_cg.sample(result.scenario, result.observed_rdi, result.observed_offset, result.entered_sbinit);
      cases_cg.sample(result.scenario, result.trigger, result.entered_sbinit);
    end
  endfunction
endclass
