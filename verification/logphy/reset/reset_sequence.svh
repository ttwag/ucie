// --------------------------------------------------------
// RESET SEQUENCE
// --------------------------------------------------------
class reset_sequence extends uvm_sequence #(reset_plan);
  `uvm_object_utils(reset_sequence)

  function new(string name = "reset_sequence");
    super.new(name);
  endfunction

  task body();
    reset_scenario_e selected = NO_TRIGGER;
    string mode = "sweep";
    string window = "any";
    string trigger_kind = "any";
    int unsigned seed = 1;
    int unsigned cases = 1;
    bit sweep, random_mode, select_window, requested_near, select_trigger;
    reset_trigger_e requested_trigger;

    // Command line options
    void'($value$plusargs("RESET_MODE=%s", mode));
    void'($value$plusargs("RESET_SEED=%d", seed));
    void'($value$plusargs("RESET_WINDOW=%s", window));
    void'($value$plusargs("RESET_TRIGGER=%s", trigger_kind));

    // Validate the requested case count.
    sweep = mode == "sweep";
    random_mode = mode == "random";
    cases = sweep ? selected.num() : (random_mode ? 6 : 1);
    if ($value$plusargs("RESET_CASES=%d", cases) && sweep && cases != selected.num())
      `uvm_fatal("RESET_CONFIG", "A sweep requires exactly six cases")
    if (cases == 0 || cases > MAX_RESET_CASES)
      `uvm_fatal("RESET_CONFIG", $sformatf("CASES must be between 1 and %0d", MAX_RESET_CASES))

    // Find the scenario to run if the mode is not sweep or random. Error if not found.
    if (!sweep && !random_mode) begin
      repeat (selected.num()) begin
        string name = selected.name();
        if (name.tolower() == mode.tolower())
          break;
        selected = selected.next();
      end
      begin
        string name = selected.name();
        if (name.tolower() != mode.tolower()) `uvm_fatal("RESET_CONFIG", $sformatf("Unknown RESET mode %s", mode))
      end
    end

    // Check the trigger and trigger window are valid.
    select_window = window != "any";
    requested_near = window == "near";
    select_trigger = trigger_kind != "any";
    requested_trigger = trigger_kind == "rdi" ? RDI_TRIGGER : SW_TRIGGER;
    if (!(window inside {"any", "near", "far"}) || !(trigger_kind inside {"any", "sw", "rdi"}))
      `uvm_fatal("RESET_CONFIG", "Use WINDOW=any|near|far and TRIGGER=any|sw|rdi")
    if (select_trigger && (sweep || random_mode || !(selected inside {EARLY_TRIGGER, NO_POWER, NO_PLL})))
      `uvm_fatal("RESET_CONFIG", "TRIGGER overrides require MODE=EARLY_TRIGGER, NO_POWER, or NO_PLL")

    // Sequence run starts here
    `uvm_info("RESET_RUN", $sformatf("seed=%0d mode=%s cases=%0d window=%s trigger=%s", seed, mode, cases, window, trigger_kind), UVM_LOW)
    for (int unsigned index = 0; index < cases; index++) begin
      reset_plan plan = reset_plan::type_id::create($sformatf("plan_%0d", index));
      plan.srandom(seed + index);

      // Inline randomization adjusting for command line inputs (sweep or random)
      if ((plan.randomize() with {
        if (!local::random_mode) scenario == local::selected;
        if (local::select_window && scenario != NO_TRIGGER) near_guard == local::requested_near;
        if (local::select_trigger) trigger == local::requested_trigger;
      }) == 0) begin
        `uvm_fatal("RESET_CONSTRAINT", "Could not solve RESET stimulus constraints")
        return;
      end

      `uvm_info("RESET_PLAN", plan.convert2string(), UVM_LOW)
      start_item(plan);
      finish_item(plan);
      if (sweep) selected = selected.next();
    end
  endtask
endclass
