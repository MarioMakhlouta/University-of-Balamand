# ChefGuard — Full Project Roadmap
### CPEN426 Deep Learning Course Project (Innovative/Product Track)
### Mario Makhlouta & Team

---

## Overview

**Project type confirmed:** Innovative/Product (not Research Component)
**Presentation structure:** State Problem → State Solution → Feasibility & Market Study → Design → Demo (15 minutes total)

This roadmap covers everything from right now until your final presentation, broken into phases. Work through them roughly in order — some steps can overlap (e.g., building slides while waiting for training to finish).

---

## Phase 1 — Dataset Collection

**Goal:** Get your ~20 base images captured and organized.

- [ ] Take/gather photos of kitchen staff (or realistic stand-ins) in both states:
  - Compliant: wearing gloves, hairnet, apron, mask (whichever your rules require)
  - Non-compliant: missing one or more of the above
- [ ] Capture variety on purpose:
  - Different angles (front, side, slightly overhead like a ceiling camera)
  - Different lighting conditions
  - Different people, if possible
- [ ] Organize images into class folders, e.g.:
```
dataset/
├── gloves/
├── no_gloves/
├── hairnet/
├── no_hairnet/
```
This folder structure lets PyTorch's `ImageFolder` load everything automatically later, the same way `MNIST(...)` auto-loaded your Lab 1 data.

**Deliverable:** ~20 raw images, sorted into labeled folders.

---

## Phase 2 — Data Augmentation

**Goal:** Turn ~20 images into 100-150+ effective training samples.

- [ ] Write the augmentation pipeline using `torchvision.transforms`:
```python
from torchvision import transforms

augmentation_pipeline = transforms.Compose([
    transforms.RandomHorizontalFlip(p=0.5),
    transforms.RandomRotation(degrees=15),
    transforms.ColorJitter(brightness=0.3, contrast=0.3, saturation=0.2, hue=0.05),
    transforms.RandomResizedCrop(224, scale=(0.8, 1.0)),
    transforms.ToTensor(),
    transforms.Normalize(mean=[0.485, 0.456, 0.406], std=[0.229, 0.224, 0.225])
])
```
- [ ] Load your dataset with `ImageFolder` + this transform:
```python
from torchvision.datasets import ImageFolder

train_dataset = ImageFolder("dataset/", transform=augmentation_pipeline)
```
- [ ] Sanity-check: print `len(train_dataset)` and view a few augmented samples to confirm they still look realistic (not overly distorted).

**Deliverable:** A working `train_dataset` object feeding augmented images.

---

## Phase 3 — Model Building (Transfer Learning)

**Goal:** A CNN that classifies PPE compliance, without needing thousands of images.

- [ ] Load a pretrained backbone:
```python
import torchvision.models as models
import torch.nn as nn

model = models.resnet18(pretrained=True)

# Freeze early layers — keep their general learned features
for param in model.parameters():
    param.requires_grad = False

# Replace final layer for YOUR classes
num_classes = 2  # e.g. gloves vs no_gloves (adjust per what you're detecting)
model.fc = nn.Linear(model.fc.in_features, num_classes)
```
- [ ] Set up `DataLoader`, loss function, and optimizer — reuse the exact same pattern from Lab 1:
```python
from torch.utils.data import DataLoader
from torch import optim

train_loader = DataLoader(train_dataset, batch_size=16, shuffle=True)
loss_fn = nn.CrossEntropyLoss()
optimizer = optim.Adam(model.fc.parameters(), lr=0.001)  # only training the new final layer
```
- [ ] Reuse your Lab 1 `train()` function structure (feedforward → loss → backprop → update, looped per epoch) — you already have this working code.
- [ ] Train for a reasonable number of epochs (start with 15-20, watch the loss curve, adjust as needed).
- [ ] Plot the training loss curve (same `matplotlib` code as Lab 1) — you'll want this for your Design slide.

**Deliverable:** A trained model + loss curve plot + basic accuracy check.

---

## Phase 4 — Face Recognition Integration

**Goal:** Identify WHO is violating the rule, not just THAT a violation occurred.

- [ ] Install the library:
```powershell
pip install face_recognition
```
(Note: this library needs `dlib`, which can be tricky to install on Windows — if you hit build errors, search for a precompiled `dlib` wheel for your Python version, or use `pip install cmake` first.)
- [ ] Register known employees:
```python
import face_recognition

known_image = face_recognition.load_image_file("employees/nancy.jpg")
known_encoding = face_recognition.face_encodings(known_image)[0]
```
- [ ] Match a detected face against your registered employees:
```python
unknown_image = face_recognition.load_image_file("captured_frame.jpg")
unknown_encoding = face_recognition.face_encodings(unknown_image)[0]

results = face_recognition.compare_faces([known_encoding], unknown_encoding)
```

