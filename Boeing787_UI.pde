import processing.serial.*;
import java.util.Calendar; 

Serial myPort;
float rawPitch, rawRoll, yaw, temperature;
float smoothPitch, smoothRoll, smoothYaw;
float smoothFactor = 0.1; 

float currentSpeed = 300;
float currentAlt = 30000;
float currentVS = 800;

int centerX = 400;
int centerY = 350;

void setup() {
  size(800, 800, P2D);
  smooth(8);
  
  try {
    String portName = "/dev/ttyUSB0"; 
    myPort = new Serial(this, portName, 115200);
    myPort.bufferUntil('\n');
  } catch (Exception e) {
    println("Serial Port ချိတ်ဆက်၍မရပါ။ Simulator Mode ဖြင့်သာ ပြသပါမည်။");
  }
  
  textFont(createFont("Arial Bold", 18));
}

void draw() {
  background(0); 
  
  // Smoothing Logic
  smoothPitch = lerp(smoothPitch, rawPitch, smoothFactor);
  smoothRoll = lerp(smoothRoll, rawRoll, smoothFactor);
  float yawDiff = yaw - smoothYaw;
  if (yawDiff > 180) smoothYaw += 360;
  else if (yawDiff < -180) smoothYaw -= 360;
  smoothYaw = lerp(smoothYaw, yaw, smoothFactor);
  if (smoothYaw >= 360) smoothYaw -= 360;
  if (smoothYaw < 0) smoothYaw += 360;

  drawHorizon();
  drawMasks();
  drawCenterSymbols();
  drawBankIndicator();
  drawSpeedTape();
  drawAltitudeTape();
  drawVSI();
  
  // ဒိုင်ခွက်အသစ် ထည့်သွင်းခြင်း
  drawTemperatureDial(); 
  drawTime(); 
  drawCompass();
  drawTexts();
}

// --- Temperature Dial (ဒေါင်လိုက် ဒိုင်ခွက်ပုံစံ) ---
void drawTemperatureDial() {
  int xPos = 40;  // ဘယ်ဘက်အစွန်မှာ ထားပါမယ်
  int yPos = 250;
  int dialW = 20;
  int dialH = 200;

  // Dial Background
  fill(40);
  stroke(150);
  strokeWeight(1);
  rect(xPos, yPos, dialW, dialH, 5);

  // Ticks (အမှတ်အသားများ)
  stroke(255);
  textAlign(RIGHT, CENTER);
  textSize(12);
  for (int i = 0; i <= 100; i += 20) {
    float yTick = map(i, 0, 100, yPos + dialH, yPos);
    line(xPos + dialW, yTick, xPos + dialW + 5, yTick);
    fill(200);
    text(i, xPos - 5, yTick);
  }

  // Temperature Bar (အပူချိန်ပြမျဉ်း)
  float barH = map(temperature, 0, 100, 0, dialH);
  barH = constrain(barH, 0, dialH); // Scale ထက်ကျော်မသွားအောင်
  
  noStroke();
  // အပူချိန်များရင် အနီရောင်ပြောင်းမည့် logic
  if (temperature > 50) fill(255, 50, 50); 
  else fill(50, 255, 50);
  
  rect(xPos + 2, yPos + dialH - barH, dialW - 4, barH, 2);

  // Label
  fill(255);
  textAlign(CENTER, BOTTOM);
  textSize(14);
  text("TEMP", xPos + dialW/2, yPos - 10);
  
  // Digital Value
  textAlign(CENTER, TOP);
  text(nf(temperature, 1, 1) + "°C", xPos + dialW/2, yPos + dialH + 10);
}

void drawTime() {
  int h = hour();
  int m = minute();
  int s = second();
  
  // Digital Clock Format (HH:MM:SS)
  String timeStr = nf(h, 2) + ":" + nf(m, 2) + ":" + nf(s, 2);
  
  fill(0, 255, 255); // Cyan color (Boeing style for time/data)
  textAlign(LEFT, BOTTOM);
  textSize(16);
  
  // Speed Tape ရဲ့ အောက်နား (ဘယ်ဘက်အောက်) မှာ ပြပါမည်
  text("UTC  " + timeStr, 80, 650); 
}

