// Título do jogo sobre fundo preto (no jogo o preto some: o vídeo é somado à imagem).
// Roda no EffectCraft (effectcraft-cli script) e também no After Effects. Letras: EB Garamond, instalada no sistema.
#include "comum.jsx"

var L = 1280, A = 720, FPS = 24, DURA = 11.5;
var comp = app.project.items.addComp("Titulo", L, A, 1, DURA, FPS);

// Uma linha de letras douradas que sai do borrão, recebe um facho de luz e se desfaz como fumaça.
function linha(texto, fonte, corpo, espaco, y, entra, sai, brilho) {
    var camadas = [];
    for (var k = 0; k < 2; k++) {                       // 0 = clarão por trás, 1 = letra nítida
        var t = comp.layers.addText(texto);
        var d = t.property("Source Text").value;
        d.font = fonte; d.fontSize = corpo; d.tracking = espaco;
        d.fillColor = [1, 0.86, 0.62];
        d.justification = ParagraphJustification.CENTER_JUSTIFY;
        t.property("Source Text").setValue(d);
        t.property("Position").setValue([L / 2, y]);
        t.name = texto + (k ? "" : " (clarão)");
        t.inPoint = entra; t.outPoint = sai;
        chaves(t.property("Scale"), [[entra, [97, 97]], [sai, [102.5, 102.5]]]);
        if (k) {
            efeito(t, "ADBE Ramp", {"Start of Ramp": [L / 2, y - corpo * 0.75], "Start Color": [1, 0.93, 0.76, 1], "End of Ramp": [L / 2, y + corpo * 0.05], "End Color": [0.80, 0.50, 0.24, 1]});
            var f = efeito(t, "ec.generate.cclightsweep", {"Direction": -24, "Width": corpo * 0.7, "Sweep Intensity": 55, "Edge Intensity": 40, "Light Color": [1, 0.92, 0.75, 1]});
            chaves(f.property("Center"), [[entra + 1.0, [L * 0.2, y - corpo * 0.3]], [entra + 3.6, [L * 0.85, y - corpo * 0.3]]]);
            var b = efeito(t, "ADBE Gaussian Blur 2", {});
            chaves(b.property("Blurriness"), [[entra, 26], [entra + 1.5, 0], [sai - 1.1, 0], [sai, 18]]);
            chaves(t.property("Opacity"), [[entra, 0], [entra + 1.3, 100], [sai - 1.0, 100], [sai, 0]]);
        } else {
            efeito(t, "ADBE Fill", {"Color": [1, 0.46, 0.14, 1]});
            efeito(t, "ADBE Gaussian Blur 2", {"Blurriness": brilho});
            t.blendingMode = BlendingMode.ADD;
            chaves(t.property("Opacity"), [[entra, 0], [entra + 0.9, 95], [entra + 2.2, 45], [sai - 1.2, 40], [sai - 0.4, 80], [sai, 0]]);
        }
        var n = efeito(t, "ADBE Turbulent Displace", {"Size": 42, "Complexity": 3});
        chaves(n.property("Amount"), [[entra, 55], [entra + 1.6, 0], [sai - 1.2, 0], [sai, 75]]);
        chaves(n.property("Evolution"), [[entra, 0], [sai, 300]]);
        camadas.push(t);
    }
    return camadas;
}

// fumaça iluminada por baixo, só em volta das letras
var fumaca = comp.layers.addSolid([0, 0, 0], "Fumaça", L, A, 1);
var fr = efeito(fumaca, "ADBE Fractal Noise", {"Contrast": 130, "Brightness": -34, "Complexity": 5});
var tr = fr.property("Transform");
tr.property("Uniform Scaling").setValue(0);
tr.property("Scale Width").setValue(260);
tr.property("Scale Height").setValue(120);
chaves(tr.property("Offset Turbulence"), [[0, [L / 2, A / 2 + 120]], [DURA, [L / 2 + 90, A / 2 - 90]]]);
chaves(fr.property("Evolution"), [[0, 0], [DURA, 420]]);
efeito(fumaca, "ADBE Tint", {"Map Black To": [0, 0, 0, 1], "Map White To": [0.62, 0.27, 0.09, 1]});
mascara(fumaca, L / 2, A * 0.52, 470, 150, 190);
chaves(fumaca.property("Opacity"), [[0, 0], [1.6, 46], [DURA - 1.8, 38], [DURA, 0]]);

linha("Lio", "EBGaramond-Regular", 190, 60, 372, 0.2, 7.2, 34);
linha("A Verdade Esquecida", "EBGaramond-Italic", 46, 90, 446, 1.3, 7.2, 16);
linha("O Chamado", "EBGaramond-Regular", 92, 60, 372, 7.4, DURA, 24);
linha("Capítulo 1", "EBGaramond-Italic", 34, 120, 284, 7.2, DURA, 12);

brasas(comp, 0, DURA, L / 2, A * 0.80, 480, 0.35);
