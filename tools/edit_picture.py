#!/usr/bin/env python3
"""Edit a painted picture from a plain-English instruction, on Hans's Mac, free.

  ~/comfy-env/bin/python tools/edit_picture.py IN.png OUT.png 768x768 "Make it winter..." [seed]

Uses Qwen-Image-Edit-2511 through the ComfyUI install in ~/ComfyUI. Each stage
(read, paint, save) runs as its own process, so only one model is in memory at a
time, and the GPU cache is capped: without both, a 16 GB Mac swaps to disk and
slows to 20+ minutes a picture. Sizes must be multiples of 16. Keep width x height
at or below about 768x768. Close other big apps, and don't run Ollama or
draw_batch.py at the same time.
"""
import asyncio, os, subprocess, sys, tempfile, time

UNET = "qwen-image-edit-2511-Q3_K_S.gguf"
CLIP = "Qwen2.5-VL-7B-Instruct-Q4_K_S.gguf"
VAE = "qwen_image_vae.safetensors"
LORA = "Qwen-Image-Edit-2511-Lightning-4steps-V1.0-bf16.safetensors"
COMFY = os.path.expanduser("~/ComfyUI")


def stage(which, tmp, src, out, size, prompt, seed):
    W, H = map(int, size.split("x"))
    os.chdir(COMFY)
    sys.path.insert(0, COMFY)
    sys.argv = sys.argv[:1]
    import numpy as np, torch
    from PIL import Image
    import nodes, node_helpers
    asyncio.run(nodes.load_custom_node(COMFY + "/custom_nodes/ComfyUI-GGUF"))
    torch.set_grad_enabled(False)
    cond, latent = tmp + "/cond.pt", tmp + "/latent.pt"
    vae = lambda: nodes.VAELoader().load_vae(VAE)[0]
    if which == "read":
        im = Image.open(src).convert("RGBA")
        bg = Image.new("RGBA", (W, H), "white")
        s = min(W / im.width, H / im.height)
        im = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
        bg.alpha_composite(im, ((W - im.width) // 2, (H - im.height) // 2))
        x = torch.from_numpy(np.array(bg.convert("RGB")).astype(np.float32) / 255)[None]
        ref = vae().encode(x).cpu()
        from comfy_extras.nodes_qwen import TextEncodeQwenImageEditPlus
        clip = nodes.NODE_CLASS_MAPPINGS["CLIPLoaderGGUF"]().load_clip(CLIP, "qwen_image")[0]
        c = TextEncodeQwenImageEditPlus.execute(clip, prompt, None, x).result[0]
        torch.save(node_helpers.conditioning_set_values(c, {
            "reference_latents": [ref], "reference_latents_method": "index_timestep_zero"}), cond)
    elif which == "paint":
        c = torch.load(cond, weights_only=False)
        m = nodes.NODE_CLASS_MAPPINGS["UnetLoaderGGUF"]().load_unet(UNET)[0]
        m = nodes.LoraLoaderModelOnly().load_lora_model_only(m, LORA, 1.0)[0]
        from comfy_extras.nodes_model_advanced import ModelSamplingAuraFlow
        m = ModelSamplingAuraFlow().patch_aura(m, 3.1)[0]
        neg = nodes.ConditioningZeroOut().zero_out(c)[0]
        blank = {"samples": torch.zeros([1, 16, H // 8, W // 8])}
        o = nodes.KSampler().sample(m, int(seed), 4, 1.0, "euler", "simple", c, neg, blank, 1.0)[0]
        torch.save(o["samples"].cpu(), latent)
    else:
        y = vae().decode(torch.load(latent))
        y = y.reshape(-1, *y.shape[-3:])[0].cpu().float().clamp(0, 1).numpy()
        Image.fromarray((y * 255).round().astype(np.uint8)).save(out)


if __name__ == "__main__":
    if sys.argv[1:2] == ["--stage"]:
        stage(*sys.argv[2:])
        sys.exit()
    if len(sys.argv) < 5:
        sys.exit(__doc__)
    src, out, size, prompt = sys.argv[1:5]
    seed = sys.argv[5] if len(sys.argv) > 5 else "7"
    env = dict(os.environ, PYTORCH_MPS_LOW_WATERMARK_RATIO="0.82", PYTORCH_MPS_HIGH_WATERMARK_RATIO="1.1")
    t = time.time()
    with tempfile.TemporaryDirectory() as tmp:
        for s in ("read", "paint", "save"):
            subprocess.run(["caffeinate", "-dimsu", sys.executable, os.path.abspath(__file__), "--stage", s, tmp,
                            os.path.abspath(src), os.path.abspath(out), size, prompt, seed], env=env, check=True)
    print("saved %s in %.0f s" % (out, time.time() - t))
