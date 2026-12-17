# ChefGuard: Step-by-Step Guide (From Zero to a Trained Model)

This guide assumes you know nothing about the practical side. Follow the steps **in order**. Each step tells you **what to do, why, and how to know it worked**.

---

## The Big Picture

```
STEP 0  Decide the scope
STEP 1  Set up (accounts, folders)
STEP 2  Plan and take photos
STEP 3  Move photos to the computer, rename, resize
STEP 4  Clean the data
STEP 5  Label the data (folders)
STEP 6  Check class balance
STEP 7  Split into train / validation / test
STEP 8  Upload to Google Drive
STEP 9  Train in Google Colab (the notebook)
STEP 10 Read the results and improve
STEP 11 Test on new photos, save the model
STEP 12 What comes next
```

**Where each step happens:**
- Steps 0 to 7: on **your laptop** (no GPU needed).
- Steps 8 to 11: on **Google Drive + Colab** (free GPU).

---

## STEP 0: Decide the Scope (30 minutes, do not skip)

A beginner mistake is trying to detect everything at once. Start small, and make it work.

### Decision 1: Start with ONE item: gloves

You will build the **gloves / no_gloves** model first. When it works, repeat the exact same process for hairnet and apron (same code, different photos).

### Decision 2: Choose the camera view

The classifier looks at the **whole photo** and decides. So the photo must clearly show the thing you check.

| View | Works with simple classification? |
|---|---|
| **Close or medium shot of hands/upper body** (like a camera above a prep table) | **Yes, use this** |
| Wide shot of a whole kitchen with many people | No, you would need object detection (YOLO) |

**Choose: medium shot, one person, hands clearly visible.** Write this down. Every photo you take must follow it, because the model should be trained on what it will see in the demo.

### Decision 3: Define your two classes in one sentence each

Write these rules and agree on them with Nancy **before** taking any photo:

- `gloves` = **both visible hands** are covered by gloves (any color).
- `no_gloves` = **at least one visible hand is bare**.

Rule for unclear cases (hand hidden, glove half on, hands out of frame): **do not use that photo**. A confusing photo with a doubtful label harms the model.

### Decision 4: Set the target numbers

| Level | Photos per class | Meaning |
|---|---|---|
| Minimum (just to test the pipeline) | 40 | Works, but results are shaky |
| **Good (aim for this)** | **100** | Reliable for a course project |
| Great | 150+ | Strong, if you have time |

Aim for **100 per class = 200 photos** for the gloves model.

---

## STEP 1: Set Up

### 1.1 Accounts (5 minutes)
- A **Google account** (you have one). It gives you **Google Drive** and **Colab**.
- Nothing else is needed for training.

### 1.2 Local folders (laptop)

Your project folder and venv are already created. Activate it first:

```bash
cd project
venv\Scripts\activate
```

Now create the data folders:

```bash
mkdir data
mkdir data\raw
mkdir data\raw\gloves
mkdir data\raw\no_gloves
mkdir data\inbox
mkdir scripts
```

Your structure:

```
project/
├── venv/
├── scripts/            ← your helper Python scripts go here
└── data/
    ├── inbox/          ← photos straight from the phone (messy, unsorted)
    └── raw/
        ├── gloves/     ← clean photos WITH gloves
        └── no_gloves/  ← clean photos WITHOUT gloves
```

**Why `inbox` and `raw`?** `inbox` is the messy pile. `raw` is only for photos you checked and approved. This way, bad photos never mix into your real data.

### 1.3 Check that the libraries work

```bash
python -c "import torch, torchvision, cv2, PIL, numpy; print('OK')"
```

If you see `OK`, you are ready. (If the Windows "Application Control blocked torch DLL" error appears, it is the OneDrive/Smart App Control issue we discussed. Fix it first, or skip local PyTorch: **none of the data steps use PyTorch.** Only `cv2`, `PIL`, `numpy` are needed locally. Training happens on Colab.)

---

## STEP 2: Plan and Take the Photos

This is the most important step. **The model can only learn from what you show it.**

### 2.1 The golden rule: VARIETY

