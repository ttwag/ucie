// --------------------------------------------------------
// Local control and hardware reset driver
// --------------------------------------------------------
class logphy_control_driver extends uvm_driver #(logphy_pin_item);
  `uvm_component_utils(logphy_control_driver)

  virtual logical_phy_control_if vif;
  virtual logphy_reset_if reset_vif;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual logical_phy_control_if)::get(this, "", "control", vif))
      `uvm_fatal("VIF", "Missing local control interface")
    if (!uvm_config_db#(virtual logphy_reset_if)::get(this, "", "reset", reset_vif))
      `uvm_fatal("VIF", "Missing reset interface")
  endfunction

  function void assert_reset();
    reset_vif.reset = 1'b1;
    vif.link_control = '0;
    vif.local_params = '0;
    vif.training_params = '0;
  endfunction

  task run_phase(uvm_phase phase);
    logphy_pin_item item;
    assert_reset();
    forever begin
      seq_item_port.get_next_item(item);
      @(negedge vif.clock);
      case (item.action)
        ASSERT_RESET: assert_reset();
        RELEASE_RESET: begin
          repeat (item.reset_hold_cycles) @(negedge vif.clock);
          vif.link_control.pwrGood = item.power_good;
          reset_vif.reset = 1'b0;
        end
        SEND_TRIGGER: begin
          vif.link_control.swStartLinkTraining = 1;
          @(negedge vif.clock);
          vif.link_control.swStartLinkTraining = 0;
        end
        default: `uvm_fatal("CONTROL", "Unsupported control action")
      endcase
      seq_item_port.item_done();
    end
  endtask
endclass

// --------------------------------------------------------
// Adapter state requests and RDI acknowledgments
// --------------------------------------------------------
class logphy_rdi_driver extends uvm_driver #(logphy_pin_item);
  `uvm_component_utils(logphy_rdi_driver)

  virtual ucie_rdi_if vif;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual ucie_rdi_if)::get(this, "", "rdi", vif))
      `uvm_fatal("VIF", "Missing RDI interface")
  endfunction

  task drive_idle();
    vif.lp_irdy = 0;
    vif.lp_valid = 0;
    vif.lp_data = '0;
    vif.lp_state_req = RDI_NOP;
    vif.lp_linkerror = 0;
    vif.lp_wake_req = 0;
    vif.lp_cfg = '0;
    vif.lp_cfg_vld = 0;
    vif.lp_cfg_crd = 0;
  endtask

  task drive_requests();
    logphy_pin_item item;
    drive_idle();
    forever begin
      seq_item_port.get_next_item(item);
      @(negedge vif.lclk);
      case (item.action)
        PREPARE_PINS: drive_idle();
        SEND_TRIGGER: vif.lp_state_req = RDI_ACTIVE_REQ;
        default: `uvm_fatal("RDI", "Unsupported Adapter action")
      endcase
      seq_item_port.item_done();
    end
  endtask

  task acknowledge_requests();
    vif.lp_clk_ack = 0;
    vif.lp_stallack = 0;
    forever begin
      @(negedge vif.lclk);
      vif.lp_clk_ack = !vif.reset && vif.pl_clk_req;
      vif.lp_stallack = !vif.reset && vif.pl_stallreq;
    end
  endtask

  task run_phase(uvm_phase phase);
    fork
      drive_requests();
      acknowledge_requests();
    join
  endtask
endclass

// --------------------------------------------------------
// Electrical PHY status and remote sideband driver
// --------------------------------------------------------
class logphy_remote_driver extends uvm_driver #(logphy_pin_item);
  `uvm_component_utils(logphy_remote_driver)

  virtual logical_phy_analog_if vif;

  function new(string name, uvm_component parent);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual logical_phy_analog_if)::get(this, "", "analog", vif))
      `uvm_fatal("VIF", "Missing electrical PHY interface")
  endfunction

  task drive_idle(bit pll_locked);
    vif.mainband_rx = '0;
    vif.mainband_tx_ready = 1;
    vif.sideband_rx = '0;
    vif.status = '{pllLock: pll_locked, clocksUngatedAndStable: pll_locked,
                   txSelfCalDone: 0};
  endtask

  task send_word(bit [63:0] word);
    for (int index = 0; index < 64; index++) begin
      @(negedge vif.clock);
      vif.sideband_rx.bits = word[index];
      #125ps vif.sideband_rx.fwClock = 1;
      #250ps vif.sideband_rx.fwClock = 0;
    end
    @(negedge vif.clock);
    vif.sideband_rx.bits = 0;
  endtask

  task run_phase(uvm_phase phase);
    logphy_pin_item item;
    drive_idle(0);
    forever begin
      seq_item_port.get_next_item(item);
      @(negedge vif.clock);
      case (item.action)
        PREPARE_PINS: drive_idle(item.pll_locked);
        SEND_TRIGGER: begin
          for (int unsigned index = 0; index < item.pattern_words; index++) begin
            // send_word leaves one idle UI after the last sampled bit.
            if (index != 0)
              repeat (item.pattern_gap - 1) @(negedge vif.clock);
            send_word(SBINIT_PATTERN);
          end
        end
        default: `uvm_fatal("REMOTE", "Unsupported electrical or remote action")
      endcase
      seq_item_port.item_done();
    end
  endtask
endclass