// --- ကျန်ရှိသော Function များ (မူလအတိုင်း) ---

void drawHorizon() {
  pushMatrix();
  translate(centerX, centerY);
  rotate(radians(smoothRoll * 1.5));
  float pitchScale = 6.0; 
  float yShift = smoothPitch * pitchScale;
  translate(0, yShift);
  noStroke();
  fill(30, 130, 230); rect(-width, -height*2, width*2, height*2);
  fill(110, 50, 20); rect(-width, 0, width*2, height*2);
  stroke(255); strokeWeight(3); line(-width, 0, width, 0);
  strokeWeight(2); textAlign(CENTER, CENTER);
  for (int i = -60; i <= 60; i += 10) {
    if (i == 0) continue;
    float y = -i * pitchScale;
    int lineWidth = (i % 20 == 0) ? 60 : 30;
    line(-lineWidth, y, lineWidth, y);
    fill(255); text(abs(i), lineWidth + 25, y); text(abs(i), -lineWidth - 25, y);
  }
  popMatrix();
}

void drawMasks() {
  fill(0); noStroke();
  rect(0, 0, width, 150); rect(0, 550, width, height - 550);
  rect(0, 0, 220, height); rect(580, 0, width - 580, height);
  noFill(); stroke(0); strokeWeight(30);
  rect(205, 135, 390, 430, 30); 
}

void drawCenterSymbols() {
  stroke(255, 0, 255); strokeWeight(3);
  line(centerX - 40, centerY, centerX + 40, centerY);
  line(centerX, centerY - 40, centerX, centerY + 40);
  stroke(255); strokeWeight(2); fill(0);
  rect(centerX - 80, centerY - 5, 40, 10);
  line(centerX - 40, centerY, centerX - 15, centerY);
  rect(centerX + 40, centerY - 5, 40, 10);
  line(centerX + 40, centerY, centerX + 15, centerY);
  rect(centerX - 3, centerY - 3, 6, 6);
}

void drawBankIndicator() {
  pushMatrix(); translate(centerX, centerY);
  noFill(); stroke(255); strokeWeight(2);
  arc(0, 0, 360, 360, radians(210), radians(330));
  for (int angle = -60; angle <= 60; angle += 10) {
    pushMatrix(); rotate(radians(angle));
    line(0, -180, 0, -190); popMatrix();
  }
  rotate(radians(smoothRoll));
  fill(255); noStroke(); triangle(0, -180, -10, -165, 10, -165);
  popMatrix();
}

void drawSpeedTape() {
  int xStart = 80; int w = 110;
  fill(70, 70, 70); noStroke(); rect(xStart, 150, w, 400);
  stroke(255); fill(255); textAlign(RIGHT, CENTER);
  for (int s = (int)currentSpeed - 60; s <= (int)currentSpeed + 60; s += 10) {
    if (s < 0) continue;
    float y = centerY - (s - currentSpeed) * 4.0;
    if (y > 150 && y < 550) {
      if (s % 20 == 0) { line(xStart + w - 15, y, xStart + w, y); text(s, xStart + w - 25, y); }
      else line(xStart + w - 10, y, xStart + w, y);
    }
  }
  fill(0); stroke(255); strokeWeight(2);
  beginShape(); vertex(xStart, centerY-25); vertex(xStart+w-15, centerY-25); vertex(xStart+w, centerY); vertex(xStart+w-15, centerY+25); vertex(xStart, centerY+25); endShape(CLOSE);
  fill(255); textAlign(CENTER, CENTER); textSize(22); text(nfc((int)currentSpeed), xStart + w/2 - 5, centerY); textSize(18);
}

