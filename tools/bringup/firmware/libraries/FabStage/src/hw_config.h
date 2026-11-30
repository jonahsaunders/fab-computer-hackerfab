#pragma once
#include "utilities/math_constants.h"

// #define DEMO_MODE

//--- MOTORS ------------------------------------------------------------------

// motor pole pair count
//  * 100 for 0.9deg stepper motors
//  * 50  for 1.8deg stepper motors
constexpr float MOTOR1_POLE_PAIRS = 50;
constexpr float MOTOR2_POLE_PAIRS = 50;
constexpr float MOTOR3_POLE_PAIRS = 50;

// max current factor in range [0..1]. Lower values reduce pwm resolution so a
// value above 0.4 is recommended.
constexpr float MOTOR_MAX_CURRENT_FACTOR_0 = 0.6f;
constexpr float MOTOR_MAX_CURRENT_FACTOR_1 = 0.6f;
constexpr float MOTOR_MAX_CURRENT_FACTOR_2 = 0.8f;

//--- ENCODERS ----------------------------------------------------------------

// Conversion factor from encoder angle (one 2pi period every two magnets) to rotor angle.
// Used when the system can not rely on calibration data being present (e.g. during homing)
constexpr float ENCODER_MAGNET_PITCH = 3.18f;    // [mm]
constexpr float ENCODER_MAGNET_RADIUS = 30.0f;  // [mm]
constexpr float ENCODER_ANGLE_TO_ROTOR_ANGLE = (ENCODER_MAGNET_PITCH*2.0f) / 
                                               (ENCODER_MAGNET_RADIUS * Constants::TWO_PI_F);
											   
// enables error checking for encoders (slow) - useful for debugging
// Note: some chips seem to return always a crc of 0 producing massiv false errors       
constexpr bool ENABLE_ENCODER_CRC = true;


constexpr int ENCODER_SPI_FREQUENCY = 1000000;
//--- HOMING ------------------------------------------------------------------

constexpr float HOMING_VELOCITY   = 1.0f;        // rad per s
constexpr float HOMING_CURRENT_DEFAULT = 0.25f;    // range 0..1

constexpr float HOMING_CURRENT_0 = HOMING_CURRENT_DEFAULT;
constexpr float HOMING_CURRENT_1 = HOMING_CURRENT_DEFAULT;
constexpr float HOMING_CURRENT_2 = HOMING_CURRENT_DEFAULT;

// Cartesian position the tool is moved to at the end of the homing sequence, before
// control is handed back to the user. Same coordinate system and units as a G0 move,
// so (0,0,0) is the center of the workspace. The move is run through the normal
// motion pipeline (Robot::move_to), with the servo loops already enabled.
constexpr float HOMING_FINISH_POS_X = 0.0f;     // [mm]
constexpr float HOMING_FINISH_POS_Y = 0.0f;     // [mm]
constexpr float HOMING_FINISH_POS_Z = 0.0f;     // [mm]
constexpr float HOMING_FINISH_FEEDRATE = 25.0f; // [mm/s]

// Velocity of the magnetic field used for the open loop approach move that pulls the
// joints close to the finish position while the servo loops are still disabled. The
// resulting joint velocity is this value divided by the motor pole pair count.
constexpr float HOMING_APPROACH_FIELD_VELOCITY = 25.0f;                // [rad per s]


//--- CALIBRATION -------------------------------------------------------------

// degrees from home position
constexpr float CALIBRATION_RANGE = 83; 

// velocity of the magnetic field during calibration (lower is more accurate)
constexpr float CALIBRATION_FIELD_VELOCITY = 20.0f; 

// size of the calibration lookup table
constexpr int ENCODER_LUT_SIZE = 256;

//--- CLOSED LOOP CONTROL -----------------------------------------------------

// Global defaults used when no specific joint configuration is selected.
constexpr float POS_KP_DEFAULT = 60.0f;
constexpr float POS_KI_DEFAULT = 30000.0f;
constexpr float VEL_LOWPASS_TC_DEFAULT = 0.004f;
constexpr float VEL_KP_DEFAULT = 0.2f;
constexpr float VEL_KI_DEFAULT = 90.0f;

