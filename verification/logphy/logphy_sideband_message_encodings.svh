  // --------------------------------------------------------
  // LogicalPhy sideband message catalog
  // --------------------------------------------------------
  // Excluded from the current LogicalPhy design:
  // - Management Port, vendor-defined, and runtime recalibration (RECAL) messages.
  // - MBINIT.PARAM SBFE and the Apply Repair exchanges in MBINIT.REPAIRVAL,
  //   MBINIT.REPAIRMB, and MBTRAIN.REPAIR.
  // - MBTRAIN.RXCLKCAL TCKN_L shift, MBTRAIN.RXDESKEW EQ Preset and exit to
  //   DATATRAINCENTER1, and MBTRAIN.LINKSPEED multi-module disable.
  // - RDI L1/L2 acceptance responses. LogicalPhy responds with PMNAK.
  // MBINIT.REPAIRCLK is excluded because the current state machine bypasses it.
  // Adapter link management, capability exchange, credit returns, parity feature,
  // and error messages are handled at the Adapter layer and are outside this catalog.
  //
  
  // Build the header with the source, destination, and exchange-specific MsgInfo separately.
  typedef struct packed {
    logic [4:0] opcode;
    logic [7:0] msg_code;
    logic [7:0] msg_subcode;
  } logphy_sb_message_t;

  localparam logic [4:0] SB_MSG_NO_DATA   = 5'h12;
  localparam logic [4:0] SB_MSG_WITH_DATA = 5'h1B;

  // --------------------------------------------------------
  // RESET / SBINIT
  // --------------------------------------------------------
  localparam bit [63:0] SBINIT_PATTERN = 64'h5555_5555_5555_5555;
  localparam logphy_sb_message_t SBINIT_OUT_OF_RESET = {SB_MSG_NO_DATA,   8'h91, 8'h00};
  localparam logphy_sb_message_t SBINIT_DONE_REQ     = {SB_MSG_NO_DATA,   8'h95, 8'h01};
  localparam logphy_sb_message_t SBINIT_DONE_RESP    = {SB_MSG_NO_DATA,   8'h9A, 8'h01};

  // --------------------------------------------------------
  // MBINIT
  // --------------------------------------------------------

  // MBINIT.PARAM
  localparam logphy_sb_message_t MBINIT_PARAM_CONFIGURATION_REQ  = {SB_MSG_WITH_DATA, 8'hA5, 8'h00};
  localparam logphy_sb_message_t MBINIT_PARAM_CONFIGURATION_RESP = {SB_MSG_WITH_DATA, 8'hAA, 8'h00};

  // MBINIT.CAL
  localparam logphy_sb_message_t MBINIT_CAL_DONE_REQ  = {SB_MSG_NO_DATA,   8'hA5, 8'h02};
  localparam logphy_sb_message_t MBINIT_CAL_DONE_RESP = {SB_MSG_NO_DATA,   8'hAA, 8'h02};

  // MBINIT.REPAIRVAL
  localparam logphy_sb_message_t MBINIT_REPAIRVAL_INIT_REQ          = {SB_MSG_NO_DATA,   8'hA5, 8'h09};
  localparam logphy_sb_message_t MBINIT_REPAIRVAL_INIT_RESP         = {SB_MSG_NO_DATA,   8'hAA, 8'h09};
  localparam logphy_sb_message_t MBINIT_REPAIRVAL_RESULT_REQ        = {SB_MSG_NO_DATA,   8'hA5, 8'h0A};
  localparam logphy_sb_message_t MBINIT_REPAIRVAL_RESULT_RESP       = {SB_MSG_NO_DATA,   8'hAA, 8'h0A};
  localparam logphy_sb_message_t MBINIT_REPAIRVAL_DONE_REQ          = {SB_MSG_NO_DATA,   8'hA5, 8'h0C};
  localparam logphy_sb_message_t MBINIT_REPAIRVAL_DONE_RESP         = {SB_MSG_NO_DATA,   8'hAA, 8'h0C};

  // MBINIT.REVERSALMB
  localparam logphy_sb_message_t MBINIT_REVERSALMB_INIT_REQ         = {SB_MSG_NO_DATA,   8'hA5, 8'h0D};
  localparam logphy_sb_message_t MBINIT_REVERSALMB_INIT_RESP        = {SB_MSG_NO_DATA,   8'hAA, 8'h0D};
  localparam logphy_sb_message_t MBINIT_REVERSALMB_CLEAR_ERROR_REQ  = {SB_MSG_NO_DATA,   8'hA5, 8'h0E};
  localparam logphy_sb_message_t MBINIT_REVERSALMB_CLEAR_ERROR_RESP = {SB_MSG_NO_DATA,   8'hAA, 8'h0E};
  localparam logphy_sb_message_t MBINIT_REVERSALMB_RESULT_REQ       = {SB_MSG_NO_DATA,   8'hA5, 8'h0F};
  localparam logphy_sb_message_t MBINIT_REVERSALMB_RESULT_RESP      = {SB_MSG_WITH_DATA, 8'hAA, 8'h0F};
  localparam logphy_sb_message_t MBINIT_REVERSALMB_DONE_REQ         = {SB_MSG_NO_DATA,   8'hA5, 8'h10};
  localparam logphy_sb_message_t MBINIT_REVERSALMB_DONE_RESP        = {SB_MSG_NO_DATA,   8'hAA, 8'h10};

  // MBINIT.REPAIRMB
  localparam logphy_sb_message_t MBINIT_REPAIRMB_START_REQ          = {SB_MSG_NO_DATA,   8'hA5, 8'h11};
  localparam logphy_sb_message_t MBINIT_REPAIRMB_START_RESP         = {SB_MSG_NO_DATA,   8'hAA, 8'h11};
  localparam logphy_sb_message_t MBINIT_REPAIRMB_END_REQ            = {SB_MSG_NO_DATA,   8'hA5, 8'h13};
  localparam logphy_sb_message_t MBINIT_REPAIRMB_END_RESP           = {SB_MSG_NO_DATA,   8'hAA, 8'h13};
  localparam logphy_sb_message_t MBINIT_REPAIRMB_APPLY_DEGRADE_REQ  = {SB_MSG_NO_DATA,   8'hA5, 8'h14};
  localparam logphy_sb_message_t MBINIT_REPAIRMB_APPLY_DEGRADE_RESP = {SB_MSG_NO_DATA,   8'hAA, 8'h14};

  // --------------------------------------------------------
  // MBTRAIN
  // --------------------------------------------------------

  // MBTRAIN.VALVREF
  localparam logphy_sb_message_t MBTRAIN_VALVREF_START_REQ  = {SB_MSG_NO_DATA,   8'hB5, 8'h00};
  localparam logphy_sb_message_t MBTRAIN_VALVREF_START_RESP = {SB_MSG_NO_DATA,   8'hBA, 8'h00};
  localparam logphy_sb_message_t MBTRAIN_VALVREF_END_REQ    = {SB_MSG_NO_DATA,   8'hB5, 8'h01};
  localparam logphy_sb_message_t MBTRAIN_VALVREF_END_RESP   = {SB_MSG_NO_DATA,   8'hBA, 8'h01};

  // MBTRAIN.DATAVREF
  localparam logphy_sb_message_t MBTRAIN_DATAVREF_START_REQ  = {SB_MSG_NO_DATA,   8'hB5, 8'h02};
  localparam logphy_sb_message_t MBTRAIN_DATAVREF_START_RESP = {SB_MSG_NO_DATA,   8'hBA, 8'h02};
  localparam logphy_sb_message_t MBTRAIN_DATAVREF_END_REQ    = {SB_MSG_NO_DATA,   8'hB5, 8'h03};
  localparam logphy_sb_message_t MBTRAIN_DATAVREF_END_RESP   = {SB_MSG_NO_DATA,   8'hBA, 8'h03};

  // MBTRAIN.SPEEDIDLE
  localparam logphy_sb_message_t MBTRAIN_SPEEDIDLE_DONE_REQ  = {SB_MSG_NO_DATA,   8'hB5, 8'h04};
  localparam logphy_sb_message_t MBTRAIN_SPEEDIDLE_DONE_RESP = {SB_MSG_NO_DATA,   8'hBA, 8'h04};

  // MBTRAIN.TXSELFCAL
  localparam logphy_sb_message_t MBTRAIN_TXSELFCAL_DONE_REQ  = {SB_MSG_NO_DATA,   8'hB5, 8'h05};
  localparam logphy_sb_message_t MBTRAIN_TXSELFCAL_DONE_RESP = {SB_MSG_NO_DATA,   8'hBA, 8'h05};

  // MBTRAIN.RXCLKCAL
  localparam logphy_sb_message_t MBTRAIN_RXCLKCAL_START_REQ         = {SB_MSG_NO_DATA,   8'hB5, 8'h06};
  localparam logphy_sb_message_t MBTRAIN_RXCLKCAL_START_RESP        = {SB_MSG_NO_DATA,   8'hBA, 8'h06};
  localparam logphy_sb_message_t MBTRAIN_RXCLKCAL_DONE_REQ          = {SB_MSG_NO_DATA,   8'hB5, 8'h07};
  localparam logphy_sb_message_t MBTRAIN_RXCLKCAL_DONE_RESP         = {SB_MSG_NO_DATA,   8'hBA, 8'h07};

  // MBTRAIN.VALTRAINCENTER
  localparam logphy_sb_message_t MBTRAIN_VALTRAINCENTER_START_REQ  = {SB_MSG_NO_DATA,   8'hB5, 8'h08};
  localparam logphy_sb_message_t MBTRAIN_VALTRAINCENTER_START_RESP = {SB_MSG_NO_DATA,   8'hBA, 8'h08};
  localparam logphy_sb_message_t MBTRAIN_VALTRAINCENTER_DONE_REQ   = {SB_MSG_NO_DATA,   8'hB5, 8'h09};
  localparam logphy_sb_message_t MBTRAIN_VALTRAINCENTER_DONE_RESP  = {SB_MSG_NO_DATA,   8'hBA, 8'h09};

  // MBTRAIN.VALTRAINVREF
  // Table 7-9 names the final exchange Done; Section 4.5.3.4.7 calls it End.
  localparam logphy_sb_message_t MBTRAIN_VALTRAINVREF_START_REQ  = {SB_MSG_NO_DATA,   8'hB5, 8'h0A};
  localparam logphy_sb_message_t MBTRAIN_VALTRAINVREF_START_RESP = {SB_MSG_NO_DATA,   8'hBA, 8'h0A};
  localparam logphy_sb_message_t MBTRAIN_VALTRAINVREF_DONE_REQ   = {SB_MSG_NO_DATA,   8'hB5, 8'h0B};
  localparam logphy_sb_message_t MBTRAIN_VALTRAINVREF_DONE_RESP  = {SB_MSG_NO_DATA,   8'hBA, 8'h0B};

  // MBTRAIN.DATATRAINCENTER1
  localparam logphy_sb_message_t MBTRAIN_DATATRAINCENTER1_START_REQ  = {SB_MSG_NO_DATA,   8'hB5, 8'h0C};
  localparam logphy_sb_message_t MBTRAIN_DATATRAINCENTER1_START_RESP = {SB_MSG_NO_DATA,   8'hBA, 8'h0C};
  localparam logphy_sb_message_t MBTRAIN_DATATRAINCENTER1_END_REQ    = {SB_MSG_NO_DATA,   8'hB5, 8'h0D};
  localparam logphy_sb_message_t MBTRAIN_DATATRAINCENTER1_END_RESP   = {SB_MSG_NO_DATA,   8'hBA, 8'h0D};

  // MBTRAIN.DATATRAINVREF
  localparam logphy_sb_message_t MBTRAIN_DATATRAINVREF_START_REQ  = {SB_MSG_NO_DATA,   8'hB5, 8'h0E};
  localparam logphy_sb_message_t MBTRAIN_DATATRAINVREF_START_RESP = {SB_MSG_NO_DATA,   8'hBA, 8'h0E};
  localparam logphy_sb_message_t MBTRAIN_DATATRAINVREF_END_REQ    = {SB_MSG_NO_DATA,   8'hB5, 8'h10};
  localparam logphy_sb_message_t MBTRAIN_DATATRAINVREF_END_RESP   = {SB_MSG_NO_DATA,   8'hBA, 8'h10};

  // MBTRAIN.RXDESKEW
  localparam logphy_sb_message_t MBTRAIN_RXDESKEW_START_REQ                     = {SB_MSG_NO_DATA,   8'hB5, 8'h11};
  localparam logphy_sb_message_t MBTRAIN_RXDESKEW_START_RESP                    = {SB_MSG_NO_DATA,   8'hBA, 8'h11};
  localparam logphy_sb_message_t MBTRAIN_RXDESKEW_END_REQ                       = {SB_MSG_NO_DATA,   8'hB5, 8'h12};
  localparam logphy_sb_message_t MBTRAIN_RXDESKEW_END_RESP                      = {SB_MSG_NO_DATA,   8'hBA, 8'h12};

  // MBTRAIN.DATATRAINCENTER2
  localparam logphy_sb_message_t MBTRAIN_DATATRAINCENTER2_START_REQ  = {SB_MSG_NO_DATA,   8'hB5, 8'h13};
  localparam logphy_sb_message_t MBTRAIN_DATATRAINCENTER2_START_RESP = {SB_MSG_NO_DATA,   8'hBA, 8'h13};
  localparam logphy_sb_message_t MBTRAIN_DATATRAINCENTER2_END_REQ    = {SB_MSG_NO_DATA,   8'hB5, 8'h14};
  localparam logphy_sb_message_t MBTRAIN_DATATRAINCENTER2_END_RESP   = {SB_MSG_NO_DATA,   8'hBA, 8'h14};

  // MBTRAIN.LINKSPEED
  localparam logphy_sb_message_t MBTRAIN_LINKSPEED_START_REQ                       = {SB_MSG_NO_DATA,   8'hB5, 8'h15};
  localparam logphy_sb_message_t MBTRAIN_LINKSPEED_START_RESP                      = {SB_MSG_NO_DATA,   8'hBA, 8'h15};
  localparam logphy_sb_message_t MBTRAIN_LINKSPEED_ERROR_REQ                       = {SB_MSG_NO_DATA,   8'hB5, 8'h16};
  localparam logphy_sb_message_t MBTRAIN_LINKSPEED_ERROR_RESP                      = {SB_MSG_NO_DATA,   8'hBA, 8'h16};
  localparam logphy_sb_message_t MBTRAIN_LINKSPEED_EXIT_TO_REPAIR_REQ              = {SB_MSG_NO_DATA,   8'hB5, 8'h17};
  localparam logphy_sb_message_t MBTRAIN_LINKSPEED_EXIT_TO_REPAIR_RESP             = {SB_MSG_NO_DATA,   8'hBA, 8'h17};
  localparam logphy_sb_message_t MBTRAIN_LINKSPEED_EXIT_TO_SPEED_DEGRADE_REQ       = {SB_MSG_NO_DATA,   8'hB5, 8'h18};
  localparam logphy_sb_message_t MBTRAIN_LINKSPEED_EXIT_TO_SPEED_DEGRADE_RESP      = {SB_MSG_NO_DATA,   8'hBA, 8'h18};
  localparam logphy_sb_message_t MBTRAIN_LINKSPEED_DONE_REQ                        = {SB_MSG_NO_DATA,   8'hB5, 8'h19};
  localparam logphy_sb_message_t MBTRAIN_LINKSPEED_DONE_RESP                       = {SB_MSG_NO_DATA,   8'hBA, 8'h19};
  localparam logphy_sb_message_t MBTRAIN_LINKSPEED_EXIT_TO_PHY_RETRAIN_REQ         = {SB_MSG_NO_DATA,   8'hB5, 8'h1F};
  localparam logphy_sb_message_t MBTRAIN_LINKSPEED_EXIT_TO_PHY_RETRAIN_RESP        = {SB_MSG_NO_DATA,   8'hBA, 8'h1F};

  // MBTRAIN.REPAIR
  localparam logphy_sb_message_t MBTRAIN_REPAIR_INIT_REQ           = {SB_MSG_NO_DATA,   8'hB5, 8'h1B};
  localparam logphy_sb_message_t MBTRAIN_REPAIR_INIT_RESP          = {SB_MSG_NO_DATA,   8'hBA, 8'h1B};
  localparam logphy_sb_message_t MBTRAIN_REPAIR_END_REQ            = {SB_MSG_NO_DATA,   8'hB5, 8'h1D};
  localparam logphy_sb_message_t MBTRAIN_REPAIR_END_RESP           = {SB_MSG_NO_DATA,   8'hBA, 8'h1D};
  localparam logphy_sb_message_t MBTRAIN_REPAIR_APPLY_DEGRADE_REQ  = {SB_MSG_NO_DATA,   8'hB5, 8'h1E};
  localparam logphy_sb_message_t MBTRAIN_REPAIR_APPLY_DEGRADE_RESP = {SB_MSG_NO_DATA,   8'hBA, 8'h1E};

  // --------------------------------------------------------
  // PHYRETRAIN
  // --------------------------------------------------------
  localparam logphy_sb_message_t PHYRETRAIN_RETRAIN_START_REQ  = {SB_MSG_NO_DATA,   8'hC5, 8'h01};
  localparam logphy_sb_message_t PHYRETRAIN_RETRAIN_START_RESP = {SB_MSG_NO_DATA,   8'hCA, 8'h01};

  // --------------------------------------------------------
  // TRAINERROR
  // --------------------------------------------------------
  localparam logphy_sb_message_t TRAINERROR_ENTRY_REQ  = {SB_MSG_NO_DATA,   8'hE5, 8'h00};
  localparam logphy_sb_message_t TRAINERROR_ENTRY_RESP = {SB_MSG_NO_DATA,   8'hEA, 8'h00};

  // --------------------------------------------------------
  // LINKINIT and subsequent RDI transitions
  // --------------------------------------------------------
  localparam logphy_sb_message_t LINKMGMT_RDI_REQ_ACTIVE    = {SB_MSG_NO_DATA,   8'h01, 8'h01};
  localparam logphy_sb_message_t LINKMGMT_RDI_REQ_L1        = {SB_MSG_NO_DATA,   8'h01, 8'h04};
  localparam logphy_sb_message_t LINKMGMT_RDI_REQ_L2        = {SB_MSG_NO_DATA,   8'h01, 8'h08};
  localparam logphy_sb_message_t LINKMGMT_RDI_REQ_LINKRESET = {SB_MSG_NO_DATA,   8'h01, 8'h09};
  localparam logphy_sb_message_t LINKMGMT_RDI_REQ_LINKERROR = {SB_MSG_NO_DATA,   8'h01, 8'h0A};
  localparam logphy_sb_message_t LINKMGMT_RDI_REQ_RETRAIN   = {SB_MSG_NO_DATA,   8'h01, 8'h0B};
  localparam logphy_sb_message_t LINKMGMT_RDI_REQ_DISABLE   = {SB_MSG_NO_DATA,   8'h01, 8'h0C};
  localparam logphy_sb_message_t LINKMGMT_RDI_RSP_ACTIVE    = {SB_MSG_NO_DATA,   8'h02, 8'h01};
  localparam logphy_sb_message_t LINKMGMT_RDI_RSP_PMNAK     = {SB_MSG_NO_DATA,   8'h02, 8'h02};
  localparam logphy_sb_message_t LINKMGMT_RDI_RSP_LINKRESET = {SB_MSG_NO_DATA,   8'h02, 8'h09};
  localparam logphy_sb_message_t LINKMGMT_RDI_RSP_LINKERROR = {SB_MSG_NO_DATA,   8'h02, 8'h0A};
  localparam logphy_sb_message_t LINKMGMT_RDI_RSP_RETRAIN   = {SB_MSG_NO_DATA,   8'h02, 8'h0B};
  localparam logphy_sb_message_t LINKMGMT_RDI_RSP_DISABLE   = {SB_MSG_NO_DATA,   8'h02, 8'h0C};

  // --------------------------------------------------------
  // Shared mainband training tests / data-to-clock point tests and eye sweeps
  // --------------------------------------------------------
  localparam logphy_sb_message_t START_TX_INIT_D2C_POINT_TEST_REQ    = {SB_MSG_WITH_DATA, 8'h85, 8'h01};
  localparam logphy_sb_message_t START_TX_INIT_D2C_POINT_TEST_RESP   = {SB_MSG_NO_DATA,   8'h8A, 8'h01};
  localparam logphy_sb_message_t LFSR_CLEAR_ERROR_REQ                = {SB_MSG_NO_DATA,   8'h85, 8'h02};
  localparam logphy_sb_message_t LFSR_CLEAR_ERROR_RESP               = {SB_MSG_NO_DATA,   8'h8A, 8'h02};
  localparam logphy_sb_message_t TX_INIT_D2C_RESULTS_REQ             = {SB_MSG_NO_DATA,   8'h85, 8'h03};
  localparam logphy_sb_message_t TX_INIT_D2C_RESULTS_RESP            = {SB_MSG_WITH_DATA, 8'h8A, 8'h03};
  localparam logphy_sb_message_t END_TX_INIT_D2C_POINT_TEST_REQ      = {SB_MSG_NO_DATA,   8'h85, 8'h04};
  localparam logphy_sb_message_t END_TX_INIT_D2C_POINT_TEST_RESP     = {SB_MSG_NO_DATA,   8'h8A, 8'h04};
  localparam logphy_sb_message_t START_TX_INIT_D2C_EYE_SWEEP_REQ     = {SB_MSG_WITH_DATA, 8'h85, 8'h05};
  localparam logphy_sb_message_t START_TX_INIT_D2C_EYE_SWEEP_RESP    = {SB_MSG_NO_DATA,   8'h8A, 8'h05};
  localparam logphy_sb_message_t END_TX_INIT_D2C_EYE_SWEEP_REQ       = {SB_MSG_NO_DATA,   8'h85, 8'h06};
  localparam logphy_sb_message_t END_TX_INIT_D2C_EYE_SWEEP_RESP      = {SB_MSG_NO_DATA,   8'h8A, 8'h06};
  localparam logphy_sb_message_t START_RX_INIT_D2C_POINT_TEST_REQ    = {SB_MSG_WITH_DATA, 8'h85, 8'h07};
  localparam logphy_sb_message_t START_RX_INIT_D2C_POINT_TEST_RESP   = {SB_MSG_NO_DATA,   8'h8A, 8'h07};
  localparam logphy_sb_message_t RX_INIT_D2C_TX_COUNT_DONE_REQ       = {SB_MSG_NO_DATA,   8'h85, 8'h08};
  localparam logphy_sb_message_t RX_INIT_D2C_TX_COUNT_DONE_RESP      = {SB_MSG_NO_DATA,   8'h8A, 8'h08};
  localparam logphy_sb_message_t END_RX_INIT_D2C_POINT_TEST_REQ      = {SB_MSG_NO_DATA,   8'h85, 8'h09};
  localparam logphy_sb_message_t END_RX_INIT_D2C_POINT_TEST_RESP     = {SB_MSG_NO_DATA,   8'h8A, 8'h09};
  localparam logphy_sb_message_t START_RX_INIT_D2C_EYE_SWEEP_REQ     = {SB_MSG_WITH_DATA, 8'h85, 8'h0A};
  localparam logphy_sb_message_t START_RX_INIT_D2C_EYE_SWEEP_RESP    = {SB_MSG_NO_DATA,   8'h8A, 8'h0A};
  localparam logphy_sb_message_t RX_INIT_D2C_RESULTS_REQ             = {SB_MSG_NO_DATA,   8'h85, 8'h0B};
  localparam logphy_sb_message_t RX_INIT_D2C_RESULTS_RESP            = {SB_MSG_WITH_DATA, 8'h8A, 8'h0B};
  localparam logphy_sb_message_t RX_INIT_D2C_SWEEP_DONE_WITH_RESULTS = {SB_MSG_WITH_DATA, 8'h81, 8'h0C};
  localparam logphy_sb_message_t END_RX_INIT_D2C_EYE_SWEEP_REQ       = {SB_MSG_NO_DATA,   8'h85, 8'h0D};
  localparam logphy_sb_message_t END_RX_INIT_D2C_EYE_SWEEP_RESP      = {SB_MSG_NO_DATA,   8'h8A, 8'h0D};
