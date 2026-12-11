// --------------------------------------------------------
// RESET PLAN (Randomization)
// --------------------------------------------------------
class reset_plan extends uvm_sequence_item;
  `uvm_object_utils(reset_plan)

  rand reset_scenario_e scenario; // One of the 6 scenarios to run
  rand reset_trigger_e trigger;   // Software or adapter trigger
  rand int unsigned reset_cycles; // Number of cycles reset asserts before releasing
  rand bit near_guard;            // Whether the trigger happens near the 4ms
  rand int signed guard_offset;   // Number of cycles away from the 4ms

  constraint stimulus {
    solve scenario before trigger, near_guard;
    solve near_guard before guard_offset;

    scenario inside {[NO_TRIGGER:ADAPTER_START]};
    trigger inside {SW_TRIGGER, RDI_TRIGGER};
    reset_cycles inside {[8:24]};

    if (scenario inside {NO_TRIGGER, SOFTWARE_START}) trigger == SW_TRIGGER;
    if (scenario == ADAPTER_START) trigger == RDI_TRIGGER;

    // NO_TRIGGER randomization
    if (scenario == NO_TRIGGER) {
      near_guard == 0;
      guard_offset == 0;
    }

    // EARLY_TRIGGER randomization
    if (scenario == EARLY_TRIGGER) {
      if (near_guard) {
        guard_offset inside {[-15:-1]};
      } else {
        guard_offset dist {
          EARLIEST_GUARD_OFFSET := 1,
          [EARLIEST_GUARD_OFFSET + 1:-16] :/ 3
        };
      }
    }

    // Other scenarios randomization
    if (!(scenario inside {NO_TRIGGER, EARLY_TRIGGER})) {
      if (near_guard) {
        guard_offset inside {[1:15]};
      } else {
        guard_offset dist {
          [16:LATEST_GUARD_OFFSET - 1] :/ 3,
          LATEST_GUARD_OFFSET := 1
        };
      }
    }
  }

  function new(string name = "reset_plan");
    super.new(name);
  endfunction

  function bit should_exit();
    return scenario inside {EARLY_TRIGGER, SOFTWARE_START, ADAPTER_START};
  endfunction

  function bit power_good();
    return scenario != NO_POWER;
  endfunction

  function bit pll_locked();
    return scenario != NO_PLL;
  endfunction

  function int trigger_dispatch_cycles();
    return guard_offset == EARLIEST_GUARD_OFFSET ? 0 : 1;
  endfunction

  function string convert2string();
    return $sformatf("scenario=%s trigger=%s reset_cycles=%0d guard_offset=%0d",
                     scenario.name(), scenario == NO_TRIGGER ? "none" : trigger.name(),
                     reset_cycles, guard_offset);
  endfunction
endclass
