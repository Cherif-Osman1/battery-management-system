# Battery management system: comparison of SoC estimators

Simulation of a BMS for a pack of four CATL 280 Ah LFP cells in series (12.8 V, 3.58 kWh), in MATLAB/Simulink and Simscape. The main goal is to compare different state of charge (SoC) estimators on the same battery.

**Full report: [BMS_report.pdf](BMS_report.pdf)**

![SoC error of the three estimators](figures/compare_discharge.png)

*SoC error of the four cells during a discharge at 140 A. All estimators start from a wrong SoC of 80 %.*

## Results

RMS error of the four cells, after 15 minutes:

| | Coulomb counting | Luenberger observer | EKF |
|---|---|---|---|
| Constant discharge | 9.8 % | 1.4 % | 1.5 % |
| Same, without the temperature in the model | 9.8 % | 4.0 % | 4.1 % |
| Dynamic profile | 9.9 % | 0.9 % | 0.9 % |
| Corrects a wrong initial SoC | no | in 3 to 7 min | in less than 1 s |

- The OCV of an LFP cell is almost flat: 1 mV of error in the model costs about 1 % of SoC.
- The filter decides the speed, and the model decides the final accuracy.
- On an aged pack, estimating the resistance and the capacity separately reduces the error of the EKF from 3.9 % to 1.1 %.
- A joint EKF (SoC, resistance and capacity in one filter) was tested and not kept: at constant current it cannot separate the SoC from the resistance.

These are simulation results. The battery and the estimators use the same type of model, without OCV hysteresis, so the errors on real cells would be larger.

## Status

| Function | State |
|---|---|
| Electro-thermal cell model, compared with the datasheet | done |
| 4S pack with different cells, sensors with noise and offset | done |
| SoC: coulomb counting, Luenberger observer, EKF | done |
| SoH: resistance and capacity, sent back to the EKF | done |
| Protection (warning, fault, lock) | to do |
| Cell balancing, and its effect on the SoC | to do |
| Other estimators and architectures (UKF, dual EKF, bar-delta), OCV hysteresis, real data | to do |

## Run it

Needs MATLAB R2025b or later with Simulink, Simscape, Simscape Electrical and Control System Toolbox.

```matlab
run_study      % runs the 8 test cases, saves results/*.mat
plot_study     % draws the figures and prints the table of errors
```

To try one case by hand, change the test settings at the top of `bms_params.m`, then run `battery_pack.slx`.

## Files

| File | Content |
|---|---|
| `battery_pack.slx` | pack, sensors and estimators |
| `battery_cell.slx`, `validation.m` | single cell and its validation |
| `bms_params.m` | test settings, sensors and current profiles; calls the files below |
| `cellparams.m`, `packparams.m` | parameters of the cell (with their source) and of the pack |
| `obsparams.m`, `ekfparams.m`, `sohestimator.m` | settings of the estimators |
| `joint_ekf.m` | joint EKF, run on the recorded measurements |

## References

- G. L. Plett, *Battery Management Systems*, vol. I (Battery Modeling) and vol. II (Equivalent-Circuit Methods), Artech House, 2015.
- CATL, *CB310 280 Ah LFP cell specification*, Rev 1.0.
- R. Gray and C. Vagg, *280 Ah prismatic LFP cell: characterisation and aging data*, 2026, [doi:10.5281/zenodo.20813753](https://doi.org/10.5281/zenodo.20813753). Not used yet: planned for the identification on real data.
