---
name: video-gen
description_zh: "生成视频、产品视频、A+视频、视频。"
description_en: "Use to make a short AI product video from product images: an A+ video, a listing or lifestyle clip, a texture…"
author: SellerSheet AI
version: 0.25.0
metadata: {apis: [video_gen], pattern: Gate}
description: >-
  Use to make a short AI product video from product images: an A+ video, a listing or lifestyle clip, a texture or function shot. Picks a video option, writes the prompt the model expects, generates, polls and downloads; spend is gated. Uploading it to A+: aplus-content. 中文：生成视频、产品视频、A+视频、视频。
---

# video-gen — product videos

Make short product videos with `list_video_options` → `generate_video` → `check_video_job`. Preflight first:
[`sellersheet-shared`](../sellersheet-shared/SKILL.md) (`get_user_context`, store ref `<store>-<CC>` verbatim).
Product images and first frames come from [`image-gen`](../image-gen/SKILL.md); a finished video goes into A+ through
[`aplus-content`](../aplus-content/SKILL.md).

## 0. Rules

- **Spend is gated.** A video is charged when the video service accepts the job (a refused request costs nothing, a
  failed one is refunded). Show the plan (option, shots, seconds, resolution, the price `list_video_options` gives)
  and wait for the seller's approve, unless their own words already asked for exactly this.
- **Never resubmit a `processing` job**: a resubmit is a new, charged video. Re-run only on `error`.
- **The product stays the seller's product.** Start from the seller's real photo, or an image-gen image the seller
  approved, and say "keep the product exactly as in the frame". Never show a feature, colour or size it does not have.
- **No price, promotion, review quotes, competitor names or comparisons**, and no claim the listing does not make.
- **Download before `expires_at`.** The video is kept 24 h, then reads `expired` and is gone.

## 1. Workflow

1. **Agree the brief:** where it goes (A+ module, listing video, social), aspect ratio (16:9 for A+ and listing,
   9:16 for vertical), the shots and their length.
2. **First frame.** Public image URLs in `images` (a `cdn_url` from `generate_image` or `edit_image` works).
   - The output's aspect follows the first frame: make the frame at the video's ratio.
   - Keep text out of it: headline text in a first frame stays in every frame, and a model may keep a photo's
     text even when the prompt says "No text".
3. **Pick an option:** `list_video_options(search=…)`, e.g. `首帧` (first-frame), `图生视频` (image-to-video),
   `不卡脸` (real faces accepted), `9:16`. Choose by the supplier's description and tags; use exactly the seconds,
   resolutions and number of reference images it states. An option with `sizes` takes only those pixel sizes, by
   resolution and aspect ratio.

   | Family | Takes | Note |
   |---|---|---|
   | Grok Imagine Video | 1 image, used as the first frame; 5–15 s | the frame is the opening shot: best for animating an approved product photo |
   | MiniMax H3 | text, images, video or audio references; 4–15 s; 480p, 768p or 1080p | give `resolution` and `aspect_ratio` and omit `size`: the pixel size is chosen from the option's `sizes` (a size not listed there is refused) |
   | SD 2.0 / 2.5 (Seedance) | up to 9 (2.0) or 30 (2.5) images, plus audio and video references | lengths and ratios vary by option; some are 9:16 only |
   | Wan 3.0 | up to 10 images, 5 videos, 5 audio clips; up to 30 s | |

4. **Generate:** `generate_video(store, sku, prompt, option_id, seconds, resolution, images, aspect_ratio?, size?)`,
   one shot per call.
5. **Poll** `check_video_job(job_id)` every 30 s until it ends; `processing` is not a
   timeout. `done` gives `video_url`; `error` gives `data.error` and a refund: fix the cause, then run it again once.
6. **Download and check** `video_url` before `expires_at`: the product matches the frame, no new text or logos, no
   warped hands or product, the right ratio. Videos come with an audio track by default; strip it if the placement
   should be silent.

