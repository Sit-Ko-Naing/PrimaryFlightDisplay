#include <Adafruit_MPU6050.h>
#include <Adafruit_Sensor.h>
#include <Wire.h>
#include <Kalman.h>

// ESP32 I2C Pins (Default: SDA=21, SCL=22)
// လိုအပ်ပါက Wire.begin(SDA_PIN, SCL_PIN); ဖြင့် ပြင်နိုင်သည်။
#define LED_PIN 2 

Adafruit_MPU6050 mpu;
Kalman kalmanX, kalmanY;

double roll, pitch, yaw = 0;
double gyroXangle, gyroYangle;
uint32_t timer;

// Calibration offsets
float rollOffset = 0, pitchOffset = 0;

void setup() {
  Serial.begin(115200);
  pinMode(LED_PIN, OUTPUT);

  // I2C start
  Wire.begin(21, 22); 
  Wire.setClock(400000); // Fast mode 400kHz

  if (!mpu.begin()) {
    Serial.println("MPU6050 မတွေ့ပါ။ ကြိုးများ စစ်ဆေးပါ။");
    while (1) { delay(10); }
  }

  // Kalman Filter Tuning
  // R_measure ကို မြှင့်ခြင်းဖြင့် ပိုငြိမ်စေသည် (Vibration များလျှင် 0.1 အထိ ထားပါ)
  kalmanX.setRmeasure(0.05); 
  kalmanY.setRmeasure(0.05);

  Serial.println("Calibrating... Sensor ကို ငြိမ်အောင် ထားပါ။");
  
  // Auto Calibration (200 samples)
  float sumR = 0, sumP = 0;
  for (int i = 0; i < 200; i++) {
    sensors_event_t a, g, temp;
    mpu.getEvent(&a, &g, &temp);
    
    // Calculate basic Accel angles
    double accR = atan2(a.acceleration.y, a.acceleration.z) * 180 / PI;
    double accP = atan2(-a.acceleration.x, sqrt(a.acceleration.y * a.acceleration.y + a.acceleration.z * a.acceleration.z)) * 180 / PI;
    
    sumR += accR;
    sumP += accP;
    delay(5);
  }
  rollOffset = sumR / 200.0;
  pitchOffset = sumP / 200.0;

  // Initial angles set
  sensors_event_t a, g, temp;
  mpu.getEvent(&a, &g, &temp);
  double startR = (atan2(a.acceleration.y, a.acceleration.z) * 180 / PI) - rollOffset;
  double startP = (atan2(-a.acceleration.x, sqrt(a.acceleration.y * a.acceleration.y + a.acceleration.z * a.acceleration.z))) * 180 / PI - pitchOffset;

  kalmanX.setAngle(startR);
  kalmanY.setAngle(startP);
  
  timer = micros();
  digitalWrite(LED_PIN, HIGH); // Calibration ပြီးကြောင်း ပြသည်
}

void loop() {
  sensors_event_t a, g, temp;
  mpu.getEvent(&a, &g, &temp);

  double dt = (double)(micros() - timer) / 1000000;
  timer = micros();

  // ၁။ Raw Accelerometer Angles
  double accRoll  = (atan2(a.acceleration.y, a.acceleration.z) * 180 / PI) - rollOffset;
  double accPitch = (atan2(-a.acceleration.x, sqrt(a.acceleration.y * a.acceleration.y + a.acceleration.z * a.acceleration.z)) * 180 / PI) - pitchOffset;

  // ၂။ Gyro rates (deg/s)
  double gyroXrate = g.gyro.x * 180 / PI;
  double gyroYrate = g.gyro.y * 180 / PI;
  double gyroZrate = g.gyro.z * 180 / PI;

  // ၃။ Kalman Update
  // ESP32 မှာ fast processing ဖြစ်လို့ pitch/roll က အရမ်း smooth ဖြစ်နေမှာပါ
  roll  = kalmanX.getAngle(accRoll, gyroXrate, dt);
  pitch = kalmanY.getAngle(accPitch, gyroYrate, dt);
  
  // Yaw Calculation (Gyro integration)
  // Drift ကို သက်သာစေရန် gyro noise floor (0.01) အောက်ဆိုရင် မပေါင်းရန် ထည့်ထားသည်
  if (abs(gyroZrate) > 0.1) {
    yaw += gyroZrate * dt;
  }

  // ၄။ Sensitivity Mapping (၄၅ ဒီဂရီကို ၉၀ ချဲ့ခြင်း)
  // PFD မှာ ပိုပြီး သိသာထင်ရှားစေရန်
  float finalPitch = (float)pitch * 2.0; 
  float finalRoll  = (float)roll * 2.0;

  // ၅။ Output for Processing (CSV Format)
  Serial.print(finalPitch); Serial.print(",");
  Serial.print(finalRoll);  Serial.print(",");
  Serial.print(yaw);        Serial.print(",");
  Serial.println(temp.temperature);

  // Blink logic (Non-blocking)
  static uint32_t lastBlink = 0;
  if (millis() - lastBlink > 250) {
    digitalWrite(LED_PIN, !digitalRead(LED_PIN));
    lastBlink = millis();
  }

  // ESP32 loop speed ကို ထိန်းရန် (Optional)
  delay(5); 
}