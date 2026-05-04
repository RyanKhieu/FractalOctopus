// ============================================================
//  FRACTAL OCTOPUS  –  Java Processing
//  Tentacles are thick sinuous tubes whose EDGES are drawn
//  with recursive fractal fringe (like Mandelbrot boundary).
//  Controls:
//    Mouse wheel  → zoom toward cursor
//    Click + drag → pan
//    R            → reset
//    +/-          → more / fewer fractal detail iterations
// ============================================================

// ── View ─────────────────────────────────────────────────────
float zoom   = 1.0;
float panX   = 0, panY = 0;
float dsx, dsy, dpx, dpy;
boolean drag = false;

int detailDepth = 2;   // fractal edge recursion (4-9)

// ── Palette ──────────────────────────────────────────────────
color[] pal = new color[256];

// ── Tentacle data ────────────────────────────────────────────
int   N     = 8;
PVector[][] spines  = new PVector[N][4];
float[]    twistDir = new float[N];
int[]      tseed    = new int[N];
float[]    tthick   = new float[N];

float bodyR = 85;

// ─────────────────────────────────────────────────────────────
void setup() {
  size(1200, 750);
  colorMode(HSB, 360, 100, 100, 100);
  buildPalette();
  randomSeed(7);
  initTentacles();
}

void buildPalette() {
  for (int i = 0; i < 256; i++) {
    float t = i / 255.0;
    if (t < 0.25) {
      pal[i] = color(lerp(225,215, t/0.25), lerp(90,100,t/0.25), lerp(35,85,t/0.25), 100);
    } else if (t < 0.5) {
      float u=(t-0.25)/0.25;
      pal[i] = color(lerp(215,195,u), lerp(100,25,u), lerp(85,100,u), 100);
    } else if (t < 0.7) {
      float u=(t-0.5)/0.2;
      pal[i] = color(lerp(50,38,u), lerp(15,95,u), lerp(100,100,u), 100);
    } else {
      float u=(t-0.7)/0.3;
      pal[i] = color(lerp(38,18,u), lerp(95,100,u), lerp(100,55,u), 100);
    }
  }
}

void initTentacles() {
  for (int i = 0; i < N; i++) {
    tseed[i]    = (int)random(9999);
    twistDir[i] = (i % 2 == 0) ? 1 : -1;
    tthick[i]   = random(28, 42);

    float rootAng = map(i, 0, N-1, PI*0.08, PI*0.92);
    float rx = cos(rootAng) * bodyR * 0.88;
    float ry = sin(rootAng) * bodyR * 0.82;

    float len1 = random(160, 230);
    float len2 = random(100, 170);
    float curl  = twistDir[i] * random(PI*0.3, PI*0.65);

    spines[i][0] = new PVector(rx, ry);

    float outAng = rootAng + twistDir[i] * 0.15;
    spines[i][1] = new PVector(
      rx + cos(outAng) * len1,
      ry + sin(outAng) * len1 * 1.1
    );

    float midAng = outAng + curl * 0.6;
    spines[i][2] = new PVector(
      spines[i][1].x + cos(midAng) * len2,
      spines[i][1].y + sin(midAng) * len2
    );

    float tipAng = midAng + curl * 0.5;
    spines[i][3] = new PVector(
      spines[i][2].x + cos(tipAng) * random(60, 110),
      spines[i][2].y + sin(tipAng) * random(60, 110)
    );
  }
}

// ─────────────────────────────────────────────────────────────
void draw() {
  drawBG();
  pushMatrix();
    translate(width/2 + panX, height/2 + panY);
    scale(zoom);

    for (int i = 0; i < N; i++) drawTentacle(i);
    drawBody();
  popMatrix();
  drawHUD();
}

void drawBG() {
  for (int y = 0; y < height; y++) {
    float t = (float)y / height;
    stroke(lerpColor(color(44,65,100,100), color(20,88,50,100), t));
    line(0, y, width, y);
  }
  noStroke();
}

