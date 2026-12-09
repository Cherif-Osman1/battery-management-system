# battery-management-system
I primarily did this project just as an addition to the cv, so for the moment its just a generic bms with simple algorithm and havent really developed anything new, ekf for soc estimation, internal resistance measurement from the change of current, and capacity uses the ocv slope relationship with coulomb counting.
# BMS for a 4S LFP pack (MATLAB / Simulink / Simscape)

Simulation of a battery management system for a small stationary storage pack made of four CATL 280 Ah LFP cells in series (12.8 V, 3.58 kWh). The project started from a validated single-cell model and is being built up one BMS function at a time, each one tested against hand-calculated expected values before moving on.

The simulation keeps a strict separation between the **plant** (the "real" battery, which knows the true SoC, temperatures and cell parameters) and the **BMS**, which only receives sampled measurements with noise and offsets. True values are only used afterwards to compute estimation errors.

## Status

| Function | Status |
|---|---|
| Electro-thermal cell model (Simscape), validated against the datasheet | done |
| 4S pack with cell-to-cell dispersion | done |
| Sensor models (noise, offset, sampling) | done |
| SoC: coulomb counting, Luenberger observer, EKF | done |
| SoH: resistance (voltage jump at current steps) | done |
| SoH: capacity (two methods) | done |
| Passive cell balancing, and its effect on the estimators | in progress |
| Protections (Stateflow state machine, contactor) | to do |
| OCV hysteresis (plant and estimator) | to do |

## Requirements

- MATLAB (developed on R2025b), Simulink, Simscape, Simscape Electrical
- Control System Toolbox (`place`, `obsv`, used for the observer design)

## Running it

All parameters are set by `bms_params.m`, which the models call in their `InitFcn`. It starts with `clear`, so test settings must be changed in the script, not in the command window.

The test settings are at the top of `bms_params.m`:

```matlab
pack_test = 3;    % initial SoC: 1 = ~90 %, 2 = ~20 %, 3 = ~96 %
aged_test = 1;    % 0 = normal pack, 1 = cell 2 R0 x1.5 and cell 3 capacity x0.85
prof_mode = 2;    % 1 = dynamic profile, 2 = capacity test, 3 = balancing test
```

Then open `battery_pack.slx` and run it (Stop Time is `Tsim`, set by the script).

## Files

| File | Content |
|---|---|
| `bms_params.m` | entry point: test settings, sensors, estimator settings, current profiles |
| `cellparams.m` | cell parameters (CATL CB310 datasheet values and assumptions, each tagged with its source) |
| `packparams.m` | pack size and cell dispersion (`rng(1)` for reproducibility) |
| `obsparams.m` | Luenberger observer design (pole placement) |
| `ekfparams.m` | EKF model and noise tuning (Q, R, P0) |
| `capestimator.m` | parameters of the capacity and resistance estimators |
| `battery_cell.slx` | single-cell model and test bench used for validation |
| `cell_lib.slx` | cell as a masked library block (one parameter: the cell index) |
| `battery_pack.slx` | 4S pack, sensors and the BMS estimation subsystem |
| `validation.m`, `plot_*.m` | validation of the cell tests and plotting scripts |
| `docs/` | reports (full estimation report and a condensed summary, LaTeX + PDF) |

The estimators are MATLAB Function blocks inside the `soc estimation` subsystem: `obs_soc`, `ekf_soc`, `r_est`, `cap_est` and `cap_wls`.

## Cell and pack model

Each cell is a first-order Thevenin model (OCV(SoC), R0, R1C1 with tau1 = 40 s). R0 and R1 follow an Arrhenius law, and a lumped thermal model gives the cell temperature. The model reproduces the datasheet within about 1 %:

| Test | Expected | Simulated |
|---|---|---|
| 0.5C discharge from 100 % | 1.99 h, 278 Ah, 893 Wh | 1.99 h, 278.6 Ah, 896 Wh |
| 280 A pulses at 50 % SoC | 44.8 mV + 18.6 mV | 45.1 mV + 18.7 mV |
| 0.5C charge from 10 % | 1.79 h, 251 Ah, 846 Wh | 1.80 h, 251.9 Ah, 847 Wh |