Photos taken in the same place, same light, same person, same pose teach the model only that one situation. In the demo, anything slightly different will confuse it.

Build a **variety checklist**. Each class (gloves and no_gloves) should be photographed with a mix of:

| What to vary | Examples |
|---|---|
| **People** | You, Nancy, friends, family (at least 4 people if possible) |
| **Glove type/color** | Blue, white, black, clear plastic, different sizes |
| **Hand activity** | Holding a knife, cutting, stirring, holding a plate, hands flat on the table, hands up near the face |
| **Distance** | Close and medium shots |
| **Angle** | Front, slightly from above, slightly from the side |
| **Lighting** | Daylight, room light, darker, a bit of shadow |
| **Background** | Kitchen counter, table, different walls |
| **Clothing** | Sleeves short and long, different colors |

### 2.2 The most important trap: spurious shortcuts

Make sure the **two classes look the same except for the gloves**.

Bad example: all `gloves` photos taken in the kitchen and all `no_gloves` photos in your room. The model would learn "kitchen = gloves" instead of learning gloves. It would score high on your test photos and fail in real life.

**Fix:** take both classes in the **same places, with the same people, with the same lights**. A good routine: one person, one location, take 5 photos with gloves, take the gloves off, take 5 photos without, then change location/angle and repeat.

### 2.3 How to take the photos (practical)

- Use your **phone camera**, normal mode, **no filters, no beauty mode, no HDR effects**.
- Keep the phone **steady**. Blurry photos get deleted later.
- Take the photos **in the same orientation** (all landscape or all portrait). Pick landscape.
- Between photos, **change something** (pose, angle, position). Avoid shooting 10 identical photos in a row.
- Ask people for **permission** before using their photos, and tell them it is for a university project.

### 2.4 Faster method: record a short video, extract frames

Instead of 200 separate photos, record a **30 to 60 second video** per situation (person moves hands, changes position), then extract one frame per second with a script. It is much faster.

Save as `scripts/extract_frames.py`:

```python
import cv2, os, sys

# Usage: python scripts/extract_frames.py video.mp4 data/inbox person1_gloves_kitchen
video_path = sys.argv[1]
out_dir = sys.argv[2]
prefix = sys.argv[3]

os.makedirs(out_dir, exist_ok=True)
cap = cv2.VideoCapture(video_path)
fps = cap.get(cv2.CAP_PROP_FPS) or 30
step = int(fps * 1.0)          # one frame per second

i, saved = 0, 0
while True:
    ok, frame = cap.read()
    if not ok:
        break
    if i % step == 0:
        cv2.imwrite(os.path.join(out_dir, f"{prefix}_{saved:03d}.jpg"), frame)
        saved += 1
    i += 1
cap.release()
print("Saved", saved, "frames")
```

Run example:

```bash
python scripts/extract_frames.py videos\ahmad_gloves.mp4 data\inbox ahmad_gloves_kitchen
```

**Warning:** frames one second apart from the same video are still similar. That is OK in moderation, but do not rely on videos alone. Mix **videos and separate photos**, and always clean duplicates in Step 4.

### 2.5 A simple shooting plan (about 1 hour)

| Session | Who | Where | Gloves photos | No-gloves photos |
|---|---|---|---|---|
| 1 | You | Kitchen counter | 25 | 25 |
| 2 | Nancy | Kitchen counter | 25 | 25 |
| 3 | Friend 1 | Another spot (table) | 25 | 25 |
| 4 | Friend 2 | Another spot, other lighting | 25 | 25 |
| **Total** | | | **100** | **100** |

Take about **20 to 30% extra** because you will delete bad ones in the cleaning step.

---

## STEP 3: Move, Rename, and Resize

### 3.1 Move everything to `data/inbox/`

Phone to laptop (USB cable, Google Photos download, or share to yourself). Put everything in `data\inbox\`.

### 3.2 Naming

If you can, name files with the **person and class**, for example `ahmad_gloves_kitchen_003.jpg`. It helps you later (for example if you want to put one person only in the test set).

### 3.3 Resize

Phone photos are huge (4000×3000 pixels, 5 MB each). The model uses 224×224 anyway, so resize to a **maximum side of 640 pixels**. This makes uploading and training much faster, and loses nothing useful.

Save as `scripts/resize.py`:

```python
import os
from PIL import Image, ImageOps