// ─────────────────────────────────────────────────────────────
void drawTentacle(int idx) {
  randomSeed(tseed[idx]);
  PVector[] sp = spines[idx];
  float maxThick = tthick[idx];

  int STEPS = 60;
  PVector[] pts = new PVector[STEPS+1];
  for (int s = 0; s <= STEPS; s++) {
    pts[s] = bezierPoint4(sp[0], sp[1], sp[2], sp[3], s/(float)STEPS);
  }

  // ── 1. Filled tube ───────────────────────────────────────
  noStroke();
  for (int s = 0; s <= STEPS; s++) {
    float t     = s / (float)STEPS;
    float thick = maxThick * (1 - t*0.78);
    int pidx = (int)constrain(t * 0.45 * 255, 0, 254);
    fill(pal[pidx]);
    ellipse(pts[s].x, pts[s].y, thick*2, thick*2);
  }

  // ── 2. Suckers ───────────────────────────────────────────
  for (int s = 3; s <= STEPS-2; s += 4) {
    float t     = s / (float)STEPS;
    float thick = maxThick * (1 - t*0.78);
    if (thick < 5) continue;

    PVector pos  = pts[s];
    PVector tang = PVector.sub(pts[min(s+1,STEPS)], pts[max(s-1,0)]);
    tang.normalize();
    PVector norm = new PVector(-tang.y, tang.x);
    float sr = thick * 0.38;
    PVector sp2 = PVector.add(pos, PVector.mult(norm, thick*0.6));

    noFill(); strokeWeight(sr*0.35);
    stroke(215, 70, 95, 80);
    ellipse(sp2.x, sp2.y, sr*2, sr*2);
    noStroke();
    fill(225, 90, 20, 90);
    ellipse(sp2.x, sp2.y, sr, sr);
    fill(200, 20, 100, 60);
    ellipse(sp2.x - sr*0.2, sp2.y - sr*0.2, sr*0.4, sr*0.4);
  }

  // ── 3. Fractal fringe on edges ───────────────────────────
  int FSTEPS = 28;
  for (int s = 0; s <= FSTEPS; s++) {
    float t     = s / (float)FSTEPS;
    float thick = maxThick * (1 - t*0.78);
    if (thick < 3) continue;

    PVector pos  = bezierPoint4(sp[0], sp[1], sp[2], sp[3], t);
    float tt  = constrain(t + 0.02, 0, 1);
    float tb  = constrain(t - 0.02, 0, 1);
    PVector ahead  = bezierPoint4(sp[0], sp[1], sp[2], sp[3], tt);
    PVector behind = bezierPoint4(sp[0], sp[1], sp[2], sp[3], tb);
    PVector tang   = PVector.sub(ahead, behind);
    tang.normalize();
    PVector norm = new PVector(-tang.y, tang.x);

    int pidx = (int)constrain((tthick[idx]/42.0*0.3 + t*0.7) * 255, 0, 254);
    color edgeCol = pal[pidx];
    float fringeLen = thick * 1.1;

    PVector edgeA = PVector.add(pos, PVector.mult(norm,  thick));
    PVector edgeB = PVector.add(pos, PVector.mult(norm, -thick));

    pushMatrix();
      translate(edgeA.x, edgeA.y);
      fractalFringe(0, 0, norm.x*fringeLen, norm.y*fringeLen,
                    detailDepth, fringeLen, edgeCol, t);
    popMatrix();

    pushMatrix();
      translate(edgeB.x, edgeB.y);
      fractalFringe(0, 0, -norm.x*fringeLen, -norm.y*fringeLen,
                    detailDepth, fringeLen, edgeCol, t);
    popMatrix();
  }

  // ── 4. Center highlight ──────────────────────────────────
  noFill();
  for (int s = 0; s < STEPS; s++) {
    float t = s / (float)STEPS;
    float thick = maxThick * (1 - t*0.78);
    strokeWeight(thick * 0.22);
    stroke(200, 25, 100, 28);
    line(pts[s].x, pts[s].y, pts[s+1].x, pts[s+1].y);
  }
}

