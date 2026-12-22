# gpu

Cross-platform, safe, WebGPU-inspired GPU compute and rendering library for Fero — written in pure Fero with zero third-party C dependencies.

## Features

- **Safe, modern WebGPU-style API**: `Instance`, `Adapter`, `Device`, `Queue`, `Buffer`, `Texture`, `TextureView`, `Sampler`, `BindGroupLayout`, `BindGroup`, `PipelineLayout`, `ShaderModule`, `RenderPipeline`, `ComputePipeline`, `CommandEncoder`, `RenderPass`, `ComputePass`, `RenderBundle`, `QuerySet`, and `Surface`.
- **Pure-Fero WGSL shader compiler**: Automatically compiles `ShaderSource::Wgsl` to Apple MSL, Khronos SPIR-V 1.3, and Microsoft HLSL SM 5.1, plus native `ShaderSource::Msl`, `ShaderSource::SpirV`, and `ShaderSource::Hlsl` passthrough. Storage and uniform buffers use the WGSL memory layout on every backend (the generated HLSL decodes storage buffers as `ByteAddressBuffer` and uniforms as raw `uint4` registers, so HLSL cbuffer packing never leaks into the data layout); on Direct3D 12 storage buffers are bound as raw views, so hand-written HLSL must declare them as `ByteAddressBuffer` / `RWByteAddressBuffer`.
- **Native OS backends**:
  - **macOS**: Native `Metal.framework` + `QuartzCore.framework` (`CAMetalLayer`) via Objective-C runtime.
  - **Windows**: Native Direct3D 12 (`d3d12.dll` / `dxgi.dll` / `d3dcompiler_47.dll`) and dynamic Vulkan 1.1 (`vulkan-1.dll`) with runtime backend selection (`Backends::DX12`, `Backends::VULKAN`).
  - **Linux / Android**: Dynamic Vulkan 1.1 (`libvulkan.so.1`) loader.
  - **Web (`js-wasm32`)**: Browser WebGPU (`navigator.gpu`) backend.
- **Modern GPU capabilities**: MSAA resolve, depth & stencil testing, blend constants, dynamic uniform offsets, indirect draw/dispatch, BC1–BC7 / ETC2 / ASTC 4×4 block-compressed textures, occlusion & timestamp `QuerySet`s, reusable `RenderBundle`s, async `Future` buffer readback (`Buffer::read_async`), compute shader subgroups (`enable subgroups;`), bindless resource arrays (`binding_array<...>`), and hardware ray tracing (`Blas`, `Tlas`, `build_acceleration_structures`).
- **Window-agnostic surfaces**: Decoupled from any windowing crate via `SurfaceTarget` raw handles (pairs seamlessly with `window`, `math`, and `image`).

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

## Feature Flags

All backends and the WGSL compiler are enabled by default (`default = ["wgsl", "vulkan", "dx12", "metal", "webgpu"]`). Disable `wgsl` when shipping precompiled native shaders, or select a single backend on Windows (`dx12` vs `vulkan`).

## Debugging

Set `FERO_GPU_DEBUG=1` to enable the Direct3D 12 debug layer on Windows (requires the
"Graphics Tools" optional feature). Validation messages are printed to stderr after every
queue submission, which is the quickest way to find out why a device was removed
(`DXGI_ERROR_DEVICE_REMOVED`, HRESULT `0x887a0005`).

## License

MIT
