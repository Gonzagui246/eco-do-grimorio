// Finalização do sonho da abertura: junta os quadros filmados no Godot e dá a eles cara de lembrança.
// Os quadros ficam na pasta quadros (sonho_0000.png em diante); as falas entram no jogo, como legenda.
#include "comum.jsx"
#include "rosto_mae.jsx"

var QUADROS = new File($.fileName).parent.fsName + "/quadros";
var L = 1280, A = 720, FPS = 24, DURA = 39;
var CHEGA = 5.6, OCO = 8.6, VAI = 30.2;                 // começo de cada plano (sonho.gd)
var VULTO = VAI + 4.3, FECHA = VAI + 5.5;

var io = new ImportOptions(new File(QUADROS + "/sonho_0000.png"));
io.sequence = true;
var filme = app.project.importFile(io);
filme.mainSource.conformFrameRate = FPS;
var comp = app.project.items.addComp("Sonho", L, A, 1, DURA, FPS);

function ajuste(nome, de, ate) {
    var s = comp.layers.addSolid([1, 1, 1], nome, L, A, 1);
    s.adjustmentLayer = true;
    s.inPoint = de; s.outPoint = ate;
    return s;
}

// imagem, com rastro de movimento e o coração batendo no enquadramento
var base = comp.layers.add(filme);
base.name = "Filmagem";
efeito(base, "ADBE Lumetri", {
    "Basic Correction/White Balance/Temperature": -16, "Basic Correction/Tone/Exposure": 0.42, "Basic Correction/Tone/Contrast": 14, "Basic Correction/Tone/Highlights": -22,
    "Basic Correction/Saturation": 82, "Creative/Adjustments/Faded Film": 16,
    "Creative/Adjustments/Shadow Tint": [0.40, 0.49, 0.60, 1], "Creative/Adjustments/Highlight Tint": [0.58, 0.50, 0.42, 1]
});
// na despedida, longa e parada, o quadro se aproxima dela bem devagar
var PERTO = 11;                                          // por cento, do começo ao fim da despedida
var APROXIMA = "z = time < " + VAI + " ? linear(time, " + OCO + ", " + VAI + ", 0, " + PERTO + ") : 0; ";
base.property("Scale").expression = APROXIMA +
    "b = 0; if (time > " + OCO + ") { f = (time - " + OCO + ") % 0.6; g = linear(time, " + OCO + ", " + FECHA + ", 0.3, 1.6); b = g * (Math.exp(-f * 14) + 0.6 * Math.exp(-Math.abs(f - 0.2) * 16)); } [101.5 + b + z, 101.5 + b + z]";

// halo: a mesma imagem borrada por cima, clareando
var halo = comp.layers.add(filme);
halo.name = "Halo";
halo.blendingMode = BlendingMode.SCREEN;
halo.property("Scale").expression = APROXIMA + "[101.5 + z, 101.5 + z]";
efeito(halo, "ADBE Gaussian Blur 2", {"Blurriness": 46, "Repeat Edge Pixels": 1});
chaves(halo.property("Opacity"), [[0, 52], [OCO, 40], [VAI, 46], [FECHA, 70]]);

// o ar quente treme enquanto eles fogem
var calor = ajuste("Ar quente", 0, OCO);
var td = efeito(calor, "ADBE Turbulent Displace", {"Amount": 5, "Size": 26, "Complexity": 2});
chaves(td.property("Evolution"), [[0, 0], [OCO, 2600]]);

// fumaça na frente da câmera
var f1 = comp.layers.addSolid([0, 0, 0], "Fumaça", L, A, 1);
f1.blendingMode = BlendingMode.SCREEN;
var fr = efeito(f1, "ADBE Fractal Noise", {"Contrast": 145, "Brightness": -30, "Complexity": 5});
fr.property("Transform").property("Uniform Scaling").setValue(0);
fr.property("Transform").property("Scale Width").setValue(420);
fr.property("Transform").property("Scale Height").setValue(190);
chaves(fr.property("Transform").property("Offset Turbulence"), [[0, [L, A / 2]], [DURA, [-L * 0.6, A / 2 - 260]]]);
chaves(fr.property("Evolution"), [[0, 0], [DURA, 1100]]);
efeito(f1, "ADBE Tint", {"Map Black To": [0, 0, 0, 1], "Map White To": [0.52, 0.31, 0.20, 1]});
chaves(f1.property("Opacity"), [[0, 50], [OCO - 0.1, 44], [OCO + 1.5, 15], [VAI, 18], [VULTO, 36]]);

