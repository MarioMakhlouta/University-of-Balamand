# Optimization Theory — MATLAB Assignments (ELEN401)

**University of Balamand · BE Computer Engineering · Fall 2026**  
**Team:** Mario Makhlouta (A2220007) · Nancy Dahdah (A2211690)  
**Instructor:** Dr. Issam Dagher · Course: ELEN401 — Optimization Theory

## Overview

Four MATLAB assignments covering classical numerical optimization: stationary point classification, gradient-based methods, and integer programming.

## Assignments

### Assignment 1 — Stationary Point Classification
- Classified stationary points of quadratic forms using Hessian eigenvalue analysis
- Cases: strict minimum (all λ > 0), saddle point (mixed signs), weak minimum (some λ = 0)
- Visualized via contour and mesh plots
- Symbolic `vpasolve` for quartic functions; identified global/local minima and saddle points

### Assignment 2 — Gradient Descent
- Implemented fixed-step gradient descent
- Analyzed convergence as a function of step size

### Assignment 3 — Branch and Bound (0-1 Integer Programming)
- Solved a 0-1 integer program using `linprog` (simplex relaxation) + branch-and-bound tree
- Relaxed integrality constraints, iteratively fixed variables at 0 or 1 based on LP bounds

### Assignment 4 — Steepest Descent & Newton's Method on Rosenbrock
- Steepest descent with **golden-section line search** (exact step size)
- Newton's method (second-order convergence)
- Applied to Rosenbrock function: `f(x1,x2) = 100(x2 - x1²)² + (1 - x1)²`
- Compared convergence speed: Newton converges in ~6 iterations vs hundreds for gradient descent

## Tools

- MATLAB R2024a with Optimization Toolbox (`linprog`)
- Symbolic Math Toolbox (`vpasolve`, `hessian`)
