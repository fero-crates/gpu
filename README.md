# gpu

Cross-platform, safe, WebGPU-inspired GPU compute and rendering library for Fero — written in pure Fero with zero third-party C dependencies.

## Features

- **Safe, modern WebGPU-style API**: `Instance`, `Adapter`, `Device`, `Queue`, `Buffer`, `Texture`, `TextureView`, `Sampler`, `BindGroupLayout`, `BindGroup`, `PipelineLayout`, `ShaderModule`, `RenderPipeline`, `ComputePipeline`, `CommandEncoder`, `RenderPass`, `ComputePass`, `RenderBundle`, `QuerySet`, and `Surface`.
- **Pure-Fero WGSL shader compiler**: Automatically compiles `ShaderSource::Wgsl` to Apple MSL, Khronos SPIR-V 1.3, and Microsoft HLSL SM 5.1, covering the WGSL builtin-function surface on every backend (numeric, integer and bit manipulation, logical, matrix, data packing, derivative, texture sampling/load/store/query, atomic and synchronization builtins), plus native `ShaderSource::Msl`, `ShaderSource::SpirV`, and `ShaderSource::Hlsl` passthrough. Storage and uniform buffers use the WGSL memory layout on every backend (the generated HLSL decodes storage buffers as `ByteAddressBuffer` and uniforms as raw `uint4` registers, so HLSL cbuffer packing never leaks into the data layout); on Direct3D 12 storage buffers are bound as raw views, so hand-written HLSL must declare them as `ByteAddressBuffer` / `RWByteAddressBuffer`.
- **Native OS backends**:
  - **macOS**: Native `Metal.framework` + `QuartzCore.framework` (`CAMetalLayer`) via Objective-C runtime.
  - **Windows**: Native Direct3D 12 (`d3d12.dll` / `dxgi.dll` / `d3dcompiler_47.dll`) and dynamic Vulkan 1.1 (`vulkan-1.dll`) with runtime backend selection (`Backends::DX12`, `Backends::VULKAN`).
  - **Linux / Android**: Dynamic Vulkan 1.1 (`libvulkan.so.1`) loader.
  - **Web (`js-wasm32`)**: Browser WebGPU (`navigator.gpu`) and, where the browser has none, WebGL2 (`canvas.getContext("webgl2")`). Create the `Surface` before the adapter. WebGL2 has no compute shaders, storage buffers or textures, multisampling, queries and compressed textures; asking for them gives `GpuError::Unsupported`. A shader there sees a texture only as a whole, not a view of some of its layers.
- **Modern GPU capabilities**: MSAA resolve, depth & stencil testing, blend constants, dynamic uniform offsets, indirect draw/dispatch, BC1–BC7 / ETC2 / ASTC 4×4 block-compressed textures, occlusion & timestamp `QuerySet`s, reusable `RenderBundle`s, async `Future` buffer readback (`Buffer::read_async`), compute shader subgroups (`enable subgroups;`), bindless resource arrays (`binding_array<...>`), and hardware ray tracing (`Blas`, `Tlas`, `build_acceleration_structures`). Not every device has all of them: ask `Adapter::features`. Ray tracing is only there on Metal, subgroups are not on Direct3D 12, and ETC2 / ASTC textures are on Apple Silicon and mobile GPUs.
- **Window-agnostic surfaces**: Decoupled from any windowing crate via `SurfaceTarget` raw handles (pairs seamlessly with `window`, `math`, and `image`).

## Limits to know

- What the API or a device cannot do is an error (`GpuError::Validation` or `GpuError::Unsupported`), not a silent wrong result. WGSL with type errors is refused, also where a driver would accept the generated code.
- On Direct3D 12 the GPU cannot copy into a `UNIFORM` or `MAP_WRITE` buffer (use `Queue::write_buffer`), and `@builtin(vertex_index)` and `@builtin(instance_index)` start at 0, without `first_vertex`, `base_vertex` and `first_instance`.
- Timestamps are in ticks of the device on Vulkan and Direct3D 12, and the length of a tick is not available yet.
- **Software Direct3D 12 (WARP):** the WARP of Windows 10.0.26100 can crash in its shader compiler when several devices are used from several threads at once. Use one device at a time there, or put the newer `d3d10warp.dll` of the NuGet package `Microsoft.Direct3D.WARP` next to the program.

## Quick Start

```fero
use gpu::{Backends, DeviceDescriptor, Instance, PowerPreference, RequestAdapterOptions};

let instance = Instance::new(Backends::PRIMARY);
let adapter = instance
    .request_adapter(&RequestAdapterOptions {
        power_preference: PowerPreference::HighPerformance,
    })
    .unwrap();
let (device, queue) = adapter.request_device(&DeviceDescriptor::default()).unwrap();
```

## Examples

### Event Horizon (`singularity`)

