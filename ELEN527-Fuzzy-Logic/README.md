# Fuzzy Logic Control — MATLAB Assignments (ELEN527)

**University of Balamand · BE Computer Engineering · Fall 2026**  
**Instructor:** Dr. Issam Dagher · Course: ELEN527 — Fuzzy Logic Control

## Overview

Three Mamdani fuzzy inference systems implemented in MATLAB using the Fuzzy Logic Toolbox (`mamfis` API).

## Assignments

### Assignment 1 — Aircraft Landing Controller
Fuzzy controller to manage control force during aircraft landing.

| | |
|---|---|
| **Inputs** | Height (ft), Vertical velocity (ft/s) |
| **Output** | Control force (lbf) |
| **MFs** | `trimf` / `trapmf` |
| **Defuzzification** | Centroid |
| **Method** | Mamdani, min-AND, min-implication, max-aggregation |

### Assignment 2 — Fuzzy Obstacle Avoidance
Mobile robot navigating around obstacles using fuzzy rules on sensor readings.

### Assignment 3 — Truck Backer-Upper
Classic benchmark: back a truck to a loading dock from an arbitrary start position.

| | |
|---|---|
| **Inputs** | x (horizontal position, 0–20), φ (truck angle, -90°–270°) |
| **Output** | θ (steering angle, -40°–40°) |
| **Rules** | 25 rules (5×5 FAM table) |
| **Defuzzification** | Centroid |

The truck-backing system converges to `x = 10, φ = 90°` from any initial condition.

## Tools

- MATLAB with Fuzzy Logic Toolbox
- `mamfis` (object API) for constructing FIS programmatically
- Simulation plots: input trajectory, output steering angle, 3D rule surface
