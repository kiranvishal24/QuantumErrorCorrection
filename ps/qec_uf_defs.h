/* Shared hardware/software definitions for QEC Union-Find Decoder on ZCU102
 * Keep synchronized with rtl/qec_uf_defs.vh
 */

#ifndef QEC_UF_DEFS_H
#define QEC_UF_DEFS_H

#include <stdint.h>

#define QEC_MAX_NODES          4096U
#define QEC_BOUNDARY_ID        0x0FFFU
#define QEC_MAX_EDGES          16384U
#define QEC_MAX_ADJ            32768U
#define QEC_WEIGHT_W           6U
#define QEC_OBS_W              1U

#define QEC_MODE_PLAIN         0U
#define QEC_MODE_WEIGHTED      1U
#define QEC_MODE_CORRELATED    2U

/* AXI4-Lite Register Map (Byte Offsets) */
#define REG_CTRL               0x000U
#define REG_STATUS             0x004U
#define REG_DISTANCE           0x008U
#define REG_NUM_NODES          0x00CU
#define REG_NUM_EDGES          0x010U
#define REG_WIN_COMMIT         0x014U
#define REG_WIN_BUFFER         0x018U
#define REG_ROUND_PERIOD       0x01CU
#define REG_MODE               0x020U
#define REG_WEIGHT_SHIFT       0x024U
#define REG_GRAPH_LOAD_ADDR    0x028U
#define REG_GRAPH_LOAD_DATA0   0x02CU
#define REG_GRAPH_LOAD_DATA1   0x030U
#define REG_DEFECT_ADDR        0x034U
#define REG_DEFECT_DATA        0x038U

#define REG_CNT_DECODE_CYCLES  0x040U
#define REG_CNT_TOTAL_CYCLES   0x044U
#define REG_CNT_MAX_QDEPTH     0x048U
#define REG_CNT_MAX_REACT_TIME 0x04CU
#define REG_CNT_WIN_COUNT      0x050U
#define REG_CNT_MISS_COUNT     0x054U
#define REG_CNT_GROW_ITERS     0x058U
#define REG_LAST_RESULT        0x060U

/* Table Selectors for REG_GRAPH_LOAD_ADDR[1:0] */
#define TBL_SEL_NODE           0U
#define TBL_SEL_EDGE           1U
#define TBL_SEL_ADJ            2U

/* Static Node Descriptor (loaded into Node Static ROM/BRAM):
 *   [14:0]  adj_offset (15 bits)
 *   [19:15] degree     (5 bits)
 *   [20]    in_commit  (1 bit: 1 if node belongs to commit region)
 *   [31:21] reserved
 */
typedef struct {
    uint32_t word0;
} qec_node_desc_t;

/* Static Edge Descriptor (64-bit, loaded via DATA0 + DATA1):
 *   word0[11:0]  node_a     (12 bits)
 *   word0[23:12] node_b     (12 bits, 0xFFF = boundary)
 *   word0[29:24] weight     (6 bits)
 *   word0[30]    obs_mask   (1 bit)
 *   word0[31]    in_commit  (1 bit: 1 if edge correction is in commit region)
 *   word1[13:0]  partner_id (14 bits, correlated partner edge ID, 0x3FFF = none)
 *   word1[31:14] reserved
 */
typedef struct {
    uint32_t word0;
    uint32_t word1;
} qec_edge_desc_t;

/* Syndrome Packet Header (32-bit AXI4-Stream word 0):
 *   [15:0]  shot_id
 *   [23:16] round_idx
 *   [24]    last_round
 *   [31:25] payload_words (number of 32-bit defect words following header)
 */
typedef uint32_t qec_syn_hdr_t;

/* Result Packet (two 64-bit / four 32-bit AXI4-Stream words):
 *   word0: [15:0] shot_id, [31:16] window_id
 *   word1: [0] pred_obs, [1] deadline_miss, [2] overflow, [3] truncated, [15:4] qdepth_at_issue
 *   word2: [31:0] decode_cycles
 *   word3: [31:0] reaction_time_cycles
 */
typedef struct {
    uint32_t word0;
    uint32_t word1;
    uint32_t word2;
    uint32_t word3;
} qec_result_pkt_t;

#endif /* QEC_UF_DEFS_H */
