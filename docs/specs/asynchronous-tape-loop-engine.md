#Specification: Asynchronous 7-Track Tape-Loop & 8-Voice Ambient Engine

## 1. IP-Isolated Playback Contract (`AmbientSynthPlayerProtocol`)
- `AppUI` and `ComputeMetal` communicate exclusively with `@MainActor protocol AmbientSynthPlayerProtocol`.
- Supports an optional symbol-stripped `ExternalSynthPlayer.xcframework` binary slot (`external_synth_player_abi.h`) alongside the default MIT **Asynchronous 7-Loop Tape & Felt-Piano Engine** (`Sources/CoreC/tape_loop_synth.c`, `768 KB` pre-allocated arena).

## 2. Asynchronous 7-Track Tape-Loop Scheduler (`TapeLoopEngine`)
- Runs 7 independent virtual tape loops (`17.8s`, `20.1s`, `23.5s`, `25.9s`, `29.9s`, `31.8s`, `37.3s` ± micro-jitter) with zero 4/4 grid quantization.
- Each loop triggers a 1-note sustained tone, 2-note interval, or 3-note sparse felt-piano/tine phrase at its phase offset (`70–85%` stochastic gate scaled by `Loop Density`), then rests in silence for the remainder of its cycle.
- **8-Voice Split Polyphony:** 5 warm felt-piano & electric tine voices (`±3 cents` tape wow/flutter, zero-delay trapezoidal 24 dB/oct SVF) + 3 stereo-unison wavetable pad bed voices (`±7 cents`) routed into a `375ms` / `530ms` dual-tap tape delay, stereo chorus, and `~6.5s` `4×4` Hadamard hall/shimmer reverb.
