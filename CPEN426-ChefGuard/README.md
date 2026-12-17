# ChefGuard — Kitchen PPE Compliance Detection (CPEN426 Deep Learning)

**University of Balamand · BE Computer Engineering · Fall 2026**  
**Team:** Mario Makhlouta · Course: CPEN426 — Advanced Topics in Deep Learning  
**Instructor:** Dr. Hadi Jaber

## What it does

ChefGuard monitors kitchen staff in real time and detects PPE compliance (hair net, gloves, apron). When a violation is detected, the system identifies the person by name using face recognition and automatically sends an SMS (Twilio) and email alert to the supervisor.

## Tech Stack

- **Framework:** Python, PyTorch
- **Model:** ResNet18 — transfer learning (pretrained on ImageNet, fine-tuned on kitchen PPE dataset)
- **Dataset:** ~20 annotated images per class, augmented to 100–150 samples
- **Face recognition:** `face_recognition` library (dlib under the hood)
- **Alerts:** Twilio SMS + Gmail SMTP

## Pipeline

```
Camera frame → PPE Detection (ResNet18) → Violation? → Face Recognition → Alert (SMS + Email)
```

## Model details

- Base model: `torchvision.models.resnet18(pretrained=True)`
- Final FC layer replaced for binary classification (compliant / non-compliant)
- Data augmentation: horizontal flip, color jitter, random crop
- Training: Adam optimizer, CrossEntropy loss, early stopping

## Project phases

| Phase | Description |
|-------|-------------|
| 1 | Dataset collection + labeling |
| 2 | Data augmentation pipeline |
| 3 | ResNet18 transfer learning |
| 4 | Face recognition integration |
| 5 | SMS + email alert system |
| 6 | Full pipeline demo |

## Results

- Classification accuracy: validated on held-out test set
- Real-time inference from webcam feed
- End-to-end: detection → identification → alert in < 2 seconds