SRC = "data/inbox"
MAX_SIDE = 640

for name in os.listdir(SRC):
    if not name.lower().endswith((".jpg", ".jpeg", ".png", ".heic")):
        continue
    path = os.path.join(SRC, name)
    try:
        img = Image.open(path)
        img = ImageOps.exif_transpose(img)     # fixes photos that appear rotated
        img = img.convert("RGB")
        img.thumbnail((MAX_SIDE, MAX_SIDE))    # keeps the proportions
        out = os.path.splitext(path)[0] + ".jpg"
        img.save(out, quality=92)
        if out != path:
            os.remove(path)
    except Exception as e:
        print("Problem with", name, e)

print("Done")
```

```bash
python scripts\resize.py
```

(`.heic` iPhone files need `pip install pillow-heif`. Easier: set the iPhone camera to "Most Compatible" so it saves JPG.)

**Why `exif_transpose`?** Phones store a hidden "rotation" tag. Without this line, some photos would look correct in your viewer but be sideways for the model.

---

## STEP 4: Clean the Data

**Garbage in, garbage out.** A clean 150-photo dataset beats a messy 500-photo one.

### 4.1 Automatic checks first (find the obvious problems)

Save as `scripts/check_images.py`:

```python
import os, cv2, numpy as np
from PIL import Image

SRC = "data/inbox"
BLUR_LIMIT = 60        # below this = probably blurry (adjust after looking at results)

def dhash(path, size=8):
    """A tiny 'fingerprint' of the image. Similar images give similar fingerprints."""
    img = Image.open(path).convert("L").resize((size + 1, size))
    px = np.array(img)
    return (px[:, 1:] > px[:, :-1]).flatten()

files = sorted(f for f in os.listdir(SRC) if f.lower().endswith(".jpg"))
hashes = {}
problems = []

for f in files:
    p = os.path.join(SRC, f)

    # 1. Blur check (variance of the Laplacian: low = blurry)
    gray = cv2.imread(p, cv2.IMREAD_GRAYSCALE)
    if gray is None:
        problems.append((f, "cannot open"))
        continue
    blur = cv2.Laplacian(gray, cv2.CV_64F).var()
    if blur < BLUR_LIMIT:
        problems.append((f, f"blurry ({blur:.0f})"))

    # 2. Too dark / too bright
    mean = gray.mean()
    if mean < 40:
        problems.append((f, f"too dark ({mean:.0f})"))
    if mean > 220:
        problems.append((f, f"too bright ({mean:.0f})"))

    # 3. Near-duplicate check
    h = dhash(p)
    for other, oh in hashes.items():
        if np.sum(h != oh) <= 4:                  # almost the same fingerprint
            problems.append((f, f"duplicate of {other}"))
            break
    hashes[f] = h

print(f"Checked {len(files)} images. Problems found: {len(problems)}\n")
for f, why in problems:
    print(f"{f:45s} {why}")
