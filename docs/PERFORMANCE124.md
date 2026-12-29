# December ’51 · 012.4 Performance Overhaul

Base: 15fd09934ca6948871b545c22046780a3ec455c1 (012.3).
User measurement on POCO X6 Pro: High 30 FPS (~33.3 ms), Ultra 20 FPS (~50 ms). Target: 60 FPS (16.67 ms), not a measured result of this patch.

## Changes
* Six static PBR shader variants share one source; no change to physical textures, normals, cavity, wetness, materials, or LOD ranges. Compile-time material selection and snow-only backlight avoid processing irrelevant surface paths.
* Volumetric integration retains seven steps and the original optical equation; skips empty or fully occluded intervals and texture sampling at zero density.
* Road reflection still uses 320-wide texture at 12 Hz, original camera/LOD; skips entirely sky-facing views and unnecessary 2D pass and samples outside valid reflected UV.
* Opaque box shadow meshes use unique positions and identical triangle geometry, removing duplicate vertex attributes. Original shadow settings, MSAA, lights and geometry are preserved.
* Sky shader uniforms are uploaded only on visible phase/solar/cloud changes (or immediately on explicit updates); avoids frequent sky radiance invalidation. Snow uses the original count, textures and wind; unused CPU particle settings are not updated on the GPU path.
* Cache invariant values and avoid transient crowd dictionaries in NPC and vehicle hot paths. Same collision, route, steering and animation logic; no additional AI throttling.

## Validation
The Android build executes existing test suites and new quality/geometry/sky checks. The Mobile Vulkan render job makes actual game screenshots, and a paired diagnostic job runs the same code on the exact baseline and optimized source on one runner. CPU callback timing is measured in headless mode; Vulkan timings are from software llvmpipe at 960×540, not the Mali-G615 in the target phone. The diagnostic toggles disable only one effect at a time and restore all settings afterwards; they do not affect the APK. The paired workflow logs contain median, mean and p95 plus draw and primitive counts. Treat single-run timings and changing traffic as approximate.

On-device verification: select 100% (or Auto, which is native), shadows on, High then Ultra; enable Metrics. Compare the same route at identical weather/time for at least 60 seconds after warm-up, record FPS and p95 frame time. Test walking and driving with device temperature and battery state noted. 60 FPS requires a measured real-device frame time <=16.67ms. GitHub CI cannot certify this.
