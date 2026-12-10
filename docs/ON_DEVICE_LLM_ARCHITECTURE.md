# On-Device Local LLM Architecture (MICROTRACE)

## 1. Goal & Motivation

Previously, MICROTRACE relied on an external HTTP server (Clearport / `llama.cpp` running inside Termux at `127.0.0.1:8080/v1`) for its AI Copilot. Requiring users to install Termux, configure a local server, and keep it running in the background creates friction for field microbiologists and offline clinical use.

Our goal is **zero-setup, truly in-app on-device LLM inference**:
1. **Auto-detect & select local models** already present on the phone (in app-private storage, common `Download` / `Models` folders, or imported via the system file picker).
2. **Download curated GGUF models directly inside Settings** with live byte/percentage progress, cancellation, and storage cleanup.
3. **Run inference directly inside the Flutter app** with token streaming, offline privacy, and zero external Termux/server dependency.
4. **Keep External HTTP Server (Clearport / llama.cpp)** as an optional secondary backend for power users.

---

## 2. Package Research & Selection

| Package | Version | Runtime | Build / CI Complexity | Platforms | Decision |
| --- | --- | --- | --- | --- | --- |
| **`llamadart`** | `0.26.2` | `llama.cpp` (GGUF) + LiteRT-LM | **Zero C++ toolchain needed** (Dart build hooks fetch prebuilt native binaries) | Android, iOS, macOS, Linux, Windows, Web | **Selected** |
| `llama_flutter_android` | `0.2.6` | `llama.cpp` (GGUF) | Requires NDK r27+ & CMake setup; Android/iOS only | Android, iOS | Runner-up |
| `flutter_llama` | `1.2.1` | `llama.cpp` (GGUF) | Native CMake/NDK compilation on Android | Android, iOS, macOS, Desktop | Higher CI risk |

### Why `llamadart`?
- **CI & Gradle reliability:** Uses Dart native build hooks with prebuilt `llama.cpp` shared libraries, avoiding fragile NDK/CMake version mismatches in GitHub Actions (`ubuntu-latest`).
- **Standard GGUF format:** Compatible with models users already have on their devices from Hugging Face, Ollama exports, PocketPal, or Termux.
- **Native streaming & context management:** `LlamaEngine.load(LlamaModel(ModelSource.path(path)))` and `engine.create(messages)` stream `LlamaCompletionChunk` deltas cleanly off the UI thread.
- **Cross-platform safe:** Compiles cleanly on Android release builds, Linux unit tests, and Brave Web previews.

---

## 3. Curated On-Device GGUF Catalog

All curated models use **4-bit quantization (`Q4_K_M`)** for fast CPU/GPU mobile inference and low RAM footprint:

| Model | File Size | Approx. RAM | Best For | Source |
| --- | --- | --- | --- | --- |
| **SmolLM2 360M Instruct** | ~258 MiB (`270,590,880` B) | ~450 MB | Fast Q&A on any phone (4 GB+ RAM) | `bartowski/SmolLM2-360M-Instruct-GGUF` |
| **Qwen2.5 0.5B Instruct** | ~469 MiB (`491,400,032` B) | ~750 MB | Recommended balance of speed & lab reasoning | `Qwen/Qwen2.5-0.5B-Instruct-GGUF` |
| **Qwen2.5 1.5B Instruct** | ~1.04 GiB (`1,117,320,736` B) | ~1.6 GB | High-detail analysis on flagship phones (8 GB+ RAM) | `Qwen/Qwen2.5-1.5B-Instruct-GGUF` |

---

## 4. Storage Discovery & Model Lifecycle

1. **App-Private Model Vault (`<appSupportDir>/models/*.gguf`)**:
   - Models downloaded via Settings are streamed into `<appSupportDir>/models/<filename>.part` and atomically renamed to `.gguf` only after full download completion.
2. **Device Scan & System File Picker**:
   - On startup and when opening Settings, MICROTRACE scans `<appSupportDir>/models/` as well as readable external directories (`/storage/emulated/0/Download`, `/storage/emulated/0/Models`, `/sdcard/Download`, `/sdcard/Models`) for existing `.gguf` files.
   - Users can also tap **Import `.gguf` from device** (`file_picker` / Android Storage Access Framework) to select any `.gguf` file without requiring broad storage permissions.
3. **Engine Lifecycle**:
   - `OnDeviceLlmService` lazily loads the selected `.gguf` file via `LlamaEngine.load(...)` on first prompt (or pre-warms when selected), caches the loaded engine for the active `modelPath`, and disposes/reloads cleanly when switching models.

---

## 5. Architecture Flow

```text
Settings -> AI Model Manager
  ├── Mode: On-Device GGUF (Default)
  │     ├── Detected / Downloaded .gguf list -> Select active model
  │     ├── Curated Catalog -> Streamed HTTP download with progress & cancel
  │     └── Import .gguf -> Android SAF file_picker
  └── Mode: External Server (Optional)
        └── OpenAI-compatible URL (e.g. Clearport http://127.0.0.1:8080/v1)

AssistantController.sendMessage()
  ├── if mode == onDevice -> OnDeviceLlmService (llamadart LlamaEngine.create stream)
  └── if mode == externalServer -> LocalAiService (HTTP /v1/chat/completions SSE stream)
```