```

```bash
python scripts\check_images.py
```

It **only prints a list**. It does **not delete anything**. Open each flagged photo and decide yourself. (Some "blurry" ones are fine. Some duplicates are slightly different poses. Use your eyes.)

### 4.2 Manual review (do not skip, 15 minutes)

Open the `inbox` folder in File Explorer with **large thumbnails** (View → Extra large icons) and scroll through **every** photo. Delete a photo if:

- [ ] Hands are **not clearly visible**
- [ ] It is **blurry** or very dark
- [ ] It is a **near-duplicate** of another photo
- [ ] You are **not sure** whether it is gloves or no gloves
- [ ] It has a **watermark/text**
- [ ] It breaks your Step 0 rules (wrong view, many people, etc.)

**Rule: when in doubt, throw it out.**

### 4.3 What clean looks like

After this step, every photo in `inbox` should be one you could show to a stranger and say "yes, clearly gloves" or "yes, clearly no gloves".

---

## STEP 5: Label the Data

For this project, **labeling = putting each photo in the right folder.** The folder name is the label. PyTorch reads it automatically.

### 5.1 Do it

For each photo in `data\inbox`:
- Photo with gloves → move to `data\raw\gloves\`
- Photo without gloves → move to `data\raw\no_gloves\`

Tip: if you named files with `gloves` / `no_gloves` in the name, search `gloves` in File Explorer and move groups at once. Careful: `no_gloves` also contains the word `gloves`, so search `no_gloves` first and move those, then move the rest.

### 5.2 Check for labeling mistakes (very important)

One wrong label teaches the model a lie. Open both folders in big thumbnail view and scan them again:
- Is there any photo with a bare hand inside `gloves/`?
- Is there any photo with gloves inside `no_gloves/`?

Ask **Nancy to review your folders** as a second pair of eyes. Fix mistakes now.

### 5.3 Result

```
data/raw/
├── gloves/       ← about 100 photos
└── no_gloves/    ← about 100 photos
```

---

## STEP 6: Check Class Balance

Count how many photos are in each class.

Save as `scripts/count.py`:

```python
import os

for cls in ["gloves", "no_gloves"]:
    n = len(os.listdir(f"data/raw/{cls}"))
    print(f"{cls:12s} {n} images")
```

```bash
python scripts\count.py
```

**How to read it:**

| Result | What to do |
|---|---|
| About equal (e.g. 100 vs 95) | Perfect |
| Slightly uneven (e.g. 100 vs 70) | Acceptable, you will use class weights (already in the notebook) |
| Very uneven (e.g. 100 vs 30) | Take more photos of the small class |

---

## STEP 7: Split Into Train / Validation / Test

You split the photos into **three separate sets**:

| Set | Share | Purpose |
|---|---|---|
| **Train** | 70% | The model learns from these |
| **Validation** | 15% | You check progress during training, and choose settings |
| **Test** | 15% | **Final exam.** Used only once at the very end |

**Why three sets?** If you grade the model on photos it trained on, it looks great just by memorizing. The test set must be completely new to the model.

### The two golden rules

1. **Split BEFORE augmentation** (the notebook augments only the training set on the fly, so this is already respected).
2. **Never touch the test set** while improving the model. If you tune using the test set, the final score is no longer honest.

### A warning about near-duplicates

If photos 12 and 13 are almost the same and one lands in train and the other in test, the model "cheats". This is why Step 4 (removing duplicates) matters. If you have at least 4 different people, a stronger method is to **put whole people in the test set** (for example Friend 2 appears only in test). That measures real generalization to someone new.

### The script

Save as `scripts/split.py`:

```python
import os, random, shutil

random.seed(42)                       # makes the split repeatable
SRC = "data/raw"
DST = "data/dataset"
CLASSES = ["gloves", "no_gloves"]
SPLITS = {"train": 0.70, "val": 0.15, "test": 0.15}

# start clean
if os.path.exists(DST):
    shutil.rmtree(DST)

for cls in CLASSES:
    files = sorted(os.listdir(os.path.join(SRC, cls)))
    random.shuffle(files)

    n = len(files)
    n_train = int(n * SPLITS["train"])
    n_val = int(n * SPLITS["val"])

    parts = {
        "train": files[:n_train],
        "val":   files[n_train:n_train + n_val],
        "test":  files[n_train + n_val:],
    }

    for split, names in parts.items():
        out = os.path.join(DST, split, cls)
        os.makedirs(out, exist_ok=True)
        for name in names:
            shutil.copy(os.path.join(SRC, cls, name), os.path.join(out, name))

    print(cls, {k: len(v) for k, v in parts.items()})
```

```bash
python scripts\split.py
```

Result:

```
data/dataset/
├── train/
│   ├── gloves/
│   └── no_gloves/
├── val/
│   ├── gloves/
│   └── no_gloves/
└── test/
    ├── gloves/
    └── no_gloves/