## 2. How to prompt

What the makers' guides (ByteDance Seedance, Alibaba Wan, xAI Grok Imagine, MiniMax) agree on:

1. **Order:** subject → action → scene → light and colour → camera → style → what must not change.
2. **From an image, write the motion, not the picture.** The frame already sets subject, scene and style; add the
   movement, the camera and what stays fixed.
3. **One main action and one camera move per shot**, in plain camera terms: push in, pull out, pan, tilt, tracking
   shot, small orbit, fixed camera. Speed words ("slowly", "gently") keep motion calm.
4. **Name each subject with 2–3 stable traits** and reuse the same words every time.
5. **Several references:** call them "Image 1", "Image 2" and give each a role (the product, the person, the setting).
6. **Positive wording first, constraints last** ("No new text, no logos, no subtitles"). Constraints are not
   guaranteed and on-screen text is imprecise on every model: put copy in the A+ text fields, not in the video.
7. **Audio is generated by default.** For a quiet clip say "No dialogue. No background music." (or strip it later).

Model syntax:
- **MiniMax:** camera commands in square brackets right after the description, e.g. `[Push in]`, `[Pan left]`,
  `[Zoom in]`, `[Static shot]`; moves at once in one bracket (`[Pan left,Tilt up]`), moves in turn as "[Push in], then [Pull out]".
- **Seedance, Wan:** several shots in one clip as "Shot 1: … Shot 2: …" in order; exact timings are unreliable.
- **Wan:** from an image, motion and camera only; "Generate single shot." for one continuous take.
- **Grok:** the image is the first frame; the prompt steers the motion and the camera.

One example per pattern:
- **Animate a product photo (first frame):** "Start exactly from this frame. The woman wrapped in the white cotton
  bath towel slowly draws the towel closer around her shoulders, lifts one hand to brush the soft looped fabric
  against her cheek, closes her eyes for a moment and smiles, relaxed and warm. Slow, gentle camera push-in. Soft
  natural daylight, calm spa-like bathroom, warm beige tones. Keep her face, hair and the towel exactly as in the
  frame. No new text, no logos. Smooth, realistic motion."
- **Camera command (MiniMax):** "A folded white cotton bath towel on a pale oak shelf, soft morning light. [Push in]
  Light steam drifts slowly past. Keep the towel exactly as in the frame. No text."
- **Roles for references (Seedance, Wan):** "Image 1 is the product: a white cotton bath towel with a grey striped
  border. Image 2 is the bathroom. A woman lifts the towel from Image 1 off the rail in Image 2 and wraps it around
  her shoulders. Slow tracking shot. Keep the border exactly as in Image 1."
- **Two shots in one clip (Seedance, Wan):** "Shot 1: close-up, water drops fall on the white towel and soak in at
  once. Shot 2: a hand presses the same spot, it looks dry. Fixed camera in both shots."

## 3. Amazon Premium A+ video

For a Premium video module (a hero video plays at 16:9, at least 960×540):
- **A 16:9 first frame without baked-in text** for each shot, from image-gen at the video's ratio.
- **A few short shots, each its own call**, same option and same light and colour words so they cut together:
  1. comfort or lifestyle with a person (the first-frame example above);
  2. texture close-up: slow push-in across the fabric;
  3. function, e.g. absorbency: water soaks in at once;
  4. size and use: the product in use at real scale;
  5. a calm close: the product at rest, fixed camera or slow pull-out.
- One action per shot, a slow camera move, "keep the product exactly as in the frame", no claims beyond the listing.
- Join the shots in a video editor if the module should hold one cut. A single shot's `video_url` is a public link
  until `expires_at`; a joined cut needs a public URL of the seller's own.
- Then upload it as A+ media with its thumbnail (`aplusContent_createMedia`), as [`aplus-content`](../aplus-content/SKILL.md) §2 describes.
