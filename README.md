# PMSM Field-Oriented Control — TI F28379D

MATLAB/Simulink project for the speed control of an isotropic permanent magnet synchronous motor (PMSM) supplied by a three-phase voltage source inverter (VSI). The project combines drive simulation, field-oriented control (FOC), field weakening and embedded controller implementation targeting the Texas Instruments TMS320F28379D microcontroller.

## Project context

Developed as an academic electric drives project. The projected was co-conducted with: Ubaldo Vitiello, Francesco Cucciniello, Viviana Esposito, Nicola D'Armiento, Matthias Cennamo, Francesco Maria Sgambati, Lucia De Angelis.

## Project objectives

- Identify the motor parameters from rated data and realistic efficiency and power factor assumptions.
- Implement rotor-flux-oriented control with decoupled d- and q-axis PI current regulators and an outer speed loop.
- Use carrier-based PWM with min/max common-mode injection.
- Operate above rated speed through field weakening.
- Estimate speed from measured rotor position using numerical differentiation and low-pass filtering.
- Transfer the control algorithm to the microcontroller and exchange commands and measurements with a host PC.

## System architecture

```mermaid
flowchart TD
    P[init_param.m] --> M[motor.slx: drive simulation]
    P --> T[Target.slx: embedded controller]
    T --> D[TI F28379D]
    H[Host.slx: PC interface] <-->|SCI serial communication| D
    D -->|PWM| I[VSI]
    I --> S[PMSM]
    S -->|Current and position feedback| D
```

The simulation model provides the environment for developing and evaluating the control strategy. The target model adapts the controller for embedded execution, while the host model provides the PC-side command and monitoring interface.

## Motor and drive specifications

| Parameter | Value |
| --- | ---: |
| Rated mechanical power | 80 kW |
| Rated line-to-line RMS voltage (assumed) | 210 V |
| Rated electrical frequency | 250 Hz |
| Pole pairs | 3 |
| Rotor inertia | 0.3 kg·m² |
| DC-link voltage | 350 V |
| Assumed rated efficiency | 95% |
| Assumed rated power factor | 0.80 |
| Rated mechanical speed | 5,000 rpm |
| Maximum design speed | 10,000 rpm |
| Rated torque | 152.8 N·m |
| Control sampling period | 100 µs |

The initialization script derives stator resistance, synchronous inductance, permanent magnet flux linkage, PI controller gains and operating limits. Iron and mechanical losses are neglected in the parameter identification, as specified in the assignment.

## Control strategy

The drive uses a cascaded speed and current control structure. Three-phase currents are represented in the rotating d-q reference frame, aligned with the rotor permanent magnet flux. For an isotropic PMSM, the maximum torque per ampere (MTPA) operating condition corresponds to zero d-axis current below the field-weakening region.

Above the base speed, negative d-axis current reduces the effective flux to extend the operating speed range. The current and voltage limits must be respected simultaneously. The controller generates voltage references for the inverter using carrier-based PWM with min/max injection.

### Mechanical load and test scenarios

The specified resisting load torque is proportional to the cube of mechanical speed, with its sign opposing rotation. Consequently, the absorbed mechanical power is proportional to the fourth power of speed. The load coefficient is selected so that the absorbed power reaches 80 kW at 10,000 rpm.

The assignment defines two main simulation scenarios:

- Startup from standstill to twice the rated speed (10,000 rpm).
- Speed reversal at rated speed (5,000 rpm).

Relevant signals for evaluation include speed tracking, electromagnetic torque, d-q currents, phase currents and inverter voltage utilization.

## Embedded implementation

The target platform is the TI TMS320F28379D. The following table summarizes the hardware interface and timing specified by the assignment.

| Function | Peripheral / specification |
| --- | --- |
| Inverter phase A | ePWM1 |
| Inverter phase B | ePWM2 |
| Inverter phase C | ePWM3 |
| Phase A current | ADCINA2, 0–4095 mapped to −700 to +700 A |
| Phase B current | ADCINB2, 0–4095 mapped to −700 to +700 A |
| Rotor electrical angle | ADCINC2, 0–4095 mapped to 0–360° |
| ADC trigger | ePWM1 counter zero (SOC) |
| Control interrupt | ADC end of conversion (EOC) |
| PWM counter mode | Up/down |
| Control frequency | 10 kHz |
| Host communication | SCI-A, 100 Hz synchronous communication task |

The host sends the speed reference and controller enable command. The target returns rotor position, speed and phase current measurements for monitoring.

## Repository structure

```text
.
├── README.md
├── traccia_progetto.pdf   # Original project assignment (Italian)
├── init_param.m           # Motor parameters and controller initialization
├── motor.slx              # PMSM drive simulation and control
├── Target.slx             # Embedded controller model
└── Host.slx               # Host-side serial interface
```

Generated firmware, build products and Simulink cache files are intentionally excluded from the repository.

## Requirements

- MATLAB and Simulink R2025b (the release used to save the supplied models).
- The Simulink block libraries required by the drive model.
- Simulink Coder, Embedded Coder and compatible TI C2000 hardware support for target code generation and deployment.
- A TI F28379D target board and a compatible serial connection for hardware operation.

Additional toolbox, compiler and hardware support dependencies may be required depending on the local MATLAB installation.

## Getting started

### Run the simulation

1. Clone or download the repository and set the MATLAB current folder to its root directory.
2. Initialize the workspace and open the simulation model:

   ```matlab
   run('init_param.m');
   open_system('motor.slx');
   ```

3. Inspect the speed reference, simulation settings and controller parameters.
4. Run the model and inspect the speed, torque and current signals for the specified operating scenarios.

### Embedded deployment

1. Run `init_param.m` and open `Target.slx`.
2. Install and configure the required TI C2000 hardware support and code-generation toolchain.
3. Verify the ADC scaling, PWM configuration, interrupt timing and board settings before building or deploying the model.
4. Open `Host.slx` and configure the serial port to match the connected target and its communication settings.
5. Validate the controller on a suitable test setup before connecting an energized power stage.

## Validation status and limitations

This repository contains the simulation and embedded implementation source models. No independently verified simulation plots, hardware test results or timing measurements are included. Before deployment, verify the field-weakening current limits, voltage saturation and anti-windup behavior, as well as the ADC/PWM synchronization and serial communication configuration.

 
