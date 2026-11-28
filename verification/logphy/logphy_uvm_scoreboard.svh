// --------------------------------------------------------
// RESET output and transition checks
// --------------------------------------------------------
class logphy_reset_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(logphy_reset_scoreboard)

  uvm_analysis_imp #(logphy_reset_sample_t, logphy_reset_scoreboard) samples;
  logphy_reset_sample_t latest;
  bit armed, saw_asserted_reset, saw_reset, saw_sbinit, trigger_started, failed;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    samples = new("samples", this);
  endfunction

  function void arm();
    armed = 1;
    saw_asserted_reset = 0;
    saw_reset = 0;
    saw_sbinit = 0;
    trigger_started = 0;
    failed = 0;
    latest = 'x;
  endfunction

  function void fail(string message);
    failed = 1;
    `uvm_error("RESET_CHECK", message)
  endfunction

  function void write(logphy_reset_sample_t sample);
    if (!armed)
      return;
    latest = sample;

    if (sample.lt_state === LT_RESET) begin
      if (saw_sbinit)
        fail("PHY returned to RESET before the test finished");
      if (sample.reset_asserted)
        saw_asserted_reset = 1;
      else
        saw_reset = 1;
      if (sample.substate !== 5'h00 || sample.rdi_state !== RDI_RESET ||
          {sample.inband_present, sample.tx_ready, sample.rx_valid} !== 3'b000)
        fail($sformatf("Unexpected RESET substate or RDI outputs. substate=%h rdi=%h inband=%b ready=%b valid=%b",
                       sample.substate, sample.rdi_state, sample.inband_present,
                       sample.tx_ready, sample.rx_valid));
      if ({sample.mainband_enabled, sample.sideband_enabled} !== 2'b01 ||
          sample.freq_sel !== 4'h0)
        fail($sformatf("Unexpected RESET electrical outputs. mainband_en=%b sideband_en=%b freq=%h",
                       sample.mainband_enabled, sample.sideband_enabled,
                       sample.freq_sel));
      // A live RDI Active request can itself start RDI management traffic.
      if (sample.rdi_request === RDI_NOP && sample.sideband_tx_activity !== 1'b0)
        fail("Unexpected sideband TX activity with the Adapter idle in RESET");
      if ({sample.training_timeout, sample.fatal_training_error} !== 2'b00)
        fail("Training error or timeout asserted in cold RESET");
    end else if (sample.lt_state === LT_SBINIT) begin
      if (!saw_sbinit && (sample.reset_asserted || !saw_reset || !trigger_started ||
                          sample.substate !== 5'h01 || sample.rdi_state !== RDI_RESET))
        fail("Unexpected RESET-to-SBINIT boundary");
      saw_sbinit = 1;
    end else begin
      fail($sformatf("Unexpected PHY stage %h (substate %h)", sample.lt_state, sample.substate));
    end
  endfunction

  function bit finish_case(logphy_reset_case plan);
    bit expected_exit = plan.should_exit();
    if (!saw_asserted_reset)
      fail("No asserted hardware reset sample was observed");
    if (!saw_reset)
      fail("No RESET state sample was observed after hardware reset release");
    if (saw_sbinit != expected_exit)
      fail($sformatf("Expected %s, observed PHY stage %h (substate %h)",
                     expected_exit ? "SBINIT" : "RESET", latest.lt_state, latest.substate));
    armed = 0;
    return !failed;
  endfunction
endclass