void drawAltitudeTape() {
  int xStart = 610; int w = 110;
  fill(70, 70, 70); noStroke(); rect(xStart, 150, w, 400);
  stroke(255); fill(255); textAlign(LEFT, CENTER);
  for (int a = (int)currentAlt - 1000; a <= (int)currentAlt + 1000; a += 100) {
    float y = centerY - (a - currentAlt) * 0.15;
    if (y > 150 && y < 550) {
      if (a % 200 == 0) { line(xStart, y, xStart + 15, y); text(a, xStart + 25, y); }
      else line(xStart, y, xStart + 10, y);
    }
  }
  fill(0); stroke(255); strokeWeight(2);
  beginShape(); vertex(xStart+w, centerY-25); vertex(xStart+15, centerY-25); vertex(xStart, centerY); vertex(xStart+15, centerY+25); vertex(xStart+w, centerY+25); endShape(CLOSE);
  fill(255); textAlign(CENTER, CENTER); textSize(22); text(nfc((int)currentAlt), xStart + w/2 + 5, centerY); textSize(18);
}

void drawVSI() {
  int xStart = 730;
  fill(50); noStroke();
  beginShape(); vertex(xStart, 200); vertex(xStart + 50, 250); vertex(xStart + 50, 450); vertex(xStart, 500); endShape(CLOSE);
  stroke(255); fill(255); textAlign(LEFT, CENTER);
  for (int i = -6; i <= 6; i += 1) {
    if (i == 0) continue;
    float y = centerY - (i * 25);
    line(xStart, y, xStart + 8, y);
    if (abs(i)==1 || abs(i)==2 || abs(i)==6) text(abs(i), xStart + 15, y);
  }
  line(xStart, centerY, xStart + 15, centerY);
  strokeWeight(3); float pointerY = centerY - (currentVS / 1000.0) * 25;
  line(xStart, centerY, xStart + 20, pointerY);
}

void drawCompass() {
  pushMatrix(); translate(centerX, centerY + 400);
  fill(50, 50, 50, 200); noStroke(); arc(0, 0, 300, 300, PI, TWO_PI);
  rotate(radians(-smoothYaw));
  stroke(255); fill(255); textAlign(CENTER, TOP);
  for (int i = 0; i < 360; i += 10) {
    pushMatrix(); rotate(radians(i));
    if (i % 30 == 0) { line(0, -150, 0, -130); text((i == 0) ? 36 : i / 10, 0, -125); }
    else line(0, -150, 0, -140);
    popMatrix();
  }
  popMatrix();
  fill(255); noStroke(); triangle(centerX, 640, centerX - 10, 625, centerX + 10, 625);
}

void drawTexts() {
  fill(0, 255, 0); textAlign(CENTER, TOP); text("CMD", centerX, 80);
  textAlign(LEFT, TOP); text("ILSID\nDME --", 220, 100);
  textAlign(RIGHT, TOP); text("RADIO 1450", 580, 100);
  fill(255, 0, 255); textAlign(LEFT, BOTTOM); text(".85", 80, 140);
  fill(255); text(".820", 80, 580);
  fill(255, 0, 255); textAlign(RIGHT, BOTTOM); text("31000", 720, 140);
  fill(0, 255, 0); textAlign(RIGHT, TOP); text("BARO\n1450", 680, 560);
  text("STD\n29.86 IN", 720, 650);
  textAlign(LEFT, TOP); text("CRS 107\nHDG 167", 220, 560);
}

void serialEvent(Serial myPort) {
  try {
    String myString = myPort.readStringUntil('\n');
    if (myString != null) {
      myString = trim(myString);
      String[] data = split(myString, ',');
      if (data.length >= 3) {
        rawPitch = float(data[0]);
        rawRoll  = float(data[1]);
        yaw      = float(data[2]); 
        if(data.length == 4) temperature = float(data[3]);
      }
    }
  } catch (Exception e) {}
}
