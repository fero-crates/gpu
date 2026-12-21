# gpu

Cross-platform, safe, WebGPU-inspired GPU compute and rendering library for Fero — written in pure Fero with zero third-party C dependencies.

## Features

- **Safe, modern WebGPU-style API**: `Instance`, `Adapter`, `Device`, `Queue`, `Buffer`, `Texture`, `TextureView`, `Sampler`, `BindGroupLayout`, `BindGroup`, `PipelineLayout`, `ShaderModule`, `RenderPipeline`, `ComputePipeline`, `CommandEncoder`, `RenderPass`, `ComputePass`, `RenderBundle`, `QuerySet`, and `Surface`.
- **Pure-Fero WGSL shader compiler**: Automatically compiles `ShaderSource::Wgsl` to Apple MSL, Khronos SPIR-V 1.3, and Microsoft HLSL SM 5.1, plus native `ShaderSource::Msl`, `ShaderSource::SpirV`, and `ShaderSource::Hlsl` passthrough.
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

## License

MIT

## Feature Flags

All backends and the WGSL compiler are enabled by default (`default = ["wgsl", "vulkan", "dx12", "metal", "webgpu"]`). Disable `wgsl` when shipping precompiled native shaders, or select a single backend on Windows (`dx12` vs `vulkan`).
