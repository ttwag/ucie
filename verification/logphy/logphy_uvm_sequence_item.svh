// --------------------------------------------------------
// Pin driver command
// --------------------------------------------------------
class logphy_pin_item extends uvm_sequence_item;
  `uvm_object_utils(logphy_pin_item)

  logphy_pin_action_e action;
  bit power_good, pll_locked;
  int unsigned reset_hold_cycles, pattern_words, pattern_gap;

  function new(string name = "logphy_pin_item");
    super.new(name);
  endfunction

  function string convert2string();
    return $sformatf(
        "action=%s power_good=%b pll_locked=%b reset_hold_cycles=%0d pattern_words=%0d pattern_gap=%0d",
        action.name(), power_good, pll_locked, reset_hold_cycles, pattern_words, pattern_gap);
  endfunction
endclass

// --------------------------------------------------------
// Randomized RESET scenario and timing
// --------------------------------------------------------
class logphy_reset_case extends uvm_sequence_item;
  `uvm_object_utils(logphy_reset_case)

  rand logphy_reset_scenario_e scenario;
  rand logphy_trigger_e trigger;
  rand int unsigned reset_cycles;
  rand bit [7:0] trigger_offset;
  rand int unsigned remote_word_gap;
  rand int unsigned observation_cycles;

  constraint reset_c {
    reset_cycles inside {[8:24]};
    if (scenario == EARLY_TRIGGER) {
      trigger == SW_TRIGGER;
      trigger_offset inside {[8:127]};
      // Keep sampling almost up to the guard, allowing for dispatch and pulse.
      observation_cycles == RESET_WAIT_CYCLES - int'(trigger_offset) - 16;
    } else {
      trigger_offset inside {[32:255]};
      observation_cycles inside {[32:128]};
    }
    if (scenario == SOFTWARE_START || scenario == NO_TRIGGER) trigger == SW_TRIGGER;
    if (scenario == ADAPTER_START) trigger == RDI_TRIGGER;
    if (scenario inside {REMOTE_START, REMOTE_INCOMPLETE}) trigger == REMOTE_TRIGGER;
    if (scenario inside {NO_POWER, NO_PLL}) trigger inside {SW_TRIGGER, RDI_TRIGGER};
    if (scenario == REMOTE_START) remote_word_gap inside {[32:96]};
    else remote_word_gap == 0;
  }

  function new(string name = "logphy_reset_case");
    super.new(name);
  endfunction

  function bit should_exit();
    return scenario inside {SOFTWARE_START, ADAPTER_START, REMOTE_START};
  endfunction

  function int unsigned wait_after_release();
    return scenario == EARLY_TRIGGER ? int'(trigger_offset) :
           RESET_WAIT_CYCLES + int'(trigger_offset);
  endfunction

  function string convert2string();
    return $sformatf("scenario=%s trigger=%s reset_cycles=%0d post_reset_wait=%0d remote_gap=%0d observe=%0d",
                     scenario.name(), trigger.name(), reset_cycles, wait_after_release(),
                     remote_word_gap, observation_cycles);
  endfunction
endclass