```

With 100 photos per class: 70 train / 15 val / 15 test per class. It is a small test set (30 photos in total), so one photo changes the accuracy by about 3%. That is normal for a student project. Just say so honestly in the presentation.

---

## STEP 8: Upload to Google Drive

### 8.1 Make one zip file

Uploading hundreds of tiny files is slow. Zip the dataset folder:

1. Right-click `data\dataset` → **Send to → Compressed (zipped) folder**
2. Rename it `dataset.zip`

### 8.2 Upload

1. Go to **drive.google.com**
2. Create a folder called **ChefGuard**
3. Drag `dataset.zip` into it

You should now have: `My Drive/ChefGuard/dataset.zip`.

---

## STEP 9: Train in Google Colab

### 9.1 Open Colab

1. Go to **colab.research.google.com**
2. **File → New notebook**
3. Rename it `ChefGuard_gloves.ipynb`
4. **Runtime → Change runtime type → T4 GPU → Save**

### 9.2 How Colab works (30 seconds)

A notebook is made of **cells**. You paste code into a cell and press **Shift+Enter** to run it. Run cells **in order, top to bottom**. If a session disconnects, you must run everything again from the top.

Below, each block is **one cell**. Copy them one by one.

---

### CELL 1: Check the GPU

```python
import torch
print("GPU available:", torch.cuda.is_available())
print(torch.cuda.get_device_name(0) if torch.cuda.is_available() else "No GPU")
```

**Expected:** `GPU available: True` and something like `Tesla T4`. If it says False, redo 9.1 (select T4 GPU).

### CELL 2: Connect Google Drive and unzip the data

```python
from google.colab import drive
drive.mount('/content/drive')

# copy and unzip into Colab's fast local disk
!cp "/content/drive/MyDrive/ChefGuard/dataset.zip" /content/
!unzip -q /content/dataset.zip -d /content/
!ls /content/dataset
```

A popup asks you to allow Drive access. Accept.

**Expected:** the last line prints `test  train  val`. If the folder is called something else, adjust the path in the next cells.

### CELL 3: Imports and settings

```python
import os, copy, time
import numpy as np
import matplotlib.pyplot as plt
import torch
import torch.nn as nn
from torch.utils.data import DataLoader
from torchvision import datasets, transforms, models
from sklearn.metrics import confusion_matrix, classification_report
import seaborn as sns

# ---- Settings you can change ----
DATA_DIR   = "/content/dataset"
BATCH_SIZE = 16
EPOCHS     = 20
LR         = 1e-3
SEED       = 42
# ---------------------------------

torch.manual_seed(SEED)
np.random.seed(SEED)
device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
print("Using:", device)
```

### CELL 4: Transforms (preparing and augmenting the images)

```python
# ResNet was pre-trained on ImageNet, so we must use the same normalization
mean = [0.485, 0.456, 0.406]
std  = [0.229, 0.224, 0.225]

# TRAIN: random changes = augmentation (new variety every epoch)
train_tf = transforms.Compose([
    transforms.Resize(256),
    transforms.RandomResizedCrop(224, scale=(0.7, 1.0)),
    transforms.RandomHorizontalFlip(),
    transforms.RandomRotation(10),
    transforms.ColorJitter(brightness=0.3, contrast=0.3, saturation=0.2),
    transforms.ToTensor(),
    transforms.Normalize(mean, std),
])

# VAL and TEST: NO randomness, just the same fixed preparation
eval_tf = transforms.Compose([
    transforms.Resize(256),
    transforms.CenterCrop(224),
    transforms.ToTensor(),
    transforms.Normalize(mean, std),
])
```

**Why different transforms?** Augmentation is for teaching (train only). When we measure performance (val and test), the images must be fixed and honest.

### CELL 5: Load the data

```python
train_ds = datasets.ImageFolder(os.path.join(DATA_DIR, "train"), train_tf)
val_ds   = datasets.ImageFolder(os.path.join(DATA_DIR, "val"),   eval_tf)
test_ds  = datasets.ImageFolder(os.path.join(DATA_DIR, "test"),  eval_tf)

