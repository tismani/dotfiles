{ pkgs, lib, inputs, ... }:

let
  modelCache = "/home/mani/.cache/huggingface/hub";
  qwen36Dir = "${modelCache}/models--unsloth--Qwen3.6-35B-A3B-MTP-GGUF/snapshots/5bc3e238d916f48a861bac2f8a1990a0e9b7e98d";
  qwen38TurboDir = "${modelCache}/models--DavidAU--Qwen3.8-27B-TURBO-Fable-Cold-Fusion-735-882-Heretic-Uncensored-NEO-CODER-MAX-MTP-GGUF/snapshots/ceb55042229d17dcf45df52ad84698339e63d4c5";
  qwen38FlashNextDir = "${modelCache}/models--unsloth--Qwen3.8-Flash-Next-GGUF/snapshots/38bb39ee97821de2c9009abb7e93950eec396e66";
  deepseekV4Dir = "${modelCache}/models--antirez--deepseek-v4-gguf/snapshots/1cd7b564460821938add0475a60b942c409295e0";
  deepseekV4DSparkDir = "${modelCache}/models--antirez--deepseek-v4-gguf/snapshots/e7f04037032990db0346398d249baf9fb9df1ccc";
  qwen3AsrDir = "${modelCache}/models--Qwen--Qwen3-ASR-1.7B/snapshots/7278e1e70fe206f11671096ffdd38061171dd6e5";
  qwen3TtsBaseDir = "${modelCache}/models--Qwen--Qwen3-TTS-12Hz-1.7B-Base/snapshots/fd4b254389122332181a7c3db7f27e918eec64e3";
  qwen3TtsCustomVoiceDir = "${modelCache}/models--Qwen--Qwen3-TTS-12Hz-1.7B-CustomVoice/snapshots/0c0e3051f131929182e2c023b9537f8b1c68adfe";
  qwen3TtsVoiceDesignDir = "${modelCache}/models--Qwen--Qwen3-TTS-12Hz-1.7B-VoiceDesign/snapshots/5ecdb67327fd37bb2e042aab12ff7391903235d3";
  qwenImage21Dir = "${modelCache}/models--Qwen--Qwen-Image-2.1/snapshots/b3179ad355be050328e483a9dfdd9e60cd62adfa";
  minimaxH3Dir = "${modelCache}/models--MiniMaxAI--MiniMax-H3/snapshots/42ed227ee7df40d41602854ae760620d6eb651fe";
  qwen3EmbeddingDir = "${modelCache}/models--Qwen--Qwen3-Embedding-4B-GGUF/snapshots/f4602530db1d980e16da9d7d3a70294cf5c190be";
  # Revisions are Gufo's own pins from src/models/qwen4_35b_a3b/models.lock.json.
  qwen4Dir = "${modelCache}/models--unsloth--Qwen4-35B-A3B-GGUF/snapshots/400b9113d44de8dfb8541a690aebbeaf8f597d3b";
  qwen4DFlashDir = "${modelCache}/models--gufo-org--Qwen4-35B-A3B-DFlash2-GGUF/snapshots/66d7eb473e4a26ce6331e7cf78a2551b439e341a";
  # Revision is Gufo's own pin from src/models/nemochonk_nano/models.lock.json.
  nemochonkDir = "${modelCache}/models--unsloth--NemoChonk-Nano-95B-A7B-Preview-GGUF/snapshots/25d0e9572ce7fec24a70273d1b1e745f5f052290";

  gufoPackage = inputs.gufo.packages.x86_64-linux.default;
  gufo = lib.getExe gufoPackage;
  llamaServer = "${pkgs.llama-cpp-rocm}/bin/llama-server";
  commonArgs = ''
    --host 127.0.0.1 --port ''${PORT}
    --device ROCm0 --n-gpu-layers all
    --flash-attn on
    --cache-type-k q8_0 --cache-type-v q8_0
    --parallel 1
    --batch-size 2048 --ubatch-size 512
    --threads 16 --threads-batch 16
    --load-mode dio
    --fit off --jinja --metrics
  '';
  qwenYarnArgs = "--rope-scaling yarn --rope-scale 4 --yarn-orig-ctx 262144";

  unloadLemonadeModels = pkgs.writeShellScript "unload-lemonade-models" ''
    attempts=0
    until ${pkgs.lemonade}/bin/lemonade status >/dev/null 2>&1; do
      attempts=$((attempts + 1))
      if [ "$attempts" -ge 60 ]; then
        echo "lemond did not become ready within 60 seconds" >&2
        exit 1
      fi
      ${pkgs.coreutils}/bin/sleep 1
    done

    exec ${pkgs.lemonade}/bin/lemonade unload
  '';

  models = {
    "Qwen3.6-35B-A3B-MTP-GGUF" = {
      cmd = ''
        ${llamaServer}
        ${commonArgs}
        --ctx-size 262144
        ${qwenYarnArgs}
        --model ${qwen36Dir}/Qwen3.6-35B-A3B-UD-Q4_K_XL.gguf
        --mmproj ${qwen36Dir}/mmproj-F16.gguf
        --alias Qwen3.6-35B-A3B-MTP-GGUF
        --spec-type draft-mtp --spec-draft-n-max 2
      '';
      capabilities = {
        "in" = [ "text" "image" ];
        out = [ "text" ];
        tools = true;
        context = 1010000;
      };
    };

    # DavidAU's TURBO fine-tune of Qwen3.8 27B (Heretic-uncensored, coder
    # tuned, shorter thinking). Q4_K_M because the card warns tool calling
    # degrades below it. Native 262k context, no YaRN. The card recommends 2
    # MTP draft tokens and temp <= 1 (higher temps hurt MTP acceptance);
    # sampler defaults are its thinking-mode coding preset.
    "Qwen3.8-27B-TURBO-Fable-Cold-Fusion-MTP-GGUF" = {
      cmd = ''
        ${llamaServer}
        ${commonArgs}
        --ctx-size 262144
        --model ${qwen38TurboDir}/Qwen3.8-27B-TurboFCFusion-735-882-Here-Uncen-NEO-CODER-MAX-MTP-Q4_K_M.gguf
        --mmproj ${qwen38TurboDir}/mmproj-F16.gguf
        --alias Qwen3.8-27B-TURBO-Fable-Cold-Fusion-MTP-GGUF
        --spec-type draft-mtp --spec-draft-n-max 2
        --temp 0.6 --top-p 0.95 --top-k 20 --min-p 0.0
      '';
      capabilities = {
        "in" = [ "text" "image" ];
        out = [ "text" ];
        tools = true;
        context = 262144;
      };
    };

    "gufo/Qwen3.8-Flash-Next-MTP" = {
      checkEndpoint = "/ready";
      cmd = ''
        ${gufo} serve
        --host 127.0.0.1 --port ''${PORT} --sessions 1
        llm
        --model ${qwen38FlashNextDir}/UD-Q4_K_XL/Qwen3.8-Flash-Next-UD-Q4_K_XL-00001-of-00004.gguf
        --mmproj ${qwen38FlashNextDir}/mmproj-BF16.gguf
        --served-model-name gufo/Qwen3.8-Flash-Next-MTP
        --context 131072
        --speculative mtp
        --mtp-model ${qwen38FlashNextDir}/MTP/mtp-Qwen3.8-Flash-Next-shared-Q8_0.gguf
      '';
      capabilities = {
        "in" = [ "text" "image" ];
        out = [ "text" ];
        tools = true;
        context = 131072;
      };
    };

    # Qwen4 35B-A3B: 40-layer MoE (256 experts, 8 routed), the qwen4exp
    # architecture Flash-Next uses. Built into Gufo since its December 7 2026
    # merge — the flake-pinned rev already has it, so no input bump. DFlash2 is
    # the guide's prescribed drafter (135 against 125 tok/s for one user on
    # short answers; MTP is ~15% faster only on 30k-token summarising), and
    # this drafter's Q4_K_M comes from gufo-org, not a third party as
    # Flash-Next's does. Native 1,048,576-token context is mapped on demand:
    # 10 full-attention layers (full_attention_interval 4 over 40) x 2 KV heads
    # x 256 head width is about 20 KiB/token, so a full context is ~20 GiB of
    # KV. Sampler and thinking stay at Gufo's defaults (thinking on, `high`
    # effort), as on Flash-Next. --max-request-bytes is serve-level:
    # the 8 MiB default would 413 Open WebUI's base64 image attachments.
    "gufo/Qwen4-35B-A3B-DFlash2" = {
      checkEndpoint = "/ready";
      cmd = ''
        ${gufo} serve
        --host 127.0.0.1 --port ''${PORT} --sessions 1
        --max-request-bytes 268435456
        llm
        --model ${qwen4Dir}/UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf
        --mmproj ${qwen4Dir}/mmproj-BF16.gguf
        --speculative dflash2
        --dflash-model ${qwen4DFlashDir}/Qwen4-35B-A3B-DFlash2-Q4_K_M.gguf
        --served-model-name gufo/Qwen4-35B-A3B-DFlash2
        --context 1048576
      '';
      capabilities = {
        "in" = [ "text" "image" ];
        out = [ "text" ];
        tools = true;
        context = 1048576;
      };
    };

    # Same model with 3 sessions for parallel/agent work: gufo batches them
    # (execution_plan batched-w2/w3). Measured at 512-token completions, 1/2/3
    # concurrent: ~85 / ~125 / ~156 tok/s aggregate, against the
    # single-session entry's ~86 / ~88 / ~91 (which queues) and the libstrix
    # vLLM route's ~60 / ~88 / ~104 (removed for losing at every concurrency).
    # Context is capped at 524288 per session: KV is mapped on
    # demand at ~20 KiB/token, so all three sessions full is ~30 GiB on top of
    # the ~37.6 GiB measured resident (~72 GiB with the embedder, inside the
    # 87 GiB budget). 3 x 1M would be ~98 GiB and OOM mid-request. Stress
    # test, three ~508K-token prompts at once: peak 59.4 GiB GTT, no errors.
    "gufo/Qwen4-35B-A3B-DFlash2-x3" = {
      checkEndpoint = "/ready";
      cmd = ''
        ${gufo} serve
        --host 127.0.0.1 --port ''${PORT} --sessions 3
        --max-request-bytes 268435456
        llm
        --model ${qwen4Dir}/UD-Q4_K_XL/Qwen4-35B-A3B-UD-Q4_K_XL-00001-of-00002.gguf
        --mmproj ${qwen4Dir}/mmproj-BF16.gguf
        --speculative dflash2
        --dflash-model ${qwen4DFlashDir}/Qwen4-35B-A3B-DFlash2-Q4_K_M.gguf
        --served-model-name gufo/Qwen4-35B-A3B-DFlash2-x3
        --context 524288
      '';
      capabilities = {
        "in" = [ "text" "image" ];
        out = [ "text" ];
        tools = true;
        context = 524288;
      };
    };

    # Mistral 5 Nano (NemoChonk-Nano-95B-A7B): 95.2B-total / 6.7B-active MoE
    # with a GDP linear-attention hybrid and MXFP4 routed experts. Native in
    # gufo since v0.44.0 (the nemochonk_nano extension), running Unsloth's
    # UD-Q4_K_XL GGUF as-is: gufo is given shard 1 and discovers shard 2. The
    # model's own MTP layer is the drafter (~62 against ~36 tok/s single-user
    # on Strix Halo). KV and indexer rows are demand-mapped and the sparse
    # indexer keeps the top 2,048 keys per query, so the native 1M context
    # adds little beyond the ~56 GiB of weights (46.1 + 3.6 GiB shards, 3.3
    # GiB MTP, 3.1 GiB projector). Thinking is the model's own decision
    # (reasoning_effort low/high/max, default high); the sampler stays at
    # gufo's default, the checkpoint's generation_config. --max-request-bytes
    # is serve-level: the 8 MiB default would 413 Open WebUI's base64 image
    # attachments.
    "gufo/NemoChonk-Nano-95B-MTP" = {
      checkEndpoint = "/ready";
      cmd = ''
        ${gufo} serve
        --host 127.0.0.1 --port ''${PORT} --sessions 1
        --max-request-bytes 268435456
        llm
        --model ${nemochonkDir}/UD-Q4_K_XL/NemoChonk-Nano-95B-A7B-Preview-UD-Q4_K_XL-00001-of-00002.gguf
        --mmproj ${nemochonkDir}/mmproj-BF16.gguf
        --speculative mtp
        --mtp-model ${nemochonkDir}/mtp-NemoChonk-Nano-95B-A7B-Preview-Q8_0.gguf
        --served-model-name gufo/NemoChonk-Nano-95B-MTP
        --context 1048576
      '';
      capabilities = {
        "in" = [ "text" "image" ];
        out = [ "text" ];
        tools = true;
        context = 1048576;
      };
    };

    "gufo/DeepSeek-V4-Flash-DSpark" = {
      checkEndpoint = "/ready";
      cmd = ''
        ${gufo} serve
        --host 127.0.0.1 --port ''${PORT} --sessions 1
        llm
        --model ${deepseekV4Dir}/DeepSeek-V4-Flash-IQ2XXS-w2Q2K-AProjQ8-SExpQ8-OutQ8-chat-v2-imatrix-0731.gguf
        --served-model-name gufo/DeepSeek-V4-Flash-DSpark
        --context 262144
        --speculative dspark
        --dspark-model ${deepseekV4DSparkDir}/DeepSeek-V4-Flash-DSpark-support-0731.gguf
      '';
      capabilities = {
        "in" = [ "text" ];
        out = [ "text" ];
        tools = true;
        context = 262144;
      };
    };

    "gufo/Qwen3-ASR-1.7B" = {
      checkEndpoint = "/ready";
      cmd = ''
        ${gufo} serve
        --host 127.0.0.1 --port ''${PORT}
        --max-request-bytes 268435456
        asr
        --model ${qwen3AsrDir}
        --context 1024
        --served-model-name gufo/Qwen3-ASR-1.7B
      '';
      capabilities = {
        "in" = [ "audio" ];
        out = [ "text" ];
        context = 1024;
      };
    };

    "gufo/Qwen3-TTS-12Hz-1.7B-Base" = {
      checkEndpoint = "/ready";
      cmd = ''
        ${gufo} serve
        --host 127.0.0.1 --port ''${PORT}
        --max-request-bytes 268435456
        tts
        --model ${qwen3TtsBaseDir}
        --context 4096
        --served-model-name gufo/Qwen3-TTS-12Hz-1.7B-Base
      '';
      capabilities = {
        "in" = [ "text" "audio" ];
        out = [ "audio" ];
        context = 4096;
      };
    };

    "gufo/Qwen3-TTS-12Hz-1.7B-CustomVoice" = {
      checkEndpoint = "/ready";
      cmd = ''
        ${gufo} serve
        --host 127.0.0.1 --port ''${PORT}
        tts
        --model ${qwen3TtsCustomVoiceDir}
        --context 4096
        --served-model-name gufo/Qwen3-TTS-12Hz-1.7B-CustomVoice
      '';
      capabilities = {
        "in" = [ "text" ];
        out = [ "audio" ];
        context = 4096;
      };
    };

    "gufo/Qwen3-TTS-12Hz-1.7B-VoiceDesign" = {
      checkEndpoint = "/ready";
      cmd = ''
        ${gufo} serve
        --host 127.0.0.1 --port ''${PORT}
        tts
        --model ${qwen3TtsVoiceDesignDir}
        --context 4096
        --served-model-name gufo/Qwen3-TTS-12Hz-1.7B-VoiceDesign
      '';
      capabilities = {
        "in" = [ "text" ];
        out = [ "audio" ];
        context = 4096;
      };
    };

    "gufo/Qwen-Image-2.1" = {
      checkEndpoint = "/ready";
      cmd = ''
        ${gufo} serve
        --host 127.0.0.1 --port ''${PORT}
        --max-request-bytes 268435456
        image
        --model ${qwenImage21Dir}
        --served-model-name gufo/Qwen-Image-2.1
      '';
      capabilities = {
        "in" = [ "text" "image" ];
        out = [ "image" ];
        context = 16384;
      };
    };

    # llama-swap does not have a native OpenAI video route yet. Keep this
    # ID slash-free so /upstream/minimax-h3/v1/videos can select it.
    "minimax-h3" = {
      checkEndpoint = "/ready";
      cmd = ''
        ${gufo} serve
        --host 127.0.0.1 --port ''${PORT} --sessions 1
        video
        --model ${minimaxH3Dir}
        --root /var/lib/llama-swap/gufo-h3-jobs
        --ttl 3600
      '';
      # llama-swap v249 cannot express "video" in capabilities.out yet.
      metadata = {
        input_modalities = [ "text" ];
        output_modalities = [ "video" ];
        context = 4096;
      };
    };

    # Open WebUI's RAG embedder. Not commonArgs: those chat flags (--parallel
    # 1, 512-token ubatch, q8 KV) would truncate or serialize batched
    # embedding requests. Non-causal pooling needs each input to fit in one
    # ubatch, so ubatch equals the per-slot context (32768 / 4).
    "Qwen3-Embedding-4B-GGUF" = {
      cmd = ''
        ${llamaServer}
        --host 127.0.0.1 --port ''${PORT}
        --device ROCm0 --n-gpu-layers all
        --flash-attn on
        --embedding --pooling last
        --ctx-size 32768 --parallel 4
        --batch-size 8192 --ubatch-size 8192
        --threads 16 --threads-batch 16
        --model ${qwen3EmbeddingDir}/Qwen3-Embedding-4B-Q8_0.gguf
        --alias Qwen3-Embedding-4B-GGUF
        --metrics
      '';
      # llama-swap v249 cannot express "embedding" in capabilities.out yet.
      metadata = {
        input_modalities = [ "text" ];
        output_modalities = [ "embedding" ];
        context = 8192;
        dimensions = 2560;
      };
    };

  };

  # Models whose server answers GET /metrics in llama.cpp's Prometheus format:
  # llama-server started with --metrics, and gufo's `llm` mode. Gufo's
  # asr/tts/image/video modes don't, so they aren't scraped.
  metricsModels = lib.attrNames (lib.filterAttrs (_: m:
    let args = lib.splitString "\n" m.cmd;
    in lib.hasInfix "--metrics" m.cmd || lib.elem "llm" args
  ) models);

  llamaSwapConfig = (pkgs.formats.yaml { }).generate "llama-swap.yaml" {
    # Direct I/O plus million-token KV allocation can take several minutes.
    healthCheckTimeout = 1800;
    logLevel = "info";
    logToStdout = "both";
    sendLoadingState = true;

    inherit models;

    # Prometheus scrapes /upstream/<model>/metrics (./monitoring.nix). Without
    # this, each scrape of an unloaded model would swap it in; a matching path
    # now gets a 409 instead. Setting the list replaces llama-swap's default,
    # so its static-asset pattern is restated first.
    upstream.ignorePaths = [
      ''.*\.(js|json|css|png|gif|jpg|jpeg|ico|txt)$''
      "^/metrics$"
    ];

    routing.router = {
      use = "matrix";
      settings.matrix = {
        vars = {
          uf = "gufo/Qwen3.8-Flash-Next-MTP";
          ud = "gufo/DeepSeek-V4-Flash-DSpark";
          u4 = "gufo/Qwen4-35B-A3B-DFlash2";
          u4x3 = "gufo/Qwen4-35B-A3B-DFlash2-x3";
          nk = "gufo/NemoChonk-Nano-95B-MTP";
          ua = "gufo/Qwen3-ASR-1.7B";
          utb = "gufo/Qwen3-TTS-12Hz-1.7B-Base";
          utc = "gufo/Qwen3-TTS-12Hz-1.7B-CustomVoice";
          utv = "gufo/Qwen3-TTS-12Hz-1.7B-VoiceDesign";
          ui = "gufo/Qwen-Image-2.1";
          uv = "minimax-h3";
          q36 = "Qwen3.6-35B-A3B-MTP-GGUF";
          qt = "Qwen3.8-27B-TURBO-Fable-Cold-Fusion-MTP-GGUF";
          e = "Qwen3-Embedding-4B-GGUF";
        };
        # The embedder (~4.3 GiB Q8 weights plus a small KV cache) may stay
        # resident beside every set except DeepSeek, Flash-Next and H3, the
        # largest footprints, which still run alone. Flash-Next (~107 GB of
        # weights + MTP) left only ~2-3 GiB of host RAM with the embedder
        # beside it and pushed Open WebUI and llama-swap into swap; its context
        # is also capped at 131072 to shrink the KV cache. Subset semantics
        # keep "& e" optional: it is never preloaded. The Qwen3.6 + Qwen Image
        # pairing in docs/halo-dual-model-memory.md is estimated from the
        # historical Gemma measurement and awaits re-measurement.
        evict_costs.e = 1;
        sets = {
          "gufo-flash-next" = "uf";
          "gufo-deepseek" = "ud";
          # ~35 GiB of files (33.75 GiB Q4 target shards + 0.84 GiB BF16
          # projector + 0.22 GiB drafter): the embedder fits beside it inside
          # the 87 GiB pair budget, leaving room for on-demand KV.
          "gufo-qwen4" = "u4 & e";
          # Same files as gufo-qwen4 plus up to ~30 GiB of on-demand KV
          # (3 x 512K): ~72 GiB worst case with the embedder.
          "gufo-qwen4-x3" = "u4x3 & e";
          # ~56 GiB of weights (46.1 + 3.6 GiB Q4 shards, 3.3 GiB MTP sidecar,
          # 3.1 GiB projector) plus demand-mapped KV and indexer rows: the
          # embedder fits beside it inside the 87 GiB pair budget.
          "gufo-nemochonk" = "nk & e";
          "gufo-asr" = "ua & e";
          "gufo-tts-base" = "utb & e";
          "gufo-tts-custom-voice" = "utc & e";
          "gufo-tts-voice-design" = "utv & e";
          # Qwen3.6 (~27.1 GiB measured GTT alone) beside Qwen Image (~32.04
          # GiB incremental peak, docs/halo-dual-model-memory.md): ~59 GiB
          # estimated, inside the 87 GiB pair budget with the embedder.
          # Mirrors the validated Gemma + Qwen Image design; awaits
          # re-measurement.
          "gufo-image-qwen36" = "ui & q36 & e";
          "gufo-video" = "uv";
          "gguf-pairs" = "(q36 & qt) & e";
        };
      };
    };
  };
