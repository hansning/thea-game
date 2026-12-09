#!/usr/bin/env python3
"""Focused tests for tools/local_art.py request construction."""

import base64
import contextlib
import io
import os
import sys
import tempfile
import unittest
from unittest.mock import patch

import local_art


class DrawThingsPayloadTests(unittest.TestCase):
    def test_each_kind_sends_its_model_and_lora_weights(self):
        ghibli_kinds = ("character", "animal", "building", "plant", "crop", "tree", "prop")
        texture_kinds = ("ground", "tile", "background")
        for kind in ghibli_kinds:
            with self.subTest(kind=kind):
                payload = local_art.build_drawthings_payload(
                    "subject", "negative", 1, 20, 1, kind
                )
                self.assertEqual(payload["model"], local_art.MODEL_FILE)
                self.assertEqual((payload["width"], payload["height"]), (1024, 1024))
                self.assertEqual(payload["steps"], 25)
                self.assertEqual(payload["guidance_scale"], 5.8)
                self.assertEqual(payload["clip_skip"], 2)
                self.assertEqual(payload["sampler"], "DPM++ 2M AYS")
                self.assertEqual(
                    payload["loras"],
                    [
                        {
                            "mode": "all",
                            "file": local_art.GHIBLI_LORA,
                            "weight": {"character": 0.75, "animal": 0.55}.get(kind, 0.6),
                        },
                        {
                            "mode": "all",
                            "file": local_art.UKIYO_E_LORA,
                            "weight": {"animal": 0.29, "character": 0.25}.get(kind, 0.3),
                        },
                    ],
                )
        for kind in texture_kinds:
            with self.subTest(kind=kind):
                payload = local_art.build_drawthings_payload(
                    "subject", "negative", 1, 20, 1, kind
                )
                self.assertEqual(
                    payload["loras"],
                    [
                        {"mode": "all", "file": local_art.GHIBLI_LORA, "weight": 0.2},
                        {"mode": "all", "file": local_art.UKIYO_E_LORA, "weight": 0.7},
                    ],
                )

    def test_generate_sends_presets_to_drawthings_for_every_kind(self):
        image_bytes = io.BytesIO()
        from PIL import Image
        Image.new("RGB", (64, 64), "white").save(image_bytes, format="PNG")
        encoded_image = base64.b64encode(image_bytes.getvalue()).decode("ascii")
        kinds = (
            "character", "animal", "building", "plant",
            "ground", "tile", "background",
        )
        for kind in kinds:
            with self.subTest(kind=kind):
                with patch.object(
                    local_art, "post_json", return_value={"images": [encoded_image]}
                ) as request:
                    local_art.drawthings_generate(
                        7860, "subject", "negative", 1, 1, 1, kind
                    )
                payload = request.call_args.args[1]
                self.assertEqual((payload["width"], payload["height"]), (1024, 1024))
                self.assertEqual(payload["steps"], 25)
                self.assertEqual(payload["model"], local_art.MODEL_FILE)
                self.assertEqual(
                    payload["loras"],
                    [
                        {"mode": "all", **lora}
                        for lora in local_art.STYLE_PRESETS[kind]["loras"]
                    ],
                )

    def test_wide_requests_use_the_full_wide_size(self):
        payload = local_art.build_drawthings_payload(
            "landscape", "negative", 1, 25, 1, "background", wide=True
        )
        self.assertEqual((payload["width"], payload["height"]), (1152, 896))
        self.assertEqual(payload["steps"], 25)

    def test_img2img_sends_start_image_strength_and_lora_override(self):
        image_bytes = io.BytesIO()
        from PIL import Image
        Image.new("RGB", (64, 64), "white").save(image_bytes, format="PNG")
        encoded = base64.b64encode(image_bytes.getvalue()).decode("ascii")
        override = [{"file": "one-off.ckpt", "weight": 0.4}]

        with patch.object(local_art, "post_json", return_value={"images": []}) as request:
            with self.assertRaises(RuntimeError):
                local_art.drawthings_generate(
                    7860, "subject", "negative", 1, 20, 1, "animal",
                    [encoded], 0.35, override,
                )

        self.assertTrue(request.call_args.args[0].endswith("/sdapi/v1/img2img"))
        payload = request.call_args.args[1]
        self.assertEqual((payload["width"], payload["height"]), (1024, 1024))
        self.assertEqual(payload["steps"], 25)
        self.assertEqual(payload["init_images"], [encoded])
        self.assertEqual(payload["strength"], 0.35)
        self.assertEqual(payload["loras"], [{"mode": "all", **override[0]}])
        self.assertEqual(payload["model"], local_art.MODEL_FILE)
        self.assertFalse(payload["zero_negative_prompt"])

    def test_init_image_can_be_resized_before_encoding(self):
        from PIL import Image
        import tempfile

        with tempfile.NamedTemporaryFile(suffix=".png") as source:
            Image.new("RGB", (32, 24), "white").save(source.name)
            encoded, width, height = local_art.encode_init_image(source.name, (1024, 1024))
        self.assertEqual((width, height), (1024, 1024))
        with Image.open(io.BytesIO(base64.b64decode(encoded))) as image:
            self.assertEqual(image.size, (1024, 1024))

    def test_repaint_output_is_saved_without_resizing(self):
        from PIL import Image
        import tempfile

        image_bytes = io.BytesIO()
        Image.new("RGB", (1024, 1024), "white").save(image_bytes, format="PNG")
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "full_size.png")
            local_art.save_full_size_png(path, image_bytes.getvalue())
            with Image.open(path) as output:
                self.assertEqual(output.size, (1024, 1024))

    def test_raccoon_prompt_includes_distinguishing_features(self):
        prompt = local_art.make_prompt(
            "raccoon", {"prompt": "clear silhouette"}, {"style": "painted", "background": ""},
            "animal",
        )
        for detail in ("raccoon", "black eye mask", "ringed striped tail", "grey fur"):
            self.assertIn(detail, prompt)

    def test_cli_repaint_ignores_sprite_size_and_saves_full_size_output(self):
        from PIL import Image

        with tempfile.TemporaryDirectory() as folder:
            source_path = os.path.join(folder, "raccoon.png")
            Image.new("RGB", (48, 24), "white").save(source_path)
            response_image = io.BytesIO()
            Image.new("RGB", (1024, 1024), "white").save(response_image, format="PNG")
            encoded_response = base64.b64encode(response_image.getvalue()).decode("ascii")
            with patch.object(local_art, "RAW_DIR", folder), patch.object(
                local_art, "post_json", return_value={"images": [encoded_response]}
            ) as request, patch.object(
                sys, "argv",
                ["local_art.py", "--init", source_path, "--kind", "animal", "--size", "64x64"],
            ), contextlib.redirect_stdout(io.StringIO()):
                local_art.main()

            payload = request.call_args.args[1]
            self.assertEqual((payload["width"], payload["height"]), (1024, 1024))
            self.assertEqual(payload["steps"], 25)
            init_data = io.BytesIO(local_art.base64_decode(payload["init_images"][0]))
            with Image.open(init_data) as image:
                self.assertEqual(image.size, (1024, 1024))
            output_path = os.path.join(folder, "animal", "raccoon.png")
            with Image.open(output_path) as image:
                self.assertEqual(image.size, (1024, 1024))

    def test_batch_finds_png_and_webp_recursively(self):
        import os
        import tempfile

        with tempfile.TemporaryDirectory() as folder:
            os.makedirs(os.path.join(folder, "nested"))
            for path in ("a.PNG", "nested/b.webp", "ignore.jpg"):
                with open(os.path.join(folder, path), "wb") as image:
                    image.write(b"test")
            found = local_art.batch_images(folder)
            self.assertEqual(
                [os.path.relpath(path, folder) for path in found],
                ["a.PNG", os.path.join("nested", "b.webp")],
            )

    def test_lora_override_parses_file_and_weight(self):
        self.assertEqual(
            local_art.parse_lora_override("custom file.ckpt=0.45"),
            {"file": "custom file.ckpt", "weight": 0.45},
        )


if __name__ == "__main__":
    unittest.main()