train_loader = DataLoader(train_ds, batch_size=BATCH_SIZE, shuffle=True,  num_workers=2)
val_loader   = DataLoader(val_ds,   batch_size=BATCH_SIZE, shuffle=False, num_workers=2)
test_loader  = DataLoader(test_ds,  batch_size=BATCH_SIZE, shuffle=False, num_workers=2)

class_names = train_ds.classes
print("Classes:", class_names)                    # ['gloves', 'no_gloves'] -> 0, 1
print("Train / Val / Test:", len(train_ds), len(val_ds), len(test_ds))

# class balance in the training set
counts = np.bincount(train_ds.targets)
print("Images per class in train:", dict(zip(class_names, counts)))
```

**Expected:** two classes, and sizes like `140 / 30 / 30`.

### CELL 6: Look at some images (sanity check, always do this)

```python
def show_batch(loader, n=8):
    images, labels = next(iter(loader))
    fig, axes = plt.subplots(2, 4, figsize=(12, 6))
    for ax, img, lab in zip(axes.flat, images[:n], labels[:n]):
        img = img.permute(1, 2, 0).numpy() * std + mean     # undo normalization
        ax.imshow(np.clip(img, 0, 1))
        ax.set_title(class_names[lab])
        ax.axis("off")
    plt.show()

show_batch(train_loader)
```

**Check:** do the titles match the pictures? Are the images cropped so the hands still appear? If not, fix labels or change the crop scale (Cell 4).

### CELL 7: Build the model (the transfer learning part)

```python
model = models.resnet18(weights=models.ResNet18_Weights.DEFAULT)

# Freeze Block 1 (the feature extractor): its filters are already trained
for p in model.parameters():
    p.requires_grad = False

# Replace Block 2 (the classifier) with a new one for 2 classes
model.fc = nn.Linear(512, 2)

model = model.to(device)

trainable = sum(p.numel() for p in model.parameters() if p.requires_grad)
total     = sum(p.numel() for p in model.parameters())
print(f"Trainable parameters: {trainable:,} of {total:,}")
```

**Expected:** `Trainable parameters: 1,026 of 11,177,538`.

### CELL 8: Loss and optimizer

```python
# class weights: help when one class has fewer images
weights = torch.tensor(len(train_ds) / (2 * counts), dtype=torch.float).to(device)
loss_fn = nn.CrossEntropyLoss(weight=weights)

# only the new classifier is given to the optimizer
optimizer = torch.optim.Adam(model.fc.parameters(), lr=LR)
```

### CELL 9: The training loop

```python
def run_epoch(loader, train=True):
    model.train() if train else model.eval()
    total_loss, correct, n = 0.0, 0, 0

    with torch.set_grad_enabled(train):
        for images, labels in loader:
            images, labels = images.to(device), labels.to(device)

            outputs = model(images)                 # forward (whole batch in parallel)
            loss = loss_fn(outputs, labels)

            if train:
                optimizer.zero_grad()
                loss.backward()                     # backprop
                optimizer.step()                    # update weights

            total_loss += loss.item() * images.size(0)
            correct += (outputs.argmax(1) == labels).sum().item()
            n += images.size(0)

    return total_loss / n, correct / n

history = {"train_loss": [], "val_loss": [], "train_acc": [], "val_acc": []}
best_acc, best_weights = 0.0, None

for epoch in range(EPOCHS):
    tl, ta = run_epoch(train_loader, train=True)
    vl, va = run_epoch(val_loader,   train=False)

    history["train_loss"].append(tl); history["val_loss"].append(vl)
    history["train_acc"].append(ta);  history["val_acc"].append(va)

    if va > best_acc:                               # keep the best version
        best_acc, best_weights = va, copy.deepcopy(model.state_dict())

    print(f"Epoch {epoch+1:2d}/{EPOCHS}  "
          f"train loss {tl:.3f} acc {ta:.2%}  |  val loss {vl:.3f} acc {va:.2%}")

model.load_state_dict(best_weights)                 # go back to the best epoch
print("\nBest validation accuracy:", f"{best_acc:.2%}")
```

This is the same loop as your Lab 1, plus a validation check after each epoch. It should take **about 1 to 3 minutes** on the GPU.

### CELL 10: Plot the curves

```python
fig, ax = plt.subplots(1, 2, figsize=(12, 4))

