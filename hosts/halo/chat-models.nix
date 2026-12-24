# Chat-capable llama-swap routes, shared by Open WebUI (./openwebui.nix),
# opencode (home/mani/programs/opencode.nix) and claude-halo
# (home/mani/programs/claude-halo.nix): opencode can't discover models
# from /v1/models, so both clients need the list spelled out. Keep in sync
# with the `models` attrset in ./llm.nix. Image, speech, embedding and video
# routes are deliberately absent: selecting one in a chat picker would send
# /v1/chat/completions, which those Gufo servers reject.
rec {
  # opencode's and claude-halo's default chat model, and Open WebUI's default
  # chat model. Not part of the resident image set (matrix set gufo-qwen4-x3),
  # so a cold first request pays llama-swap's load time.
  qwen4 = "gufo/Qwen4-35B-A3B-DFlash2-x3";

  # Open WebUI's task model (titles, tags, follow-ups, image prompts) and the
  # only chat model llama-swap keeps resident beside Qwen Image (matrix set
  # gufo-image-qwen36).
  qwen36 = "Qwen3.6-35B-A3B-MTP-GGUF";

  chatModels = [
    qwen36
    "Qwen3.8-27B-TURBO-Fable-Cold-Fusion-MTP-GGUF"
    "gufo/Qwen3.8-Flash-Next-MTP"
    "gufo/DeepSeek-V4-Flash-DSpark"
    "gufo/Qwen4-35B-A3B-DFlash2"
    qwen4
    "gufo/NemoChonk-Nano-95B-MTP"
  ];
}