in
{
  # Shared with ./monitoring.nix so its scrape list follows the model list.
  _module.args.llamaSwapMetricsModels = metricsModels;

  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.kernelParams = [ "amdgpu.gttsize=117760" ];

  hardware.amd-npu = {
    enable = true;
    enableNPU = true;
    enableFastFlowLM = true;
    enableLemonade = true;
    enableROCm = true;
    gpuTarget = "gfx1151";

    lemonade = {
      user = "mani";
      # Keep Lemonade reachable directly for NPU/TTS diagnostics and recovery.
      host = "0.0.0.0";
      # Lemonade 403s browser requests from non-loopback origins unless they
      # are listed: the Caddy name (./caddy.nix) and the direct LAN port.
      allowedOrigins = [
        "https://lemonade.halo.tismani.com"
        "http://10.1.3.246:13305"
      ];
      models = [
        "Qwen3.6-35B-A3B-MTP-GGUF"
      ];
      settings = {
        ctx_size = 262144;
        max_loaded_models = 1;
        llamacpp.args = "--flash-attn on -ngl 999 --no-mmap -np 1 -b 2048 -ub 512";
      };
    };

    gpuMemory = {
      ttmSizeGiB = 112;
      pagePoolSizeGiB = 112;
    };
  };

  systemd.services.llama-swap = {
    description = "On-demand llama.cpp gateway";
    wantedBy = [ "multi-user.target" ];
    wants = [ "lemond.service" ];
    after = [ "network.target" "lemond.service" ];
    serviceConfig = {
      Type = "simple";
      User = "mani";
      Group = "users";
      SupplementaryGroups = [ "video" "render" ];
      ExecStartPre = unloadLemonadeModels;
      ExecStart = "${lib.getExe pkgs.llama-swap} --config ${llamaSwapConfig} --listen 0.0.0.0:9292";
      Restart = "on-failure";
      RestartSec = 5;
      LimitMEMLOCK = "infinity";
      # Gufo needs a writable runtime directory even when this system service
      # starts before mani has a login session.
      RuntimeDirectory = "llama-swap";
      RuntimeDirectoryMode = "0700";
      StateDirectory = "llama-swap";
    };
    environment = {
      HSA_ENABLE_SDMA = "0";
      HIP_VISIBLE_DEVICES = "0";
      XDG_RUNTIME_DIR = "/run/llama-swap";
    };
  };

  networking.firewall.allowedTCPPorts = [ 9292 13305 ];

  environment.systemPackages = with pkgs; [
    amdgpu_top
    vulkan-tools
    lmstudio
    llama-swap
    gufoPackage
  ];
}