// Joint-specific defaults. Each axis can be tuned independently.
constexpr float POS_KP_JOINT0 = POS_KP_DEFAULT;
constexpr float POS_KI_JOINT0 = POS_KI_DEFAULT;
constexpr float VEL_LOWPASS_TC_JOINT0 = VEL_LOWPASS_TC_DEFAULT;
constexpr float VEL_KP_JOINT0 = VEL_KP_DEFAULT;
constexpr float VEL_KI_JOINT0 = VEL_KI_DEFAULT;

constexpr float POS_KP_JOINT1 = POS_KP_DEFAULT;
constexpr float POS_KI_JOINT1 = POS_KI_DEFAULT;
constexpr float VEL_LOWPASS_TC_JOINT1 = VEL_LOWPASS_TC_DEFAULT;
constexpr float VEL_KP_JOINT1 = VEL_KP_DEFAULT;
constexpr float VEL_KI_JOINT1 = VEL_KI_DEFAULT;

constexpr float POS_KP_JOINT2 = POS_KP_DEFAULT;
constexpr float POS_KI_JOINT2 = POS_KI_DEFAULT;
constexpr float VEL_LOWPASS_TC_JOINT2 = VEL_LOWPASS_TC_DEFAULT;
constexpr float VEL_KP_JOINT2 = VEL_KP_DEFAULT;
constexpr float VEL_KI_JOINT2 = VEL_KI_DEFAULT;

//--- KINEMATIC ---------------------------------------------------------------

// Kinematic Parameters are defined kinematic_modes/kinematic_model_delta3d.cpp

// NUM_JOINTS and NUM_TOOLS are defined in 'path_segment.h'. Note that changing
// the number of joints requires changing the kinematic model accordingly and
// also requires the initialization of the correct number of 'RobotJoint' objects
// in the Robtos init method.

//--- PINS --------------------------------------------------------------------

// Enable drive only after fixture, calibration and travel checks.
#ifndef FAB_ALLOW_MOTION
#define FAB_ALLOW_MOTION 0
#endif

// #define SINGLE_AXIS_BOARD
#ifndef SINGLE_AXIS_BOARD
  // Pins for 3Axis Board
  // #define PIN_BUILTIN_LED 23 // RP2040 pico clone
  // #define PIN_USER_BUTTON 24 // RP2040 pico clone
  #define PIN_BUILTIN_LED 25

  #define PIN_M1_PWM_A_POS  13
  #define PIN_M1_PWM_A_NEG  12
  #define PIN_M1_PWM_B_POS  14
  #define PIN_M1_PWM_B_NEG  15

  #define PIN_M2_PWM_A_POS  9
  #define PIN_M2_PWM_A_NEG  8
  #define PIN_M2_PWM_B_POS  10
  #define PIN_M2_PWM_B_NEG  11

  #define PIN_M3_PWM_A_POS  5
  #define PIN_M3_PWM_A_NEG  4
  #define PIN_M3_PWM_B_POS  6
  #define PIN_M3_PWM_B_NEG  7


  #define PIN_MOTOR_EN      18
  #define PIN_MOTOR_PWMAB   19

  #define PIN_ENCODER1_CS 44
  #define PIN_ENCODER2_CS 45
  #define PIN_ENCODER3_CS 46
  #define PIN_ENCODER_SCK 2
  #define PIN_ENCODER_MISO 0
  #define PIN_ENCODER_MOSI 3

  #define PIN_TOOL1 16
  #define PIN_TOOL2 17

#else
  // Single Axis Board
  #define PIN_BUILTIN_LED 16
  #define PIN_USER_BUTTON 24

  #define PIN_M1_PWM_A_POS  13
  #define PIN_M1_PWM_A_NEG  12
  #define PIN_M1_PWM_B_POS  14
  #define PIN_M1_PWM_B_NEG  15

  #define PIN_M2_PWM_A_POS  9
  #define PIN_M2_PWM_A_NEG  8
  #define PIN_M2_PWM_B_POS  10
  #define PIN_M2_PWM_B_NEG  11

  #define PIN_M3_PWM_A_POS  5
  #define PIN_M3_PWM_A_NEG  4
  #define PIN_M3_PWM_B_POS  6
  #define PIN_M3_PWM_B_NEG  7


  #define PIN_MOTOR_EN      18
  #define PIN_MOTOR_PWMAB   19

  #define PIN_ENCODER1_CS 44
  #define PIN_ENCODER2_CS 45
  #define PIN_ENCODER3_CS 46
  #define PIN_ENCODER_SCK 2
  #define PIN_ENCODER_MISO 0
  #define PIN_ENCODER_MOSI 3
#endif
