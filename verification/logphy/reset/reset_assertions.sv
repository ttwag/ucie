module reset_assertions (
    logical_phy_control_if control,
    ucie_rdi_if rdi,
    logical_phy_afe_if afe,
    logical_phy_sideband_if sideband
);
  timeunit 1ps;
  timeprecision 1ps;

  import reset_pkg::LT_RESET, reset_pkg::RDI_NOP, reset_pkg::MIN_RESET_TIME;

  time reset_released_at;
  bit left_cold_reset;

  always @(negedge control.reset) reset_released_at = $time;

  // Check the initial RESET interval after each hardware reset.
  always_ff @(posedge control.clock) begin
    if (control.reset) left_cold_reset <= 0;
    else if (control.status_ltState !== LT_RESET) left_cold_reset <= 1;
  end

  wire in_cold_reset = !left_cold_reset && (control.status_ltState === LT_RESET);

  default clocking reset_clock @(posedge control.clock); endclocking

  assert_minimum_reset_residency:
  assert property (disable iff (control.reset)
      !left_cold_reset && ($time - reset_released_at < MIN_RESET_TIME)
      |-> control.status_ltState === LT_RESET)
  else $fatal(1, "RESET: PHY left cold RESET before the 4 ms minimum wait");

  assert_mainband_tx_disabled:
  assert property (disable iff (control.reset)
      in_cold_reset |-> {afe.ctrl_mbTxDataEn, afe.ctrl_mbTxValidEn,
                         afe.ctrl_mbTxClkEn, afe.ctrl_mbTxTrackEn} === '0)
  else $fatal(1, "RESET: mainband TX enable was high or unknown");

  assert_mainband_rx_disabled:
  assert property (disable iff (control.reset)
      in_cold_reset |-> {afe.ctrl_mbRxDataEn, afe.ctrl_mbRxValidEn,
                         afe.ctrl_mbRxClkEn, afe.ctrl_mbRxTrackEn} === '0)
  else $fatal(1, "RESET: mainband RX enable was high or unknown");

  // An Adapter Active request can start RDI management traffic.
  assert_sideband_tx_idle_at_nop:
  assert property (disable iff (control.reset)
      in_cold_reset && (rdi.lp_state_req === RDI_NOP)
      |-> {sideband.sidebandLink_out_d0, sideband.sidebandLink_out_d1,
           sideband.sidebandLink_out_fwClockD0, sideband.sidebandLink_out_fwClockD1} === '0)
  else $fatal(1, "RESET: sideband TX was active or unknown while the Adapter requested NOP");
endmodule

bind logphy_wrapper reset_assertions reset_checks (
    .control(ctrl), .rdi(rdi), .afe(afe), .sideband(sideband)
);
