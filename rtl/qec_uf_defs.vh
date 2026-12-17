// Shared hardware/software definitions for QEC Union-Find Decoder on ZCU102
// Keep synchronized with ps/qec_uf_defs.h

`ifndef QEC_UF_DEFS_VH
`define QEC_UF_DEFS_VH

// ---------------------------------------------------------------------------
// Maximum compile-time table capacities (default Phase 3/4/8 parameterisable)
// ---------------------------------------------------------------------------
`define QEC_MAX_NODES          4096    // 12-bit node ID (0..4094; 4095 = BOUNDARY)
`define QEC_NODE_ID_W          12
`define QEC_BOUNDARY_ID        12'hFFF

`define QEC_MAX_EDGES          16384   // 14-bit edge ID
`define QEC_EDGE_ID_W          14

`define QEC_MAX_ADJ            32768   // 15-bit adjacency list entries (2 * edges)
`define QEC_ADJ_ID_W           15

`define QEC_WEIGHT_W           6       // 6-bit integer edge weight (1..63)
`define QEC_OBS_W              1       // 1-bit logical observable mask (memory_z/x)
`define QEC_DEG_W              5       // Node degree up to 31 (max DEM degree = 12)

// ---------------------------------------------------------------------------
// Decoder Operating Modes (MODE register)
// ---------------------------------------------------------------------------
`define QEC_MODE_PLAIN         2'd0
`define QEC_MODE_WEIGHTED      2'd1
`define QEC_MODE_CORRELATED    2'd2

// ---------------------------------------------------------------------------
// AXI4-Lite Register Map (Byte Offsets)
// ---------------------------------------------------------------------------
`define REG_CTRL               12'h000  // [0] start, [1] soft_reset, [2] stream_en, [3] irq_en
`define REG_STATUS             12'h004  // [0] busy, [1] done, [2] overflow, [3] err_cfg, [7:4] fsm_state
`define REG_DISTANCE           12'h008  // [7:0] code distance d
`define REG_NUM_NODES          12'h00C  // [15:0] active nodes in window graph
`define REG_NUM_EDGES          12'h010  // [15:0] active edges in window graph
`define REG_WIN_COMMIT         12'h014  // [7:0] commit rounds
`define REG_WIN_BUFFER         12'h018  // [7:0] buffer rounds
`define REG_ROUND_PERIOD       12'h01C  // [31:0] T_round in PL clock cycles
`define REG_MODE               12'h020  // [1:0] 0=plain, 1=weighted, 2=correlated
`define REG_WEIGHT_SHIFT       12'h024  // [7:0] correlated reweight shift/scale
`define REG_GRAPH_LOAD_ADDR    12'h028  // [1:0] table_sel (0=node,1=edge,2=adj), [19:2] index
`define REG_GRAPH_LOAD_DATA0   12'h02C  // [31:0] lower 32 bits of table entry
`define REG_GRAPH_LOAD_DATA1   12'h030  // [31:0] upper 32 bits of table entry (triggers write)
`define REG_DEFECT_ADDR        12'h034  // [11:0] defect node index
`define REG_DEFECT_DATA        12'h038  // [0] defect bit (triggers write)

// Performance Counters (Read-Only)
`define REG_CNT_DECODE_CYCLES  12'h040  // Last window decode cycles
`define REG_CNT_TOTAL_CYCLES   12'h044  // Total active cycles
`define REG_CNT_MAX_QDEPTH     12'h048  // Max window queue depth observed
`define REG_CNT_MAX_REACT_TIME 12'h04C  // Max reaction time (cycles)
`define REG_CNT_WIN_COUNT      12'h050  // Total windows decoded
`define REG_CNT_MISS_COUNT     12'h054  // Deadline miss count
`define REG_CNT_GROW_ITERS     12'h058  // Growth iterations (last window)

// Single-shot / Low-rate Debug Access
`define REG_LAST_RESULT        12'h060  // [0] pred_obs, [31:16] shot_id

`endif // QEC_UF_DEFS_VH
