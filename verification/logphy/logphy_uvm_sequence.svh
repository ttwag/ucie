// --------------------------------------------------------
// Single pin command sequence
// --------------------------------------------------------
class logphy_pin_sequence extends uvm_sequence #(logphy_pin_item);
  `uvm_object_utils(logphy_pin_sequence)

  logphy_pin_item item;

  function new(string name = "logphy_pin_sequence");
    super.new(name);
  endfunction

  task body();
    start_item(item);
    finish_item(item);
  endtask
endclass

// --------------------------------------------------------
// Shared reset and link-training stimulus
// --------------------------------------------------------
virtual class logphy_bringup_sequence extends uvm_sequence #(uvm_sequence_item);
  `uvm_declare_p_sequencer(logphy_virtual_sequencer)

  virtual logical_phy_control_if vif;

  function new(string name);
    super.new(name);
  endfunction

  protected task send_command(logphy_pin_sequencer target, logphy_pin_action_e action,
                              logphy_pin_item item = null);
    logphy_pin_sequence command = logphy_pin_sequence::type_id::create("command");
    if (target == null)
      `uvm_fatal("SEQUENCER", $sformatf("%s requires an active pin sequencer", action.name()))
    if (item == null)
      item = logphy_pin_item::type_id::create("item");
    item.action = action;
    command.item = item;
    command.start(target, this);
  endtask

  protected task prepare_reset(bit pll_locked);
    logphy_pin_item item = logphy_pin_item::type_id::create("item");
    item.pll_locked = pll_locked;
    send_command(p_sequencer.control, ASSERT_RESET);
    send_command(p_sequencer.rdi, PREPARE_PINS);
    send_command(p_sequencer.remote, PREPARE_PINS, item);
  endtask

  protected task release_reset(bit power_good, int unsigned hold_cycles);
    logphy_pin_item item = logphy_pin_item::type_id::create("item");
    item.power_good = power_good;
    item.reset_hold_cycles = hold_cycles;
    send_command(p_sequencer.control, RELEASE_RESET, item);
  endtask

  protected task start_training(logphy_trigger_e trigger, int unsigned pattern_words,
                                int unsigned pattern_gap);
    case (trigger)
      SW_TRIGGER: send_command(p_sequencer.control, SEND_TRIGGER);
      RDI_TRIGGER: send_command(p_sequencer.rdi, SEND_TRIGGER);
      REMOTE_TRIGGER: begin
        logphy_pin_item item = logphy_pin_item::type_id::create("item");
        item.pattern_words = pattern_words;
        item.pattern_gap = pattern_gap;
        send_command(p_sequencer.remote, SEND_TRIGGER, item);
      end
    endcase
  endtask
endclass

// --------------------------------------------------------
// Virtual sequence for one RESET trial
// --------------------------------------------------------
class logphy_reset_sequence extends logphy_bringup_sequence;
  `uvm_object_utils(logphy_reset_sequence)

  logphy_reset_case plan;
  logphy_reset_scoreboard scoreboard;
  bit passed;

  function new(string name = "logphy_reset_sequence");
    super.new(name);
  endfunction

  task body();
    prepare_reset(plan.scenario != NO_PLL);
    scoreboard.arm();
    release_reset(plan.scenario != NO_POWER, plan.reset_cycles);

    repeat (plan.wait_after_release()) @(negedge vif.clock);
    if (!scoreboard.saw_reset || scoreboard.latest.lt_state !== LT_RESET)
      scoreboard.fail("Expected RESET before applying the planned stimulus");

    if (plan.scenario != NO_TRIGGER) begin
      scoreboard.trigger_started = 1;
      start_training(plan.trigger, plan.scenario == REMOTE_INCOMPLETE ? 1 : 2,
                     plan.remote_word_gap);
    end

    repeat (plan.observation_cycles) begin
      @(negedge vif.clock);
      if (scoreboard.saw_sbinit)
        break;
    end
    passed = scoreboard.finish_case(plan);
  endtask
endclass