ax[0].plot(history["train_loss"], label="train")
ax[0].plot(history["val_loss"], label="validation")
ax[0].set_title("Loss"); ax[0].set_xlabel("Epoch"); ax[0].legend()

ax[1].plot(history["train_acc"], label="train")
ax[1].plot(history["val_acc"], label="validation")
ax[1].set_title("Accuracy"); ax[1].set_xlabel("Epoch"); ax[1].legend()

plt.show()
```

Save these figures for your report and slides (right-click the image → Save).

### CELL 11: The final exam on the TEST set (run this once, at the very end)

```python
model.eval()
all_preds, all_labels = [], []

with torch.no_grad():
    for images, labels in test_loader:
        out = model(images.to(device))
        all_preds += out.argmax(1).cpu().tolist()
        all_labels += labels.tolist()

acc = np.mean(np.array(all_preds) == np.array(all_labels))
print(f"TEST accuracy: {acc:.2%}\n")
print(classification_report(all_labels, all_preds, target_names=class_names))

cm = confusion_matrix(all_labels, all_preds)
sns.heatmap(cm, annot=True, fmt="d", cmap="Blues",
            xticklabels=class_names, yticklabels=class_names)
plt.xlabel("Predicted"); plt.ylabel("True"); plt.title("Confusion matrix")
plt.show()
```

### CELL 12: Save the model to Drive

```python
os.makedirs("/content/drive/MyDrive/ChefGuard", exist_ok=True)
torch.save(model.state_dict(), "/content/drive/MyDrive/ChefGuard/gloves_resnet18.pth")
print("Saved!")
```

---

## STEP 10: Read the Results and Improve

### 10.1 How to read the curves

| What you see | Meaning | What to do |
|---|---|---|
| Train and val accuracy both high and close (e.g. 95% / 92%) | **Good** | You are done with this model |
| Train accuracy high, val accuracy much lower (e.g. 100% / 75%) | **Overfitting** (memorizing) | More photos with more variety, stronger augmentation, fewer epochs |
| Both low (e.g. 60% / 58%) | **Underfitting** | Train longer, fine-tune layer4 (below), check labels |
| Val loss goes up while train loss goes down | Overfitting starts | Stop earlier (the notebook already keeps the best epoch) |
| Val accuracy jumps up and down a lot | Validation set too small / noisy | Normal with 30 images, look at the trend |
| Accuracy stuck near 50% | Something is wrong | Check labels, check that Cell 6 images look right |

### 10.2 How to read the confusion matrix

```
                 Predicted
               gloves  no_gloves
True gloves      14        1      ← 1 glove photo was missed
True no_gloves    2       13      ← 2 bare-hand photos were called "gloves"
```

For ChefGuard, the **dangerous mistake is the second one**: a chef with bare hands that the system says is OK (a missed violation). Look at that number most carefully, and say it in your presentation.

Look at the **wrongly predicted photos** (add a loop to show them). They often reveal a problem in your data (bad lighting, strange angle, wrong label).

### 10.3 Improvement options, in this order (try ONE at a time, like Lab 1)

1. **Fix the data first:** wrong labels, duplicates, more variety. Data fixes usually help more than any model change.
2. **Add more photos** of the situations where it fails.
3. **Fine-tune the last conv block** (more power, needs about 100+ photos per class). Add this cell **before** Cell 8, then rerun Cell 8, 9, ...

```python
# Unfreeze layer4 (the last feature-extraction block)
for p in model.layer4.parameters():
    p.requires_grad = True

# lower learning rate so we do not destroy the good pre-trained filters
optimizer = torch.optim.Adam([
    {"params": model.layer4.parameters(), "lr": 1e-4},
    {"params": model.fc.parameters(),     "lr": 1e-3},
])
```

4. Change hyperparameters (learning rate, epochs, batch size), again **one at a time**, writing down each result in a small table. This table is perfect for your report.

---

## STEP 11: Test on a Brand-New Photo

The real test: a photo the model has never seen, taken today.

```python
from PIL import Image