**Deliverable:** A working function that takes a frame and returns a matched employee name (or "unknown").

---

## Phase 5 — Alert System (SMS/Email)

**Goal:** When a violation + identified employee occurs, send an alert.

**Option A — Email (simpler, no account signup needed beyond your own email):**
```python
import smtplib
from email.mime.text import MIMEText

def send_email_alert(employee_name, violation_type):
    msg = MIMEText(f"Violation detected: {employee_name} - {violation_type}")
    msg["Subject"] = "ChefGuard Alert"
    msg["From"] = "your_email@gmail.com"
    msg["To"] = "owner_email@gmail.com"

    with smtplib.SMTP_SSL("smtp.gmail.com", 465) as server:
        server.login("your_email@gmail.com", "your_app_password")
        server.send_message(msg)
```
(You'll need a Gmail "App Password," not your normal password, if using Gmail.)

**Option B — SMS via Twilio (matches your original request more closely):**
```python
from twilio.rest import Client

def send_sms_alert(employee_name, violation_type, phone_number):
    client = Client("YOUR_ACCOUNT_SID", "YOUR_AUTH_TOKEN")
    client.messages.create(
        body=f"Violation detected: {employee_name} - {violation_type}",
        from_="YOUR_TWILIO_NUMBER",
        to=phone_number
    )
```
(Twilio requires a free trial account signup — do this early in case verification takes time.)

- [ ] Pick ONE option (Email is faster to set up if you're short on time before the demo)
- [ ] Test it manually first (call the function directly) before wiring it into the full pipeline

**Deliverable:** A working alert function, tested standalone.

---

## Phase 6 — Wire Everything Together (Full Pipeline)

**Goal:** One flow: camera frame → PPE detection → (if violation) → face recognition → alert.

```python
def process_frame(frame):
    prediction = model(preprocess(frame))  # PPE detection
    if prediction == "violation":
        employee_name = identify_face(frame)  # face recognition
        send_email_alert(employee_name, "Missing gloves")  # or send_sms_alert(...)
```

- [ ] Test this end-to-end with a few sample images (doesn't need to be live video yet — static test images are fine for your demo)

**Deliverable:** One working function demonstrating the full concept, even if simplified.

---

## Phase 7 — Prepare the Demo

- [ ] Decide: **live demo** vs. **recorded video backup** (strongly recommend recording a backup, even if you plan to go live)
- [ ] Script your demo narration: "Here's a compliant case — no alert. Here's a violation — watch the SMS/email arrive."
- [ ] Test the demo end-to-end at least twice before presentation day

**Deliverable:** A rehearsed, reliable demo (live or recorded).

---

## Phase 8 — Build Presentation Slides

Structure (matches your confirmed 15-minute, 5-section format):

| Slide(s) | Section | Content |
|---|---|---|
| 1-2 | State Problem | Kitchen hygiene violation stats/examples, cost of manual supervision |
| 3-4 | State Solution | ChefGuard overview, core features list |
| 5-6 | Feasibility & Market Study | Why transfer learning works with small data, cost/impact reasoning, competing solutions (if any) |
| 7-9 | Design | Architecture diagram, dataset + augmentation approach, training setup, loss curve, accuracy |
| 10 | Demo | Live or video |

- [ ] Build slides
- [ ] Include your loss curve plot and a couple of example detection outputs (screenshots) as visuals

**Deliverable:** Completed slide deck.

---

## Phase 9 — Rehearse Timing

- [ ] Do at least ONE full run-through with a timer
- [ ] Watch out for the "Design" section running long — it's the most tempting to over-explain
- [ ] Adjust pacing: aim for roughly 2-2-3-5-3 minutes across the 5 sections

**Deliverable:** A timed run-through completed, adjustments made.

---

## Suggested Order / Priority If Time Is Short

If you're tight on time before the deadline, prioritize in this order:

1. **Phase 1-3** (dataset, augmentation, trained model) — this is the technical core, non-negotiable
2. **Phase 8** (slides) — can be built in parallel while training runs
3. **Phase 6-7** (pipeline + demo) — even a simplified, static-image version is enough to demonstrate the concept
4. **Phase 4-5** (face recognition + alerts) — if time is very tight, these can be described/mocked in the demo narration ("in the full version, this would trigger an SMS to the manager") rather than fully implemented, since the CORE deep learning contribution is the PPE detection model itself

---

## Quick Reference — What You Already Have Working

From your Lab 1 experience, you already have proven, reusable code for:
- Building a PyTorch training loop (`train()` function)
- Building a testing/evaluation loop (`test()` function)
- Plotting loss curves with `matplotlib`
- Saving/loading trained model weights (`torch.save` / `load_state_dict`) to avoid retraining every run

Reuse these patterns directly in Phase 3 — you don't need to write this logic from scratch.
