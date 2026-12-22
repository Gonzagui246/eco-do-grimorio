// Atalhos usados pelos roteiros de finalização.

// Acrescenta um efeito e ajusta os parâmetros pelo nome; "Grupo/Nome" entra em subgrupos.
function efeito(camada, id, ajustes) {
    var e = camada.property("Effects").addProperty(id);
    for (var n in ajustes) {
        var p = e, partes = n.split("/");
        for (var i = 0; i < partes.length; i++) p = p.property(partes[i]);
        p.setValue(ajustes[n]);
    }
    return e;
}

// Quadros-chave [tempo, valor] com partida e chegada macias.
function chaves(prop, lista) {
    for (var i = 0; i < lista.length; i++) prop.setValueAtTime(lista[i][0], lista[i][1]);
    try {
        var n = prop.value instanceof Array && prop.propertyValueType !== PropertyValueType.TwoD_SPATIAL && prop.propertyValueType !== PropertyValueType.COLOR ? prop.value.length : 1;
        for (var k = 1; k <= prop.numKeys; k++) {
            var es = [];
            for (var j = 0; j < n; j++) es.push(new KeyframeEase(0, 33));
            prop.setTemporalEaseAtKey(k, es, es);
        }
    } catch (x) {}
}

// Máscara oval com borda bem macia.
function mascara(camada, cx, cy, rx, ry, pena) {
    var s = new Shape(), k = 0.5523;
    s.vertices = [[cx, cy - ry], [cx + rx, cy], [cx, cy + ry], [cx - rx, cy]];
    s.inTangents = [[-rx * k, 0], [0, -ry * k], [rx * k, 0], [0, ry * k]];
    s.outTangents = [[rx * k, 0], [0, ry * k], [-rx * k, 0], [0, -ry * k]];
    s.closed = true;
    var m = camada.property("Masks").addProperty("Mask");
    m.property("Mask Path").setValue(s);
    m.property("Mask Feather").setValue([pena, pena]);
    return m;
}

// Brasas que sobem devagar.
function brasas(comp, de, ate, x, y, largo, taxa) {
    var s = comp.layers.addSolid([0, 0, 0], "Brasas", comp.width, comp.height, 1);
    s.inPoint = de; s.outPoint = ate;
    s.blendingMode = BlendingMode.ADD;
    efeito(s, "ec.sim.ccparticlesystems2", {
        "Birth Rate": taxa, "Longevity (sec)": 3.6,
        "Producer/Position": [x, y], "Producer/Radius X": largo, "Producer/Radius Y": comp.height * 0.22,
        "Physics/Animation": 6, "Physics/Velocity": 0.10, "Physics/Gravity": -0.05, "Physics/Resistance": 4,
        "Particle/Birth Size": 0.07, "Particle/Death Size": 0.03, "Particle/Size Variation": 80, "Particle/Max Opacity": 100,
        "Particle/Birth Color": [1, 0.66, 0.25, 1], "Particle/Death Color": [0.75, 0.16, 0.02, 1]
    });
    efeito(s, "ADBE Tint", {"Map Black To": [0, 0, 0, 1], "Map White To": [1, 0.50, 0.16, 1]});
    efeito(s, "ADBE Glo2", {"Glow Threshold": 20, "Glow Radius": 12, "Glow Intensity": 2.6});
    return s;
}
