# Coding Standards & Ratcheted Invariants (`coding-standards.md`)

---

## 1. Boundary & Dependency Rules

1. **Strict Acyclic Dependency Graph:**
   - `AppUI` → `AppEngine` → (`ComputeMetal`, `CoreC`).
   - `CoreC` includes **zero** Objective-C, Swift, or Apple framework headers (`<Foundation/...>`, `<CoreFoundation/...>`, `<Metal/...>`). Only ISO C17 standard headers (`<stdint.h>`, `<stddef.h>`, `<stdbool.h>`, `<stdatomic.h>`, `<math.h>`, `<string.h>`) and `shader_types.h` are permitted.
2. **Deep Modules Over Shallow Wrappers:**
   - `Sources/CoreC/include/karesansui_core.h` exposes a narrow C contract hiding PRNG, stone placement physics, pentatonic scale selection, FM/modal chime voices, and stereo temple reverb inside `karesansui_core.c`.

---

## 2. Real-Time Audio & GPU Memory Determinism

1. **Zero Allocation on Real-Time Paths:**
   - `CoreC` contains **zero** `malloc`, `calloc`, `realloc`, or `free` calls anywhere in the translation unit. All state lives inside caller-provided `ks_audio_arena_t` buffers.
   - `ks_audio_process` executes in `O(1)` space with zero locks, mutexes, syscalls, or I/O. Cross-thread parameter and seed updates use C11 `<stdatomic.h>` atomics with smooth `250 ms` crossfades to guarantee click-free regeneration.
2. **16-Byte Shared Struct Alignment:**
   - Every struct in `Sources/ComputeMetal/include/shader_types.h` enforces `ZEN_STATIC_ASSERT(sizeof(...) % 16 == 0)` and `__alignof__(...) == 16` across C17, Metal 3.1, and Swift 6.
3. **Startup-Cached Metal Pipelines & Tiled 16-Bit Export:**
   - `MTLRenderPipelineState` is compiled and cached once at initialization. High-resolution (`5120x2880` 5K) exports render in horizontal scissor-rect tiles into `RGBA16Float` textures to prevent GPU watchdog stalls before converting to lossless 16-bit per channel PNGs.
