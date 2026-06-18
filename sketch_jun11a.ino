#include <Servo.h>
#include <NewPing.h>

const int TRIG_PIN = D1;
const int ECHO_PIN = D2;
const int SERVO_PIN = D4; // Physical pin labeled D4 on NodeMCU
#define MAX_DISTANCE 400  

NewPing sonar(TRIG_PIN, ECHO_PIN, MAX_DISTANCE);
Servo myServo;

void setup() {
  Serial.begin(115200);   
  myServo.attach(SERVO_PIN); 
}

void loop() {
  // Forward Sweep
  for (int angle = 15; angle <= 165; angle++) {
    myServo.write(angle);
    delay(25); 
    int distance = sonar.ping_cm();
    sendData(angle, distance);
  }

  // Backward Sweep
  for (int angle = 165; angle > 15; angle--) {
    myServo.write(angle);
    delay(25);
    int distance = sonar.ping_cm();
    sendData(angle, distance);
  }
}

void sendData(int angle, int distance) {
  // Transmit both the absolute angle and the fraction payload packed tight
  Serial.print("Angle:");
  Serial.print(angle);
  Serial.print(",Distance:");
  
  if (distance == 0) {
    Serial.println("0");
  } else {
    long numerator = distance * 1000;
    long denominator = 1000;
    
    Serial.print(numerator);
    Serial.print("/");
    Serial.println(denominator); // Sent with a newline terminator
  }
}