# ChefGuard — Dataset Guide
### Getting, Cleaning, Labeling, and Balancing Your Data

---

## Part 1: How to Get the Dataset

You have three realistic sources, and the best approach is usually a **mix of all three**.

### Source 1 — Capture your own photos (your primary source)

Since this is a small academic project, self-captured photos are your main method:
- Take photos of people (yourself, teammates, friends) in a kitchen-like setting, wearing/not wearing gloves, hairnets, aprons.
- Use your phone camera — quality doesn't need to be professional, but should roughly resemble what a real kitchen security camera would see (not perfectly staged studio shots).
- Capture the SAME scenario in multiple ways: different angle, distance, lighting, background — this matters more than having many different people.

### Source 2 — Public datasets (to supplement, not replace)

A few free, existing datasets can add volume and variety without you having to shoot everything yourself:
- **Roboflow Universe** (roboflow.com/universe) — search "PPE detection" or "kitchen safety" — many public, free, pre-labeled datasets exist here, sometimes exactly matching gloves/hairnet/mask detection.
- **Kaggle** — search "PPE detection dataset" or "face mask dataset" — several free, labeled datasets available.
- **Open Images Dataset** (by Google) — has a general "glove" category you can filter and extract.

**Important:** if you use any public dataset, mention it explicitly in your report/presentation (where it came from, how many images you used) — this is both good academic practice and makes your feasibility section stronger ("we supplemented our self-collected data with X public images for added variety").

### Source 3 — Synthetic data / stock photos (last resort filler)

- Stock photo sites (Unsplash, Pexels — free, no copyright issues) can provide a few extra "chef wearing gloves" type images.
- Use sparingly — stock photos often look too polished/staged compared to a real kitchen camera angle, which could make your model less realistic for actual deployment.

---

## Part 2: What To Do With the Dataset Once You Have It

Follow this pipeline, in order:

```
1. Collect raw images  →  2. Clean them  →  3. Label them  →
4. Check class balance  →  5. Split (train/val/test)  →  6. Augment (training set only)
```

**Important ordering note:** Augmentation should happen AFTER splitting, not before. If you augment first and then split, you risk having near-duplicate (augmented) versions of the SAME original image in both your training and test sets — which secretly leaks information and gives you a falsely high test accuracy (the model is partly "cheating" by having seen a near-twin of the test image during training).

---

## Part 3: Why a Clean Dataset Matters (and What "Clean" Means)

### The core principle: Garbage In, Garbage Out

No matter how good your CNN architecture or training process is, **the model can never be better than the data it learns from**. This connects directly to our earlier overfitting conversation — a messy dataset actively teaches the model the WRONG patterns.

### What makes a dataset "dirty" (and why each one hurts)

