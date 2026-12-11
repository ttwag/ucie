// --------------------------------------------------------
// RESET SCOREBOARD
// --------------------------------------------------------
class reset_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(reset_scoreboard)

  uvm_analysis_imp #(reset_sample_t, reset_scoreboard) samples;
  uvm_analysis_imp_trial_started #(reset_plan, reset_scoreboard) trial_started;
  uvm_analysis_port #(reset_result_t) results;

  reset_plan active_plan;
  reset_sample_t previous;
  bit saw_asserted_reset, saw_released_reset, saw_trigger;
  bit adapter_requested, previous_trigger, training_pending, expect_sbinit;
  time first_release_sample, observed_trigger_at;
  int signed observed_offset;
  bit observed_rdi;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    samples = new("samples", this);
    trial_started = new("trial_started", this);
    results = new("results", this);
  endfunction

  function void fail(string message);
    `uvm_fatal("RESET_CHECK", $sformatf("scenario=%s %s", active_plan.scenario.name(), message))
  endfunction

  extern function void write_trial_started(reset_plan plan);
  extern function void write(reset_sample_t sample);
  extern function void check_trigger(reset_sample_t sample, bit rdi_started, int signed offset);
  extern function void pass_trial(bit entered_sbinit, int sbinit_cycle = 0);
endclass



// --------------------------------------------------------
// RESET SCOREBOARD Functions Implementation
// --------------------------------------------------------
// Resettng the scoreboard to all 0.
function void reset_scoreboard::write_trial_started(reset_plan plan);
  active_plan = plan;
  previous = '0;
  saw_asserted_reset = 0;
  saw_released_reset = 0;
  saw_trigger = 0;
  adapter_requested = 0;
  previous_trigger = 0;
  training_pending = 0;
  expect_sbinit = 0;
  observed_offset = 0;
  observed_rdi = 0;
endfunction


// Check each monitor sample against the expected RESET behavior and finish
// the trial at the expected SBINIT entry or when the deadline is reached.
function void reset_scoreboard::write(reset_sample_t sample);
  time elapsed;
  bit released, power_ready, pll_ready, training_trigger, fresh_trigger, rdi_started;
  logic [3:0] expected_state;
  logic [4:0] expected_substate;

  if (active_plan == null) return;

  if (!saw_asserted_reset) begin
    if (sample.reset_asserted !== 1'b1) return;
    saw_asserted_reset = 1;
  end

  released = sample.reset_asserted === 1'b0;
  if (sample.reset_asserted !== 1'b1 && !released) fail("Hardware reset is unknown");
  if (!released && saw_released_reset) fail("Hardware reset reasserted before the trial completed");

  expected_state = expect_sbinit ? LT_SBINIT : LT_RESET;
  expected_substate = expect_sbinit ? 5'h01 : 5'h00;
  if (sample.lt_state !== expected_state || sample.substate !== expected_substate || sample.rdi_state !== RDI_RESET)
    fail($sformatf("Expected LT state=%h substate=%h RDI state=%h, got %h/%h/%h",
                   expected_state, expected_substate, RDI_RESET,
                   sample.lt_state, sample.substate, sample.rdi_state));

  if (!released) return;

  if (!saw_released_reset) begin
    first_release_sample = $time;
    saw_released_reset = 1;
  end
  elapsed = $time - first_release_sample;
  power_ready = sample.power_good === 1'b1;
  pll_ready = sample.pll_locked === 1'b1;
  if (sample.power_good !== active_plan.power_good() || sample.pll_locked !== active_plan.pll_locked())
    fail($sformatf("Unexpected stimulus on power-good=%b PLL lock=%b", sample.power_good, sample.pll_locked));

  rdi_started = sample.rdi_request === RDI_ACTIVE_REQ && previous.rdi_request === RDI_NOP;
  check_trigger(sample, rdi_started, int'(elapsed / CLOCK_PERIOD) - MIN_RESET_CYCLES);

  if (expect_sbinit) begin
    if (!active_plan.should_exit()) fail("Blocked trial entered SBINIT");
    pass_trial(1, int'(elapsed / CLOCK_PERIOD));
  end else if (elapsed >= MAX_RESET_TIME) begin
    if (active_plan.should_exit()) fail("8 ms deadline expired before SBINIT");
    pass_trial(0);
  end else begin
    // The guard becomes usable after the edge at 4 ms. The PHY captures
    // Adapter requests one edge before using them and keeps early requests pending.
    training_trigger = sample.software_start === 1'b1 || adapter_requested;
    fresh_trigger = training_trigger && !previous_trigger;
    expect_sbinit = elapsed > MIN_RESET_TIME && power_ready && pll_ready && (fresh_trigger || training_pending);
    training_pending |= fresh_trigger;
    previous_trigger = training_trigger;
    adapter_requested |= rdi_started;
    previous = sample;
  end
endfunction

// Check for missing or extra triggers, verify the expected source and cycle, and record when the trigger was observed.
function void reset_scoreboard::check_trigger(reset_sample_t sample, bit rdi_started, int signed offset);
  bit sw_started = sample.software_start === 1'b1 && previous.software_start !== 1'b1;
  int expected_offset = active_plan.guard_offset + active_plan.trigger_dispatch_cycles();

  if (sw_started || rdi_started) begin
    if (saw_trigger || (sw_started && rdi_started) || active_plan.scenario == NO_TRIGGER ||
        rdi_started != (active_plan.trigger == RDI_TRIGGER) || offset != expected_offset)
      fail($sformatf("Unexpected trigger on pins: SW=%0b RDI=%0b guard offset=%0d", sw_started, rdi_started, offset));
    saw_trigger = 1;
    observed_offset = offset;
    observed_rdi = rdi_started;
    observed_trigger_at = $time;
  end else if (active_plan.scenario != NO_TRIGGER && !saw_trigger && offset >= expected_offset) begin
    fail($sformatf("Missing trigger at guard offset=%0d", expected_offset));
  end
endfunction

// Broadcast the passing result to coverage and the driver, log timing, and close the trial.
function void reset_scoreboard::pass_trial(bit entered_sbinit, int sbinit_cycle = 0);
  longint signed guard_offset_time = longint'(observed_offset) * longint'(CLOCK_PERIOD);
  string transition_timing = "";
  if (entered_sbinit) begin
    int trigger_cycle = MIN_RESET_CYCLES + observed_offset;
    transition_timing = $sformatf(
        " trigger_cycle=%0d trigger_time=%0dps sbinit_cycle=%0d sbinit_time=%0dps trigger_to_sbinit_cycles=%0d",
        trigger_cycle, observed_trigger_at, sbinit_cycle, $time, sbinit_cycle - trigger_cycle);
  end

  results.write('{scenario: active_plan.scenario,
                  trigger: active_plan.trigger,
                  passed: 1,
                  observed_rdi: observed_rdi,
                  entered_sbinit: entered_sbinit,
                  observed_offset: observed_offset});
  `uvm_info("RESET_RESULT", $sformatf(
            "scenario=%s PASS entered_sbinit=%0b observed_guard_offset=%0d observed_guard_offset_time=%0dps%s",
            active_plan.scenario.name(), entered_sbinit, observed_offset, guard_offset_time, transition_timing), UVM_LOW)
  active_plan = null;
endfunction
