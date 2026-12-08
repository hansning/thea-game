#!/usr/bin/env python3
"""Focused tests for tools/local_art.py request construction."""

import base64
import io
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
                    "subject", "negative", 512, 512, 1, 20, 1, kind
                )
                self.assertEqual(payload["model"], local_art.MODEL_FILE)
                self.assertEqual(
                    payload["loras"],
                    [
                        {"mode": "all", "file": local_art.GHIBLI_LORA, "weight": 0.6},
                        {
                            "mode": "all",
                            "file": local_art.UKIYO_E_LORA,
                            "weight": 0.29 if kind == "animal" else 0.3,
                        },
                    ],
                )
        for kind in texture_kinds:
            with self.subTest(kind=kind):
                payload = local_art.build_drawthings_payload(
                    "subject", "negative", 512, 512, 1, 20, 1, kind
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
                        7860, "subject", "negative", 64, 64, 1, 20, 1, kind
                    )
                payload = request.call_args.args[1]
                self.assertEqual(payload["model"], local_art.MODEL_FILE)
                self.assertEqual(
                    payload["loras"],
                    [
                        {"mode": "all", **lora}
                        for lora in local_art.STYLE_PRESETS[kind]["loras"]
                    ],
                )

    def test_img2img_sends_start_image_strength_and_lora_override(self):
        image_bytes = io.BytesIO()
        from PIL import Image
        Image.new("RGB", (64, 64), "white").save(image_bytes, format="PNG")
        encoded = base64.b64encode(image_bytes.getvalue()).decode("ascii")
        override = [{"file": "one-off.ckpt", "weight": 0.4}]

        with patch.object(local_art, "post_json", return_value={"images": []}) as request:
            with self.assertRaises(RuntimeError):
                local_art.drawthings_generate(
                    7860, "subject", "negative", 64, 64, 1, 20, 1, "animal",
                    [encoded], 0.35, override,
                )

        self.assertTrue(request.call_args.args[0].endswith("/sdapi/v1/img2img"))
        payload = request.call_args.args[1]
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
            encoded, width, height = local_art.encode_init_image(source.name, (128, 96))
        self.assertEqual((width, height), (128, 96))
        with Image.open(io.BytesIO(base64.b64decode(encoded))) as image:
            self.assertEqual(image.size, (128, 96))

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
