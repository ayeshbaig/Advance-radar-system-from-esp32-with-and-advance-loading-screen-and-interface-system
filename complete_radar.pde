import processing.serial.*;
import java.awt.event.KeyEvent;
import java.io.IOException;

Serial myPort;
String data = "";
String noObject;
float pixsDistance;
int iAngle = 15; 
int iDistance = 0;
int lastAngle = 15;

boolean forwardSweep = true; 

// Tracking memory for the targets
boolean[] targetDetected = new boolean[181];
float[] targetDistances = new float[181];

// LOADING SCREEN VARIABLES
boolean isLoading = true;
int loadProgress = 0;

// TACTICAL SYSTEM LOGS
int[] recentTargets = new int[3];
int logIndex = 0;

void setup() {
  size(1200, 700); 
  smooth();
  println(Serial.list());

  String portName = "COM8"; 
  myPort = new Serial(this, portName, 115200); 
  myPort.bufferUntil('\n'); 
  
  // Initialize target log with empty flags
  for(int i=0; i<3; i++) recentTargets[i] = -1;
}

void draw() {
  if (isLoading) {
    drawLoadingScreen();
  } else {
    fill(31, 150, 245);
    noStroke();
    
    // Screen clearing trail blend
    fill(0, 16);
    rect(0, 0, width, height - height * 0.065);

    drawRadar();
    // FIXED: drawSectorMask() has been removed here to unblock the screen area
    drawHUDAccents();     
    drawSidebarMatrix();  
    drawLine();
    drawObject();         
    drawText();
  }
}

void serialEvent(Serial myPort) {
  data = myPort.readStringUntil('\n');
  if (data == null) return; 

  data = trim(data);

  if (data.contains("Angle:") && data.contains(",Distance:")) {
    try {
      int angleMarker = data.indexOf("Angle:") + 6;
      int distanceMarker = data.indexOf(",Distance:");
      
      String angleStr = data.substring(angleMarker, distanceMarker);
      iAngle = int(trim(angleStr));
      
      String dataString = data.substring(distanceMarker + 10);
      dataString = trim(dataString);
      
      if (dataString.equals("0")) {
        iDistance = 0;
      } else {
        String[] fraction = split(dataString, '/');
        if (fraction.length == 2) {
          float num = float(trim(fraction[0]));
          float den = float(trim(fraction[1]));
          if (den != 0) {
            iDistance = int(num / den); 
          }
        }
      }
      
      // SYNC & TRAIL CONTROL
      if (iAngle >= 0 && iAngle <= 180) {
        if (iAngle > lastAngle) {
          for (int i = iAngle; i <= min(iAngle + 3, 180); i++) {
            targetDetected[i] = false;
          }
        } else if (iAngle < lastAngle) {
          for (int i = iAngle; i >= max(iAngle - 3, 0); i--) {
            targetDetected[i] = false;
          }
        }
      }

      if ((lastAngle == 165 && iAngle == 164) || (lastAngle == 15 && iAngle == 16)) {
        for (int m = 0; m <= 180; m++) {
          targetDetected[m] = false;
        }
      }
      lastAngle = iAngle; 

      // Save tracking target
      if (iAngle >= 0 && iAngle <= 180) {
        // FIXED: Removed the angle check that blocked target updates between 75 and 105 degrees
        if (iDistance >= 2 && iDistance < 40) {
          if (!targetDetected[iAngle]) {
            if (recentTargets[0] != iAngle && recentTargets[1] != iAngle) {
              recentTargets[logIndex] = iAngle;
              logIndex = (logIndex + 1) % 3;
            }
          }
          targetDetected[iAngle] = true;
          targetDistances[iAngle] = iDistance;
        } else {
          targetDetected[iAngle] = false;
        }
      }
    } catch (Exception e) {
      println("Error parsing data packet: " + data);
    }
  }
}

