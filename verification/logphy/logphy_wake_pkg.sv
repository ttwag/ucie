// This package is based on UCIe 3.0 §10.1.3.1 Adapter-initiated RDI handshake
package logphy_wake_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  class rdi_wake_item extends uvm_sequence_item;
    `uvm_object_utils(rdi_wake_item)

    // Vary the time it takes for afe to ungate the clock and set status_clocksUngatedAndStable = 1
    rand int unsigned clocks_ungating_ready_delay_cycles;

    // Vary how long the Adapter keeps the request high after seeing wake ack.
    rand int unsigned hold_cycles_after_ack;

    constraint wake_timing_c {
      clocks_ungating_ready_delay_cycles inside {[1 : 8]};
      hold_cycles_after_ack inside {[0 : 3]};
    }

    function new(string name = "rdi_wake_item");
      super.new(name);
    endfunction
  endclass

  class rdi_wake_seq extends uvm_sequence #(rdi_wake_item);
    `uvm_object_utils(rdi_wake_seq)

    function new(string name = "rdi_wake_seq");
      super.new(name);
    endfunction
    rdi_wake_item wake_item;

    virtual task body();
      start_item(wake_item);
      finish_item(wake_item);
    endtask
  endclass

  class rdi_wake_driver extends uvm_driver #(rdi_wake_item);
    `uvm_component_utils(rdi_wake_driver)

    virtual ucie_rdi_if vif;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    virtual task run_phase(uvm_phase phase);
      rdi_wake_item item;

      forever begin
        seq_item_port.get_next_item(item);

        // Implements the handshake in §10.1.3.1
        @(negedge vif.lclk);
        vif.lp_wake_req = 1'b1;

        @(posedge vif.lclk iff (vif.pl_wake_ack === 1'b1));

        repeat (item.hold_cycles_after_ack) @(posedge vif.lclk);

        @(negedge vif.lclk);
        vif.lp_wake_req = 1'b0;

        @(posedge vif.lclk iff (vif.pl_wake_ack === 1'b0));

        seq_item_port.item_done();
      end
    endtask
  endclass

  class rdi_wake_monitor extends uvm_monitor;
    `uvm_component_utils(rdi_wake_monitor)

    virtual ucie_rdi_if vif;

    // Checks whether the handshake in §10.1.3.1 is performed
    covergroup wake_cg with function sample (bit completed);
      option.per_instance = 1;
      cp_handshake_done: coverpoint completed {bins completed = {1'b1};}
    endgroup

    function new(string name, uvm_component parent);
      super.new(name, parent);
      wake_cg = new();
    endfunction

    virtual task run_phase(uvm_phase phase);
      // Keep track of whether request and ack have been observed.
      enum {
        WAIT_REQ,
        SEEN_REQ,
        SEEN_ACK
      } state = WAIT_REQ;

      forever begin
        @(posedge vif.lclk);
        if (vif.reset === 1'b1) state = WAIT_REQ;
        else begin
          case (state)
            WAIT_REQ: if (vif.lp_wake_req === 1'b1) state = SEEN_REQ;
            SEEN_REQ: if (vif.pl_wake_ack === 1'b1) state = SEEN_ACK;
            SEEN_ACK:
            if (vif.pl_wake_ack === 1'b0) begin
              wake_cg.sample(1'b1);
              state = WAIT_REQ;
            end
            default:  state = WAIT_REQ;
          endcase
        end
      end
    endtask

    virtual function void report_phase(uvm_phase phase);
      super.report_phase(phase);

      `uvm_info("WAKE_COV", $sformatf(
                "Wake handshake coverage: %0.1f%%", wake_cg.get_inst_coverage()), UVM_LOW)
    endfunction
  endclass

  class logphy_delayed_wake_test extends uvm_test;
    `uvm_component_utils(logphy_delayed_wake_test)

    uvm_sequencer #(rdi_wake_item) sequencer;
    rdi_wake_driver driver;
    rdi_wake_monitor monitor;
    virtual ucie_rdi_if rdi;
    virtual logical_phy_afe_if afe;

    function new(string name, uvm_component parent);
      super.new(name, parent);
    endfunction

    virtual function void build_phase(uvm_phase phase);
      super.build_phase(phase);
      sequencer = new("sequencer", this);
      driver = rdi_wake_driver::type_id::create("driver", this);
      monitor = rdi_wake_monitor::type_id::create("monitor", this);

      if (!uvm_config_db#(virtual ucie_rdi_if)::get(this, "", "rdi", rdi))
        `uvm_fatal("NO_RDI", "Missing RDI virtual interface")

      if (!uvm_config_db#(virtual logical_phy_afe_if)::get(this, "", "afe", afe))
        `uvm_fatal("NO_AFE", "Missing AFE virtual interface")

      driver.vif  = rdi;
      monitor.vif = rdi;
    endfunction

    virtual function void connect_phase(uvm_phase phase);
      super.connect_phase(phase);
      driver.seq_item_port.connect(sequencer.seq_item_export);
    endfunction

    virtual task run_phase(uvm_phase phase);
      rdi_wake_seq  seq;
      rdi_wake_item item;

      phase.raise_objection(this);
      item = rdi_wake_item::type_id::create("item");
      if (!item.randomize()) `uvm_fatal("WAKE_RAND", "Could not randomize wake timing")

      seq = rdi_wake_seq::type_id::create("seq");
      seq.wake_item = item;

      wait (rdi.reset === 1'b0);
      afe.status_clocksUngatedAndStable = 1'b0;

      fork
        seq.start(sequencer);
        drive_afe_ready_after_request(item.clocks_ungating_ready_delay_cycles);
      join

      phase.drop_objection(this);
    endtask

    // Model AFE clock ungating latency after the Adapter requests wake.
    task drive_afe_ready_after_request(int unsigned delay_cycles);
      wait (rdi.lp_wake_req);
      repeat (delay_cycles) @(posedge rdi.lclk);
      @(negedge rdi.lclk);
      afe.status_clocksUngatedAndStable = 1'b1;
    endtask
  endclass
endpackage
