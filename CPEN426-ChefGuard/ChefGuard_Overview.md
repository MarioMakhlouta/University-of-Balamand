# ChefGuard — Project Overview

**Course:** CPEN426 — Deep Learning (BE Track), Dr. Rodrigue Imad
**Type:** Innovative/Product project

---

## Problem

Kitchen hygiene violations (missing gloves, hairnets, etc.) pose real health and legal risks, but manual supervision by managers is inconsistent, reactive, and impossible to maintain 24/7 across a busy kitchen.

## Solution

**ChefGuard** — a computer vision system that watches kitchen staff in real time, using a CNN to detect PPE compliance (gloves, hairnet, apron), identifies violators via face recognition, and instantly alerts the manager (SMS/email) with the employee's name and a snapshot as proof.

## Feasibility

- **Technical:** Built using transfer learning (pretrained ResNet fine-tuned on a small custom dataset) + data augmentation — proven techniques that work even with a limited (~20 image) dataset.
- **Practical:** Low-cost to implement (existing kitchen cameras + a lightweight model) versus the cost of health code fines, food contamination incidents, or reputational damage.

## Design

- **Dataset:** ~20 real images (compliant/non-compliant), expanded via augmentation (flips, rotation, color jitter, crop) to 100-150+ effective samples.
- **Model:** Pretrained ResNet18, frozen early layers, fine-tuned final layer for PPE classes.
- **Pipeline:** Camera frame → PPE detection (CNN) → if violation → face recognition (match employee) → alert (email/SMS).
- **Training:** Reuses the same PyTorch train/test loop structure built in Lab 1.

## Demo

Live or recorded clip showing: a compliant case (no alert) and a violation case (alert triggered, showing the employee's name and the SMS/email arriving).
