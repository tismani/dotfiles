# Chat-capable llama-swap routes, shared by Open WebUI (./openwebui.nix),
# opencode (home/mani/programs/opencode.nix) and claude-halo
# (home/mani/programs/claude-halo.nix): opencode can't discover models
# from /v1/models, so both clients need the list spelled out. Keep in sync
# with the `models` attrset in ./llm.nix. Image, speech, embedding and video
# routes are deliberately absent: selecting one in a chat picker would send
# /v1/chat/completions, which those Gufo servers reject.
rec {
  # The only chat model llama-swap keeps resident beside Qwen Image (matrix
  # set gufo-image-gemma), hence the Open WebUI default.
  gemma = "Gemma-4-26B-A4B-it-MTP-GGUF";

  # opencode's and claude-halo's default chat model. Unlike gemma it is not
  # part of the resident image set (matrix set gufo-qwen4-x3), so a cold
  # first request pays llama-swap's load time.
  qwen4 = "gufo/Qwen4-35B-A3B-DFlash2-x3";

  chatModels = [
    gemma
    "Qwen3.6-35B-A3B-MTP-GGUF"
    "Qwen3.8-27B-GGUF"
    "Qwen3.8-27B-TURBO-Fable-Cold-Fusion-MTP-GGUF"
    "gufo/Qwen3.8-27B-DFlash2"
    "gufo/Qwen3.8-Flash-Next-MTP"
    "gufo/DeepSeek-V4-Flash-DSpark"
    "gufo/Inkling-2-Mini-DSpark"
    "gufo/Qwen4-35B-A3B-DFlash2"
    qwen4
    "NVIDIA-Nemotron-3.5-Lightning-30B-A3B-GGUF"
  ];
}