void drawLoadingScreen() {
  background(0); 
  if (frameCount % 2 == 0 && loadProgress < 100) {
    loadProgress++;
  }

  boolean triggerGlitch = (loadProgress >= 45 && loadProgress <= 55);
  float shakeX = 0, shakeY = 0;
  if (triggerGlitch) {
    shakeX = random(-15, 15);
    shakeY = random(-5, 5);
  }

  pushMatrix();
  if (triggerGlitch) {
    translate(shakeX, shakeY);
    if (random(10) > 4) fill(200, 230, 255); 
    else fill(31, 150, 245);
  } else {
    translate(0, 0);
    fill(31, 150, 245);
  }

  textAlign(CENTER, CENTER);
  textSize(32); 
  if (triggerGlitch && random(10) > 7) {
    text("SYSTEM ERROR // RETRYING...", width / 2, height / 2 - 40);
  } else {
    text("STARTING RADAR SYSTEM...", width / 2, height / 2 - 40);
  }

  textSize(64); 
  text(loadProgress + "%", width / 2, height / 2 + 30);
  popMatrix();

  pushMatrix();
  if (triggerGlitch) translate(shakeX, shakeY);
  stroke(31, 150, 245, 100);
  strokeWeight(2);
  noFill();
  rect(width / 2 - 150, height / 2 + 90, 300, 20); 
  
  fill(31, 150, 245);
  noStroke();
  float barWidth = map(loadProgress, 0, 100, 0, 296);
  rect(width / 2 - 148, height / 2 + 92, barWidth, 16);
  popMatrix();

  if (loadProgress >= 100) {
    isLoading = false;
    textAlign(LEFT); 
  }
}

void drawRadar() {
  pushMatrix();
  translate(width / 2, height - height * 0.074);
  noFill();
  strokeWeight(2);
  stroke(31, 150, 245, 180);
  
  float r1 = width - width * 0.0625;
  float r2 = width - width * 0.27;
  float r3 = width - width * 0.479;
  float r4 = width - width * 0.687;
  
  arc(0, 0, r1, r1, PI, TWO_PI);
  arc(0, 0, r2, r2, PI, TWO_PI);
  arc(0, 0, r3, r3, PI, TWO_PI);
  arc(0, 0, r4, r4, PI, TWO_PI);
  
  strokeWeight(1);
  for (int a = 180; a <= 360; a += 2) {
    float xOuter = (r1/2) * cos(radians(a));
    float yOuter = (r1/2) * sin(radians(a));
    float lengthTick = (a % 10 == 0) ? 12 : 5;
    float xInner = (r1/2 - lengthTick) * cos(radians(a));
    float yInner = (r1/2 - lengthTick) * sin(radians(a));
    stroke(31, 150, 245, 120);
    line(xOuter, yOuter, xInner, yInner);
  }

  strokeWeight(2);
  stroke(31, 150, 245, 150);
  line(-width / 2, 0, width / 2, 0);
  line(0, 0, (-width / 2) * cos(radians(30)), (-width / 2) * sin(radians(30)));
  line(0, 0, (-width / 2) * cos(radians(60)), (-width / 2) * sin(radians(60)));
  line(0, 0, (-width / 2) * cos(radians(90)), (-width / 2) * sin(radians(90)));
  line(0, 0, (-width / 2) * cos(radians(120)), (-width / 2) * sin(radians(120)));
  line(0, 0, (-width / 2) * cos(radians(150)), (-width / 2) * sin(radians(150)));
  popMatrix();
}

void drawHUDAccents() {
  stroke(31, 150, 245, 100);
  strokeWeight(2);
  noFill();
  
  int gap = 20;
  int len = 30;
  
  rect(gap, gap, len, 2); rect(gap, gap, 2, len);
  rect(width - gap - len, gap, len, 2); rect(width - gap, gap, 2, len);
  rect(gap, height - gap, len, 2); rect(gap, height - gap - len, 2, len);
  rect(width - gap - len, height - gap, len, 2); rect(width - gap, height - gap - len, 2, len);
  
  stroke(31, 150, 245, 50);
  line(40, height/2, 90, height/2);
  line(width - 90, height/2, width - 40, height/2);
}