An interactive real-time GPU compute & rendering showcase built with `gpu` + `window` in 100% pure WGSL (cross-compiled to Metal, DX12, and Vulkan):

- **Compute Pass**: Simulates **32,768** relativistic plasma particles in a zero-copy `STORAGE | VERTEX` buffer.
- **Backdrop Render Pass**: Procedural Kerr black hole with Schwarzschild event horizon shadow, gravitationally lensed Gargantua photon arches, Doppler-beamed accretion disk, Einstein-ring starfield, and cosmic nebula.
- **Instanced Particle Pass**: Draws all 32,768 velocity-stretched additive HDR plasma filaments in a single instanced draw call.

Run it live:

```sh
fero run --example singularity
```

Controls:
- **Left Click (Hold)**: Spawn a gravity vortex around the cursor
- **Right Click (Hold)**: Trigger a plasma shockwave repulsor
- **Space**: Detonate a supernova relativistic shockwave pulse
- **`1` / `2` / `3`** or **Mouse Wheel**: Switch cosmic regime (*Gargantua Accretion* / *Binary Tidal Dance* / *Harmonic Mandala*)
- **`R`**: Reset particle galaxy
- **`H`**: Show / hide the top-right telemetry HUD overlay (FPS, regime, GPU info, controls)
- **`Esc`**: Quit

Headless offscreen snapshot mode (renders to a 1280×800 PPM image without opening a window):

```sh
fero run --example singularity -- --snapshot frame.ppm 180 0
```

### Misty Dawn Forest (`forest`)

A 3D scene: a beech and oak forest at daybreak with thick ground fog, a low sun and
crepuscular light shafts (the Tyndall effect) breaking through the canopy, plus sunlit dust
motes drifting in the beams. It exercises the 3D side of the API: trunks and branches from one
instanced cylinder that the vertex shader bends and flares into roots, canopies of tens of
thousands of leaf sprigs and a field of grass blades generated in the vertex shader from
storage buffers, triangle-strip ferns, a detailed forest path (soil, pebbles, roots, leaves), a
sun shadow map in an `R32Float` target, a 4x MSAA HDR pass with two colour targets resolved at
the end of the pass and alpha-to-coverage for the leaf cut-outs, a half-resolution volumetric
fog pass that marches the shadow map and is upsampled depth-aware in a final composite pass
(ACES tone mapping), and a compute pass for the dust.

```sh
fero run --example forest
```

FPS-style controls: the mouse looks around (the cursor is captured; `Esc` releases it, a click
captures it again), `W`/`S`/`A`/`D` to walk, `F` cycles the fog density, `Space` pauses
time. `--no-vsync` shows the uncapped frame rate in the title bar, and
`fero run --example forest -- --snapshot forest.ppm 60` renders offscreen.

## Feature Flags

All backends and the WGSL compiler are enabled by default (`default = ["wgsl", "vulkan", "dx12", "metal", "webgpu", "webgl"]`). Disable `wgsl` when shipping precompiled native shaders, or select a single backend on Windows (`dx12` vs `vulkan`).

## Debugging

Set `FERO_GPU_DEBUG=1` to turn on the native API validation of whichever backend is in use;
messages are printed to stderr prefixed with `[fero-gpu <backend>]`:

- **Direct3D 12**: the D3D12 debug layer (requires the "Graphics Tools" optional Windows
  feature). Messages are dumped after every queue submission, which is the quickest way to
  find out why a device was removed (`DXGI_ERROR_DEVICE_REMOVED`, HRESULT `0x887a0005`).
- **Vulkan**: `VK_LAYER_KHRONOS_validation` plus a `VK_EXT_debug_utils` messenger (requires
  the Vulkan SDK or your distribution's validation-layers package; without them the backend
  says so and runs unvalidated).
- **Metal**: `MTL_DEBUG_LAYER=1` is set before the first Metal call, with errors and warnings
  logged instead of aborting. Metal reads these variables when the framework initialises, so
  if nothing shows up, export `MTL_DEBUG_LAYER=1` in the shell before launching.
- **WebGPU**: nothing to enable; the browser reports validation errors in its console. `fero test --target js-wasm32` runs the tests in a headless browser.

Validation adds CPU overhead to every call: use it while developing, not in release builds.

On Windows the crate picks Direct3D 12 first and falls back to Vulkan. Set
`FERO_GPU_BACKEND=vulkan` to try Vulkan first instead, which is handy for checking a shader
against both backends on one machine:

```sh
FERO_GPU_BACKEND=vulkan FERO_GPU_DEBUG=1 fero run --example forest
```

With `FERO_GPU_DEBUG=1` the Vulkan backend also writes every SPIR-V module it creates to the
system temp directory as `fero_gpu_shader_<n>.spv`, ready for `spirv-val` / `spirv-dis` from
the Vulkan SDK.

## License

MIT
