# ZCU102 & u-dma-buf Hardware Safety Rules

When writing, editing, or debugging any C, C++, Python, or shell code that interacts with `/dev/udmabuf*`, FPGA registers, or DMA transfers on the ZCU102, you MUST enforce these rules:

1. **Zero Cache-Flush Stalls (`O_SYNC`):**
   - Always open `/dev/udmabufX` using `O_RDWR | O_SYNC` (in C `open()` or Python `os.open()`).
   - Never write to `sync_for_cpu` or `sync_for_device` inside loops or across full buffer sizes. Only use sysfs sync on small, exact `sync_offset`/`sync_size` byte slices if explicitly requested.

2. **Mandatory Yields & Timeouts in Hardware Loops:**
   - Never write unyielding `while` spinlocks polling FPGA status registers.
   - Every hardware polling loop MUST include a scheduler yield (`usleep(10)` in C/C++, `time.sleep(0.0001)` in Python) AND a finite timeout counter that aborts cleanly with an error message.

3. **Dynamic Physical Address & Strict Bounds Checking:**
   - Always read the physical address dynamically from `/sys/class/u-dma-buf/udmabufX/phys_addr` (with fallback to `/sys/class/udmabuf/udmabufX/phys_addr`) and size from `size`. Never pass virtual `mmap` addresses to FPGA registers.
   - Always validate `offset + transfer_bytes <= buffer_size` before starting a DMA transfer so the FPGA never writes out-of-bounds or hangs the AXI interconnect.

4. **Safe Bitstream & Cleanup Lifecycle:**
   - Ensure the FPGA DMA engine is stopped/idle before unmapping memory or closing `/dev/udmabufX`.
   - Never read or write FPGA AXI registers before verifying the bitstream is loaded via `fpgautil` and PL resets are de-asserted.

5. **CPU & Memory Coexistence (Python + DMA):**
   - Keep `udmabuf` sizes minimal so CMA does not starve `numpy`, `stim`, or `pymatching` of system RAM.
   - Pin real-time DMA loops and heavy Python decoding workloads to separate CPU cores (`taskset`) when running concurrently.