In the pack, cell parameters are spread around their nominal values (capacity ±1 %, R0 and R1 ±5 %, initial SoC ±2 points). The BMS sees the current with 0.5 A noise and a 0.5 A offset, cell voltages with 2 mV noise, and starts from a wrong initial SoC of 80 %.

## SoC estimation

All estimators use the same discrete cell model, with R0 and R1 scaled by the measured temperature and with capacity and resistance coming from the SoH estimators.

- **Coulomb counting**: reference only. It never corrects a wrong initial SoC and integrates the current offset forever.
- **Luenberger observer**: fixed gain from pole placement on the model linearised on the OCV plateau. Converges in about 10 minutes.
- **Extended Kalman filter**: gain recomputed at each step from the covariance and the local OCV slope. Converges in about one second. Q and R were derived from physical quantities (sensor noise, coulomb counting drift).

The main lesson is specific to LFP: on the OCV plateau, 1 mV of voltage model error is about 1 % of SoC. With a 25 °C model, both the observer and the EKF drifted by up to +7.5 % as the cells warmed up; adding the temperature dependence removed the drift. Once converged, the observer and the EKF end up at the same values: the filter sets the speed, the model sets the accuracy.

## SoH estimation

SoH is handled by slow estimators that feed the EKF, rather than inside it. A joint EKF (SoC, resistance and capacity in one filter) was tried first, but capacity is almost unobservable within one cycle and SoC and resistance cannot be separated at constant current, so it drifted.

- **Resistance (`r_est`)**: R0 from the voltage jump at each current step, averaged over five samples on each side of the step. It identified the aged cell (1.55 for a true 1.46).
- **Capacity, method 1 (`cap_est`)**: charge counted between two rests where the OCV is steep (SoC below 15 % or above 90 %). Simple and independent of the filter, but needs rests and updates rarely.
- **Capacity, method 2 (`cap_wls`)**: weighted least squares over all windows between reliable EKF checkpoints, a simplified form of Plett's approximate weighted total least squares. No rest needed. In the capacity test it updated three cells under load and found the aged cell (237.3 Ah for a true 236.2 Ah).

## Results (capacity test, aged pack)

| Configuration | SoC error after start-up |
|---|---|
| EKF without resistance estimation | ±2.5 % for normal cells, ±10 % for the cell with R0 x1.5 |
| EKF with resistance and capacity estimation | within ±1 % for three cells, up to +3.8 % for the reduced-capacity cell before its capacity is learned |

These figures come from simulation, with the same model structure in the plant and the estimator and no OCV hysteresis, so they are an optimistic bound on what the method would do on real cells.

## What is left

**Passive balancing and its effect on the estimators.** A bleed resistor and switch across each cell, controlled from the estimated "Ah to full" of each cell ((1 − SoC) · C) with hysteresis, so that all cells reach full charge together. In the reference test, about 10 Ah (4.5 % of the pack) is lost without balancing. The bleed current also has to be fed to the estimators: the EKF and the capacity estimators currently use the pack current, so a bleeding cell would be seen as more charged than it is.

**Protections.** A Stateflow state machine using the datasheet thresholds: warning and current reduction (3.65 V / 2.60 V), fault with contactor opening (3.69 V / 2.50 V, over-current, temperature above 60 °C, charging below 0 °C, 8 h charge time-out), and lock until reset (3.80 V / 2.00 V). Each fault will be tested with its own scenario.

**OCV hysteresis.** Real LFP cells rest at a higher voltage after a charge than after a discharge at the same SoC, by tens of millivolts, which on the plateau is tens of percent of SoC. The plan is to add a hysteresis state to the plant and to the EKF (one-state hysteresis model from Plett) and measure how much it degrades and then restores the SoC estimate.

**Later.** State of Power from the resistance and the temperature derating tables, R0/R1 estimation by recursive least squares, identification on the Bath 280 Ah LFP dataset, then the power electronics side (bidirectional DC-DC, grid-connected inverter, primary frequency control limited by the SoP).

## References

- G. L. Plett, *Battery Management Systems*, Vol. I and II, Artech House, 2015.
- CATL, *CB310 280 Ah LFP cell specification*, Rev 1.0.