| Problem | Why it hurts the model |
|---|---|
| **Blurry/unusable images** | The model may learn to associate blur itself with a class, instead of the actual PPE features |
| **Wrong labels** (e.g., an image labeled "gloves" where the person isn't actually wearing gloves) | The model directly learns incorrect information — this is one of the most damaging issues, since the loss function treats a wrong label as ground truth |
| **Duplicate images** | Creates artificial overconfidence — the model "memorizes" a duplicate instead of learning the general pattern (overfitting risk) |
| **Irrelevant images** (e.g., an empty kitchen with no person) | Adds noise with no learning signal, wasting model capacity |
| **Inconsistent framing** (e.g., all "gloves" photos are close-ups, all "no gloves" photos are far away) | The model might learn to associate distance/zoom level with the class, instead of the actual gloves — this is called a **spurious correlation**, and it's a very common real mistake |
| **Watermarks/text overlays** (common in stock photos) | The model might learn to detect the watermark instead of the actual safety gear |

### Practical cleaning checklist before you label anything

- [ ] Remove any image where the relevant PPE area (hands, head) isn't clearly visible
- [ ] Remove duplicates or near-duplicates (two photos taken a split-second apart of the same pose)
- [ ] Remove images with heavy motion blur or extreme darkness
- [ ] Make sure both classes (compliant/non-compliant) are captured under SIMILAR conditions (same distance, similar lighting variety) — so the model can't "cheat" using background/framing clues instead of the actual PPE

---

## Part 4: Labeling — How To Do It Properly

### Decide your labeling structure first

Since ChefGuard checks MULTIPLE independent things (gloves yes/no, hairnet yes/no, apron yes/no), you have two options:

**Option A — Separate binary classifiers (simpler, recommended for your timeline)**
Train one small classifier per item: "gloves vs no_gloves," a separate one for "hairnet vs no_hairnet," etc. Each is its own simple binary classification problem (remember our classification conversation — Sigmoid output, Binary Cross Entropy loss).

**Option B — Multi-label classification (more advanced, one combined model)**
One model outputs multiple yes/no answers at once (e.g., `[gloves: 1, hairnet: 0, apron: 1]`). This is more efficient for a real product but adds complexity to your training code and loss function (needs `BCEWithLogitsLoss` applied per-label, not standard CrossEntropy).

**My recommendation given your timeline:** go with **Option A** (separate simple classifiers) for your course project — it directly reuses the exact binary classification pattern you already understand, and keeps your Design section clean and explainable in your 15-minute presentation.

### How to physically label your images

- **Simplest method:** organize by folder name (as discussed in the roadmap) — the folder name IS the label:
```
dataset/
├── gloves/
├── no_gloves/
```
No extra labeling tool needed; PyTorch's `ImageFolder` reads the folder name as the class automatically.

- **If you need more complex/multi-label annotations:** use a free tool like **LabelImg** or **Roboflow's web annotator** — lets you draw a box or tag an image with multiple labels, then export in a format you can load into PyTorch.

### Labeling consistency rules (very important, often overlooked)

- **Write down your own labeling rule BEFORE you start**, and stick to it for every image. Example rule: "If gloves cover the entire hand, label as 'gloves.' If only partially worn or rolled down, label as 'no_gloves.'"
- **Why this matters so much:** if you (or a teammate) label similar-looking images inconsistently, you're directly injecting **label noise** — contradictory examples that confuse the model during training (it sees near-identical images with different "correct" answers, which directly increases loss and hurts learning).
- If you have a team (you + Nancy), **both of you should agree on the same rule** and ideally spot-check a few of each other's labeled images before finalizing.

---

## Part 5: Equal Numbers / Class Balance — Why It Matters

### The core problem: Class Imbalance

If your dataset has, say, **18 "gloves" images but only 2 "no_gloves" images**, your model can achieve a deceptively high accuracy by just ALWAYS predicting "gloves" — it would be right 18/20 = 90% of the time without ever actually learning to detect the difference.

**Simple analogy:** Imagine a lazy student taking a true/false test where 90% of the answers are "true." They could score 90% by just writing "true" for every single question — without ever reading the questions. That's exactly what an imbalanced dataset risks teaching your model to do.

### How to check for imbalance

Simply count the images in each folder:
```python
import os

for folder in ["gloves", "no_gloves"]:
    count = len(os.listdir(f"dataset/{folder}"))
    print(f"{folder}: {count} images")
```

### How to fix imbalance (several options, pick what fits your dataset size)

**Option 1 — Collect more of the underrepresented class (best option if feasible)**
If "no_gloves" has fewer images, prioritize capturing more of exactly that scenario.

**Option 2 — Oversampling the smaller class**
Duplicate (or better, apply DIFFERENT augmentations to) images from the smaller class until both classes have roughly equal counts.
```python
# Conceptually: if "no_gloves" has 10 images and "gloves" has 20,
# apply 2 different augmentations to each "no_gloves" image to reach ~20 effective samples.
```

**Option 3 — Undersampling the larger class**
Randomly remove some images from the overrepresented class so both match the smaller count. Only recommended if you have PLENTY of data to spare — with a tiny 20-image dataset, this usually isn't practical since you can't afford to throw away data.

**Option 4 — Class weights in the loss function (no data changes needed)**
Tell the loss function to "pay more attention" to mistakes on the minority class:
```python
import torch
import torch.nn as nn

# Example: if "no_gloves" is the minority class, give it a higher weight
class_weights = torch.tensor([1.0, 3.0])  # [gloves_weight, no_gloves_weight]
loss_fn = nn.CrossEntropyLoss(weight=class_weights)
```
This is often the most practical fix for a very small, hard-to-balance dataset like yours — you don't need to collect or duplicate anything, you just tell the model mathematically to care more about getting the rare class right.

### Target to aim for with your ~20 images

Given your small scale, try to keep each class within roughly a **40/60 split at worst** (e.g., not worse than 8 vs 12 out of 20) — a small imbalance is fine and realistic, but avoid anything like 17 vs 3, which would make Option 4 (class weights) close to mandatory.

---

## Part 6: Quick Summary Checklist

- [ ] Collect images: mostly self-captured, optionally supplemented with public datasets (cited)
- [ ] Clean: remove blurry, duplicate, irrelevant, or inconsistent-framing images
- [ ] Label: organize into folders (or use a labeling tool), with ONE consistent rule agreed upon with your teammate
- [ ] Check class balance: count images per folder, fix with more data / augmentation / class weights as needed
- [ ] Split BEFORE augmenting: separate into train/validation/test first
- [ ] Augment: apply your augmentation pipeline ONLY to the training set
- [ ] Document it: note in your report/slides how many images per class, any public dataset sources used, and how you handled balance — this shows the examiner you understand data quality, not just model code
