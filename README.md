Quran recitation models for the optional offline recitation check (تسميع) in Aljoodi.

Files (whisper.cpp ggml format, 8-bit):
- ggml-tarteel-tiny-ar-quran-q8_0.bin — 43,537,433 bytes — sha256 a462608089cfd8f42bd2c328ecb8f61058c1ad43d18eacff4d659a2df260e1fb
- ggml-tarteel-base-ar-quran-q8_0.bin — 81,768,585 bytes — sha256 5b0ebb9d2df64a0b2326c21d2f4a9ffbee4390302f50f474a5811eff7b018f7a

Source: "whisper-tiny-ar-quran" and "whisper-base-ar-quran" by Tarteel AI (https://huggingface.co/tarteel-ai), licensed under the Apache License 2.0 (https://www.apache.org/licenses/LICENSE-2.0). Based on OpenAI Whisper (MIT).
Changes: converted to whisper.cpp (ggml) format and quantized to 8-bit (q8_0). Tarteel AI does not endorse this app. No warranty.

Tajweed check files (optional «صحّح تجويدي» in the Tarteel section):
- tajweed-v2-int8.onnx — 23,173,931 bytes — sha256 79cca1a2fc7ef81e325a3071a5f26cfec69203ef2c63177549065cdc1022c373
- tajweed_hafs.jsonl.gz — 1,547,230 bytes — sha256 c4fb58054306ec56f859dc767649f4785531d244cb9617b4a7f116b191d59e53

Source: "Tajweed v2" by HisnLabs (https://huggingface.co/HisnLabs/tajweed-v2, ONNX int8), licensed under the Apache License 2.0 (LICENSE-APACHE-2.0.txt). The model file is unchanged.
tajweed_hafs.jsonl.gz: the expected phonetic script, word spans and rule units of every ayah (Hafs), generated with the model's own rule engine (imam.expected, Apache-2.0) and the quran-transcript phonetizer (MIT). One line per surah, first line metadata.
HisnLabs does not endorse this app. No warranty.