// ─────────────────────────────────────────────────────────────
void fractalFringe(float x1, float y1, float x2, float y2,
                   int depth, float rootLen, color c, float tPos) {

  float segLen = dist(x1, y1, x2, y2);
  float sw = max(map(depth, 0, detailDepth, 0.3, segLen*0.20), 0.3);

  float frac = (float)(detailDepth - depth) / detailDepth;
  int pidx = (int)constrain((tPos*0.5 + frac*0.5)*255, 0, 254);
  color col = pal[pidx];

  strokeWeight(sw);
  stroke(hue(col), saturation(col), brightness(col), 85);
  line(x1, y1, x2, y2);

  if (depth <= 0) {
    noStroke();
    fill(hue(col), saturation(col)*0.6, 100, 80);
    ellipse(x2, y2, sw*2.2, sw*2.2);
    return;
  }

  float dx  = x2 - x1;
  float dy  = y2 - y1;
  float ang = atan2(dy, dx);
  float n   = noise(x2*0.015, y2*0.015, depth) - 0.5;
  float childLen = segLen * 0.62;
  float spread   = 0.38 + abs(n)*0.25;

  fractalFringe(x2, y2,
    x2+cos(ang-spread)*childLen, y2+sin(ang-spread)*childLen,
    depth-1, rootLen, col, tPos);

  fractalFringe(x2, y2,
    x2+cos(ang+spread)*childLen, y2+sin(ang+spread)*childLen,
    depth-1, rootLen, col, tPos);

  if (depth >= 3) {
    fractalFringe(x2, y2,
      x2+cos(ang+n*0.5)*childLen*0.55,
      y2+sin(ang+n*0.5)*childLen*0.55,
      depth-2, rootLen, col, tPos);
  }
}

// ─────────────────────────────────────────────────────────────
PVector bezierPoint4(PVector p0, PVector p1,
                     PVector p2, PVector p3, float t) {
  float mt = 1-t;
  return new PVector(
    mt*mt*mt*p0.x + 3*mt*mt*t*p1.x + 3*mt*t*t*p2.x + t*t*t*p3.x,
    mt*mt*mt*p0.y + 3*mt*mt*t*p1.y + 3*mt*t*t*p2.y + t*t*t*p3.y
  );
}

// ─────────────────────────────────────────────────────────────
void drawBody() {
  for (int r = (int)(bodyR*1.7); r > bodyR; r -= 3) {
    float t = map(r, bodyR, bodyR*1.7, 1, 0);
    fill(220, 80, 55, t*25); noStroke();
    ellipse(0, 0, r*2, r*1.75);
  }
  noStroke();
  for (int r = (int)bodyR; r > 0; r -= 2) {
    float t = (float)r/bodyR;
    fill(lerpColor(color(215,95,98), color(228,55,28), t));
    ellipse(0, 0, r*2, r*1.82);
  }
  fill(195, 25, 100, 35);
  ellipse(-bodyR*0.22, -bodyR*0.28, bodyR*0.95, bodyR*0.55);
  drawEye(-bodyR*0.31, -bodyR*0.08);
  drawEye( bodyR*0.31, -bodyR*0.08);
  fill(212, 88, 38); noStroke();
  ellipse(0, bodyR*0.87, 20, 32);
  fill(215, 55, 68);
  ellipse(0, bodyR*0.84, 12, 20);
}

void drawEye(float ex, float ey) {
  fill(0,0,100); noStroke(); ellipse(ex,ey,28,21);
  fill(212,90,82); ellipse(ex,ey,17,14);
  fill(0,0,6); rect(ex-8,ey-3,16,7,3);
  fill(0,0,100,75); ellipse(ex+4,ey-3,5,4);
}

void drawHUD() {
  colorMode(RGB,255);
  fill(0,0,0,140); noStroke(); rect(10,10,285,92,8);
  fill(255,195,60); textSize(13); textAlign(LEFT);
  text("Fractal Octopus",20,30);
  fill(215,215,215); textSize(11);
  text("Scroll: zoom   |   Drag: pan   |   R: reset",20,50);
  text("+/-: fringe detail  (current: "+detailDepth+")",20,68);
  text("Zoom: "+nf(zoom,1,2)+"x",20,87);
  colorMode(HSB,360,100,100,100);
}

void mouseWheel(MouseEvent e) {
  float f=(e.getCount()<0)?1.13:0.885;
  float mx=mouseX-width/2, my=mouseY-height/2;
  panX=mx+(panX-mx)*f; panY=my+(panY-my)*f;
  zoom=constrain(zoom*f,0.05,100);
}
void mousePressed()  { drag=true; dsx=mouseX; dsy=mouseY; dpx=panX; dpy=panY; }
void mouseDragged()  { if(drag){ panX=dpx+(mouseX-dsx); panY=dpy+(mouseY-dsy); } }
void mouseReleased() { drag=false; }
void keyPressed() {
  if(key=='r'||key=='R'){zoom=1;panX=0;panY=0;}
  if(key=='+'||key=='=') detailDepth=min(detailDepth+1,9);
  if(key=='-')           detailDepth=max(detailDepth-1,2);
}