void drawSidebarMatrix() {
  fill(31, 150, 245, 180);
  textAlign(LEFT);
  
  textSize(13);
  text("=== MATRIX MONITOR ===", 35, 60);
  textSize(12);
  text("SYS_MODE: SCAN_ACTIVE", 35, 85);
  text("FREQ_RATE: 4.85 GHz", 35, 105);
  text("GRID_REF: 30.254.12", 35, 125);
  text("SWEEP: " + (forwardSweep ? "FWD_SECTOR" : "REV_SECTOR"), 35, 145);
  
  textAlign(LEFT);
  textSize(13);
  text("=== RECENT THREATS ===", width - 195, 60);
  textSize(12);
  
  for (int i = 0; i < 3; i++) {
    int logVal = recentTargets[i];
    String threatString = (logVal == -1) ? "---" : "TRK-0" + (i+1) + " // ANG: " + logVal + "°";
    text(threatString, width - 195, 85 + (i * 20));
  }
}

void drawObject() {
  pushMatrix();
  translate(width / 2, height - height * 0.074);
  
  for (int angleIdx = 0; angleIdx <= 180; angleIdx++) {
    if (targetDetected[angleIdx]) {
      float targetRange = targetDistances[angleIdx] * ((height - height * 0.1666) * 0.025);
      float displayX = targetRange * cos(radians(angleIdx));
      float displayY = -targetRange * sin(radians(angleIdx));
      
      boolean closeProximity = (targetDistances[angleIdx] < 20);
      if (closeProximity) {
        if (frameCount % 10 < 5) stroke(255, 15, 15);
        else stroke(255, 100, 100);
      } else {
        stroke(245, 200, 15);
      }
      
      // Contact core target point indicator
      strokeWeight(10);
      point(displayX, displayY);
    }
  }
  popMatrix();
}

void drawLine() {
  pushMatrix();
  strokeWeight(4);
  stroke(30, 180, 250);
  translate(width / 2, height - height * 0.074);
  line(0, 0, (height - height * 0.12) * cos(radians(iAngle)), -(height - height * 0.12) * sin(radians(iAngle)));
  popMatrix();
}

void drawText() {
  pushMatrix();
  if (iDistance > 40 || iDistance == 0) {
    noObject = "Out of Range";
  } else {
    noObject = "In Range";
  }
  fill(0, 0, 0);
  noStroke();
  rect(0, height - height * 0.0648, width, height);
  
  stroke(31, 150, 245, 80);
  strokeWeight(2);
  line(0, height - height * 0.0648, width, height - height * 0.0648);
  
  fill(31, 150, 245);
  textAlign(LEFT);
  textSize(25);
  text("10cm", width - width * 0.3854, height - height * 0.0833);
  text("20cm", width - width * 0.281, height - height * 0.0833);
  text("30cm", width - width * 0.177, height - height * 0.0833);
  text("40cm", width - width * 0.0729, height - height * 0.0833);
  
  textSize(40);
  text("Angle: " + iAngle + " °", width - width * 0.48, height - height * 0.0277);
  text("Distance: ", width - width * 0.26, height - height * 0.0277);
  
  if (iDistance < 40 && iDistance > 0) {
    text(iDistance + " cm", width - width * 0.135, height - height * 0.0277);
  } else {
    text("--", width - width * 0.135, height - height * 0.0277);
  }
  
  textSize(25);
  fill(60, 180, 245);
  translate((width - width * 0.4994) + width / 2 * cos(radians(30)), (height - height * 0.0907) - width / 2 * sin(radians(30)));
  rotate(-radians(-60));
  text("30°", 0, 0);
  resetMatrix();
  translate((width - width * 0.503) + width / 2 * cos(radians(60)), (height - height * 0.0888) - width / 2 * sin(radians(60)));
  rotate(-radians(-30));
  text("60°", 0, 0);
  resetMatrix();
  translate((width - width * 0.507) + width / 2 * cos(radians(90)), (height - height * 0.0833) - width / 2 * sin(radians(90)));
  rotate(radians(0));
  text("90°", 0, 0);
  resetMatrix();
  translate(width - width * 0.513 + width / 2 * cos(radians(120)), (height - height * 0.07129) - width / 2 * sin(radians(120)));
  rotate(radians(-30));
  text("120°", 0, 0);
  resetMatrix();
  translate((width - width * 0.5104) + width / 2 * cos(radians(150)), (height - height * 0.0574) - width / 2 * sin(radians(150)));
  rotate(radians(-60));
  text("150°", 0, 0);
  popMatrix();
}