// fagulhas perto da lente, só na fuga e quando ele fica sozinho
brasas(comp, 0, OCO, L * 0.55, A * 0.75, L * 0.55, 0.5);
brasas(comp, VAI, FECHA + 1, L * 0.5, A * 0.8, L * 0.5, 0.4);

// só o meio da lembrança é nítido
var borda = ajuste("Borda sem foco", 0, DURA);
efeito(borda, "ADBE Gaussian Blur 2", {"Blurriness": 20, "Repeat Edge Pixels": 1});
var mb = mascara(borda, L / 2, A * 0.52, L * 0.40, A * 0.44, 300);
mb.inverted = true;

efeito(ajuste("Vinheta", 0, DURA), "ec.stylize.ccvignette", {"Amount": 118, "Angle of View": 46});

// o rosto da mãe é o que ele não consegue lembrar: fica sem traços, na sombra
var some = ajuste("Rosto perdido", OCO, VAI);
efeito(some, "ADBE Gaussian Blur 2", {"Blurriness": 19, "Repeat Edge Pixels": 1});
efeito(some, "ADBE Lumetri", {"Basic Correction/Tone/Exposure": -0.75, "Basic Correction/Saturation": 75});
mascara(some, L / 2, A / 2, A * 0.44, A * 0.56, 150);
for (var k = 0; k < ROSTO.length; k++) {
    var r = ROSTO[k];                                   // sem suavizar: o rastreio já vem de 1/8 em 1/8 de segundo
    var z = 1.015 + PERTO / 100 * (r[0] - OCO) / (VAI - OCO);
    some.property("Position").setValueAtTime(r[0], [L / 2 + (r[1] - 0.5) * L * z, A / 2 + (r[2] + 0.30 * r[3] - 0.5) * A * z]);
    some.property("Scale").setValueAtTime(r[0], [r[3] * 100 * z, r[3] * 100 * z]);
}

// clarões que emendam os planos
function clarao(t, forca) {
    var c = comp.layers.addSolid([1, 0.50, 0.20], "Clarão", L, A, 1);
    c.blendingMode = BlendingMode.ADD;
    c.inPoint = t - 0.5; c.outPoint = t + 0.9;
    mascara(c, L * 0.75, A * 0.45, L * 0.55, A * 0.7, 420);
    chaves(c.property("Opacity"), [[t - 0.5, 0], [t, forca], [t + 0.9, 0]]);
}
clarao(CHEGA, 62);
clarao(OCO, 88);

efeito(ajuste("Grão", 0, DURA), "ADBE Noise2", {"Amount of Noise": 5, "Use Color Noise": 0});

// as pálpebras se fecham de medo; no escuro, um fio de luz pulsa quando a voz o chama
for (var i = 0; i < 2; i++) {
    var p = comp.layers.addSolid([0, 0, 0], i ? "Pálpebra de baixo" : "Pálpebra de cima", L * 1.4, A, 1);
    efeito(p, "ADBE Gaussian Blur 2", {"Blurriness": 70});
    var s = i ? 1 : -1, longe = A / 2 + s * A * 1.15, perto = A / 2 + s * A * 0.40, meio = A / 2 + s * A * 0.66;
    chaves(p.property("Position"), [[VULTO, [L / 2, longe]], [VULTO + 0.35, [L / 2, meio]], [VULTO + 0.75, [L / 2, A / 2 + s * A * 0.80]], [FECHA, [L / 2, perto]]]);
}
for (var g = 0; g < 2; g++) {                           // o fio e a claridade em volta dele
    var fio = comp.layers.addSolid(g ? [1, 0.55, 0.20] : [1, 0.84, 0.58], g ? "Claridade" : "Fio de luz", L, A, 1);
    fio.blendingMode = BlendingMode.ADD;
    fio.inPoint = FECHA;
    if (g) mascara(fio, L / 2, A / 2, 250, 40, 260); else mascara(fio, L / 2, A / 2, 210, 4, 10);
    efeito(fio, "ADBE Gaussian Blur 2", {"Blurriness": g ? 70 : 9});
    var f = g ? 1 : 0.95;
    chaves(fio.property("Opacity"), [[FECHA, 0], [FECHA + 0.9, 60 * f], [FECHA + 1.5, 22 * f], [FECHA + 2.2, 100 * f], [FECHA + 2.9, 0]]);
}

var preto = comp.layers.addSolid([0, 0, 0], "Abre do escuro", L, A, 1);
preto.outPoint = 2.6;
chaves(preto.property("Opacity"), [[0, 100], [0.6, 100], [2.6, 0]]);