def predict(path):
    img = Image.open(path).convert("RGB")
    x = eval_tf(img).unsqueeze(0).to(device)       # add the batch dimension
    model.eval()
    with torch.no_grad():
        probs = torch.softmax(model(x), dim=1)[0]
    i = probs.argmax().item()
    print(f"{class_names[i]}  ({probs[i]:.1%} sure)")
    plt.imshow(img); plt.axis("off"); plt.show()
```

Upload a photo using the folder icon on the left of Colab (drag it in), then:

```python
predict("/content/my_test_photo.jpg")
```

**Test on hard cases too:** a different kitchen, different gloves, bad lighting. Honest failures make a better "limitations" slide than hiding them.

### Loading the saved model later (for the demo)

```python
model = models.resnet18()
model.fc = nn.Linear(512, 2)
model.load_state_dict(torch.load("gloves_resnet18.pth", map_location="cpu"))
model.eval()
```

---

## STEP 12: What Comes Next

| Next task | How |
|---|---|
| **Hairnet and apron models** | Repeat Steps 2 to 11 with `hairnet / no_hairnet` and `apron / no_apron`. The notebook is the same, only the folders change. (Efficient trick: while photographing a person for gloves, also vary the hairnet and apron, then label the **same photos** separately for each item.) |
| **Face recognition** | MTCNN + FaceNet (pre-trained, no training). See the roadmap file, Phase 4. |
| **Camera + alerts** | OpenCV reads the webcam, run the models on a frame every second, send SMS/email. See the roadmap, Phases 5 and 6. |
| **Demo and slides** | Roadmap, Phases 7 and 8. |

---

## Master Checklist

**Preparation**
- [ ] Scope decided: gloves first, medium view, class rules written and agreed with Nancy
- [ ] Folders created, libraries tested

**Data**
- [ ] Photos taken with variety (people, places, lights, angles), both classes in the same conditions
- [ ] Photos moved to `data/inbox`, resized
- [ ] Automatic check run, manual review done, bad and duplicate photos deleted
- [ ] Photos sorted into `raw/gloves` and `raw/no_gloves`, labels double-checked by Nancy
- [ ] Class balance checked
- [ ] Split into train / val / test, zipped, uploaded to Drive

**Training**
- [ ] Colab set to T4 GPU, Drive mounted, data unzipped
- [ ] Sample images displayed correctly (Cell 6)
- [ ] Model trained, curves saved
- [ ] Test set evaluated **once**, confusion matrix saved
- [ ] Model saved to Drive
- [ ] Tested on brand-new photos

---

## Common Problems and Fixes

| Problem | Cause | Fix |
|---|---|---|
| `GPU available: False` | GPU not selected | Runtime → Change runtime type → T4 GPU, run again from Cell 1 |
| `FileNotFoundError: dataset.zip` | Wrong Drive path | Check the folder is `ChefGuard` in My Drive, and the file name |
| `Found 0 files` or wrong classes | Wrong folder structure | Folders must be `dataset/train/gloves/...` (classes inside split folders) |
| `CUDA out of memory` | Batch too big | Lower `BATCH_SIZE` to 8 |
| Photos look sideways | Phone rotation tag | Use the resize script (it fixes it) |
| 100% train accuracy, bad test | Overfitting or duplicate leakage | More variety, remove near-duplicates, split by person |
| Great test accuracy but fails in real life | Spurious shortcut (background/lighting differs between classes) | Retake photos so both classes share the same conditions |
| Colab disconnected | Idle timeout | Reconnect and run all cells again (the model is saved on Drive, the data is on Drive) |

---

## Suggested Timeline

| Day | Task | Time |
|---|---|---|
| 1 | Step 0 to 1, shooting plan, take photos | 1.5 hours |
| 2 | Steps 3 to 7 (move, clean, label, split) | 1.5 hours |
| 3 | Steps 8 to 9 (upload, first training run) | 1 hour |
| 4 | Steps 10 to 11 (improve, test new photos) | 1 to 2 hours |
| Later | Hairnet, apron, face recognition, alerts, demo | per the roadmap |
