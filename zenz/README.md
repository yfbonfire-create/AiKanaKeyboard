# AiKana Zenz context ranking

Uses Miwa Keita's **zenz-v3.2-xsmall Q5_K_M**, an approximately 20 MB GGUF model.
The pinned model is redistributed unmodified under CC BY-SA 4.0. It uses the azooKey llama.cpp fork (MIT), pinned to `10131b23ee0dbd9d03dfc618cec9fe3402919277`.
Model SHA-256: `00c64b3d318045a708d0cad5434faccab10f5481a49e6362864551fd0995fa58`.

This first integration scores up to eight existing dictionary candidates conditioned on the reading and left document context, then applies AiKana's learned word ranking. It does not perform free text generation. It does not claim to reproduce the full Zenzai speculative decoding pipeline.

The first dictionary candidates display immediately. A serial worker starts scoring after 180 ms of input inactivity. Each native scoring call has a one-second compute budget. Caches include reading, context and candidate list; stale results cannot replace candidates for another key. Keyboard commit/hide cancels queued work; hide frees model memory. iPhone memory warnings stop model reloads for that keyboard instance. Model loading or inference failure preserves ordinary candidates.

- iPhone: gear menu → `Zenz：ON/OFF` (default ON).
- Android: gear menu → `Zenz 文脈補強：ON/OFF` (default ON).
- Inference is offline; no document text is sent to a server by Zenz.
- English, symbol and bracket entry retain their existing pipeline.

`python3 zenz/prepare.py host` fetches the pinned model/backend, builds the CPU scorer and tests real context-dependent ranking (`箸` with food context, `橋` with river context), time budget and output buffer fallback. `python3 zenz/prepare.py ios` builds the arm64 static library for the keyboard extension. The model and library are prepared by the existing native iPhone workflow.

Phone latency and memory must be verified on physical devices. The host smoke tests verify actual model inference, not a fixture or simulated model.

2.16 ranking policy: keep the native first choice stable, rerank only nearby existing candidates, and skip neural ranking when left context is empty. Explicit candidate selections remain above native/model ordering. Default confirmations no longer reinforce a possibly wrong first suggestion. Exact homonyms precede prefix completions.
