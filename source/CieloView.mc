import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;
import Toybox.Weather;

// Esfera "Cielo" para el Garmin Venu 4 de 41 mm (390 x 390).
// Todas las posiciones están en píxeles de esa pantalla.
class CieloView extends WatchUi.WatchFace {

    // ---- Medidas ----
    const ANCHO = 390;
    const CX = 195;
    const HORIZONTE = 203;     // altura de la línea del horizonte
    const RADIO = 170;         // radio del arco del sol
    const BORDE = 14;          // anchura del fundido a negro del borde

    // Distancia del borde superior del texto a su línea base, por fuente
    const BASE_HORA = 99;
    const BASE_GRANDE = 40;
    const BASE_MEDIA = 32;
    const BASE_TEMP = 30;
    const BASE_DATO = 25;
    const BASE_SOL = 19;

    // ---- Colores (cámbialos a tu gusto) ----
    const C_BLANCO = 0xFFFFFF;
    const C_FECHA = 0xF1EEEA;
    const C_SUAVE = 0xDEDAD5;
    const C_LLUVIA = 0x9FD8FF;
    const C_BODY = 0x7FE0B0;
    const C_SOL = 0xFFCB8A;
    const C_LUNA = 0xC3CEEB;

    // Paletas: cielo arriba, medio, bajo y horizonte; y color del suelo
    const NOCHE      = [0x050817, 0x101638, 0x2A2550, 0x43315F, 0x12142B];
    const ALBA       = [0x060A1E, 0x14264F, 0x35507F, 0x8A7FA0, 0x111A2E];
    const AMANECER   = [0x16264D, 0x5A4A78, 0xB8655C, 0xFFC078, 0x2A2233];
    const DIA        = [0x0D3565, 0x2A679B, 0x4C88AE, 0x8FB3C4, 0x16304A];
    const MEDIODIA   = [0x0F3F73, 0x2468A0, 0x3F82B0, 0x8DBBD3, 0x16324A];
    const ATARDECER  = [0x1D1B45, 0x6B2F5C, 0xC4543C, 0xFFA24D, 0x2F1B30];
    const CREPUSCULO = [0x080C24, 0x232A5C, 0x5A3E72, 0xB0627A, 0x1C1833];

    // Estrellas: x, y, x, y...
    const ESTRELLAS = [
        70, 84, 88, 62, 104, 96, 118, 40, 131, 66, 146, 22, 158, 52, 166, 94,
        181, 30, 207, 48, 222, 16, 236, 70, 249, 38, 262, 92, 274, 58, 291, 78,
        304, 48, 318, 98, 332, 82, 60, 112, 344, 124, 190, 98, 96, 26, 286, 26
    ];

    // ---- Estado ----
    var _reposo = false;
    var _filas = null;         // color de cada línea del fondo, se recalcula cada minuto
    var _colores = [0, 0, 0, 0, 0];
    var _estrellas = 0.0;
    var _filasMinuto = -1;
    var _fHora;
    var _fHoraFina;
    var _fGrande;
    var _fMedia;
    var _fTemp;
    var _fDato;
    var _fSol;
    var _iRayo;
    var _iCorazon;
    var _iPasos;
    var _iGota;
    var _iSol;
    var _iLuna;
    var _iTiempo = null;
    var _iTiempoId = null;

    // Datos que manda el reloj (null = todavía sin dato)
    var _body = null;
    var _orto = null;          // minutos desde medianoche
    var _ocaso = null;
    var _temp = null;
    var _max = null;
    var _min = null;
    var _lluvia = null;
    var _condicion = null;
    var _datosMinuto = -1;

    function initialize() {
        WatchFace.initialize();
    }

    function onLayout(dc) {
        _fHora = WatchUi.loadResource(Rez.Fonts.Hora);
        _fHoraFina = WatchUi.loadResource(Rez.Fonts.HoraFina);
        _fGrande = WatchUi.loadResource(Rez.Fonts.Grande);
        _fMedia = WatchUi.loadResource(Rez.Fonts.Media);
        _fTemp = WatchUi.loadResource(Rez.Fonts.Temp);
        _fDato = WatchUi.loadResource(Rez.Fonts.Dato);
        _fSol = WatchUi.loadResource(Rez.Fonts.Sol);
        _iRayo = WatchUi.loadResource(Rez.Drawables.Rayo);
        _iCorazon = WatchUi.loadResource(Rez.Drawables.Corazon);
        _iPasos = WatchUi.loadResource(Rez.Drawables.Pasos);
        _iGota = WatchUi.loadResource(Rez.Drawables.Gota);
        _iSol = WatchUi.loadResource(Rez.Drawables.AstroSol);
        _iLuna = WatchUi.loadResource(Rez.Drawables.AstroLuna);
        suscribir();
    }

    function onEnterSleep() {
        _reposo = true;
        WatchUi.requestUpdate();
    }

    function onExitSleep() {
        _reposo = false;
        _datosMinuto = -1;
        WatchUi.requestUpdate();
    }

    // ---- Datos ----

    function suscribir() {
        try {
            Complications.registerComplicationChangeCallback(method(:onDato));
        } catch (e) {
        }
        var tipos = [
            Complications.COMPLICATION_TYPE_BODY_BATTERY,
            Complications.COMPLICATION_TYPE_SUNRISE,
            Complications.COMPLICATION_TYPE_SUNSET
        ];
        for (var i = 0; i < tipos.size(); i++) {
            try {
                Complications.subscribeToUpdates(new Complications.Id(tipos[i]));
            } catch (e) {
                // el reloj no ofrece este dato: se verá "--"
            }
        }
    }

    function onDato(id) {
        _datosMinuto = -1;
        if (!_reposo) {
            WatchUi.requestUpdate();
        }
    }

    function leer(tipo) {
        try {
            var v = Complications.getComplication(new Complications.Id(tipo)).value;
            if (v != null && !(v instanceof Lang.String)) {
                return v.toNumber();
            }
        } catch (e) {
        }
        return null;
    }

    function leerDatos() {
        _body = leer(Complications.COMPLICATION_TYPE_BODY_BATTERY);
        var s = leer(Complications.COMPLICATION_TYPE_SUNRISE);
        if (s != null) {
            _orto = (s / 60).toNumber() % 1440;
        }
        s = leer(Complications.COMPLICATION_TYPE_SUNSET);
        if (s != null) {
            _ocaso = (s / 60).toNumber() % 1440;
        }

        _temp = null;
        _max = null;
        _min = null;
        _lluvia = null;
        _condicion = null;
        var w = Weather.getCurrentConditions();
        if (w != null) {
            // Un parte de hace más de 3 horas no se muestra
            var t = w.observationTime;
            if (t == null || Time.now().value() - t.value() < 10800) {
                _temp = w.temperature;
                _max = w.highTemperature;
                _min = w.lowTemperature;
                _lluvia = w.precipitationChance;
                _condicion = w.condition;
            }
        }
    }

    function pulso() {
        var a = Activity.getActivityInfo();
        if (a != null && a.currentHeartRate != null) {
            return a.currentHeartRate;
        }
        var m = ActivityMonitor.getHeartRateHistory(1, true).next();
        if (m != null && m.heartRate != null && m.heartRate != ActivityMonitor.INVALID_HR_SAMPLE
            && m.when != null && Time.now().value() - m.when.value() < 600) {
            return m.heartRate;
        }
        return null;
    }

    // ---- Dibujo ----

    function onUpdate(dc) {
        var ahora = System.getClockTime();
        var minuto = ahora.hour * 60 + ahora.min;

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        dc.setAntiAlias(true);

        if (_reposo) {
            dibujarReposo(dc, ahora);
            return;
        }

        if (_datosMinuto != minuto) {
            var antes = [_orto, _ocaso];
            leerDatos();
            _datosMinuto = minuto;
            if (antes[0] != _orto || antes[1] != _ocaso) {
                _filasMinuto = -1;
            }
        }

        // Si aún no se sabe la hora del sol, se usan 8:00 y 20:00
        var orto = (_orto != null) ? _orto : 480;
        var ocaso = (_ocaso != null) ? _ocaso : 1200;

        if (_filasMinuto != minuto) {
            calcularFondo(minuto, orto, ocaso);
            _filasMinuto = minuto;
        }
        dibujarFondo(dc, minuto, orto, ocaso);
        dibujarHora(dc, ahora);
        dibujarTiempo(dc, minuto, orto, ocaso);
        dibujarDatos(dc);
    }

    // Pantalla siempre activa: fondo negro, trazo fino y un pequeño
    // desplazamiento cada minuto para no marcar la pantalla
    function dibujarReposo(dc, ahora) {
        var dx = (ahora.min % 5) * 2 - 4;
        var dy = (ahora.min % 7) * 2 - 6;
        dc.setColor(0xAAAAAA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(CX + dx, 185 - BASE_HORA + dy, _fHoraFina, textoHora(ahora.hour * 60 + ahora.min), Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(0x777777, Graphics.COLOR_TRANSPARENT);
        dc.drawText(CX + dx, 80 - BASE_DATO + dy, _fDato, textoFecha(), Graphics.TEXT_JUSTIFY_CENTER);
    }

    function calcularFondo(minuto, orto, ocaso) {
        var tiempos = [orto - 90, orto - 45, orto + 10, orto + 60, (orto + ocaso) / 2,
                       ocaso - 75, ocaso - 20, ocaso + 25, ocaso + 90];
        var paletas = [NOCHE, ALBA, AMANECER, DIA, MEDIODIA, DIA, ATARDECER, CREPUSCULO, NOCHE];
        var brillos = [1.0, 0.45, 0.0, 0.0, 0.0, 0.0, 0.0, 0.45, 1.0];
        var a = NOCHE;
        var b = NOCHE;
        var f = 0.0;
        var estrellas = 1.0;
        for (var i = 0; i < 8; i++) {
            if (minuto >= tiempos[i] && minuto < tiempos[i + 1]) {
                a = paletas[i];
                b = paletas[i + 1];
                f = (minuto - tiempos[i]).toFloat() / (tiempos[i + 1] - tiempos[i]);
                estrellas = brillos[i] + (brillos[i + 1] - brillos[i]) * f;
            }
        }
        var c = [0, 0, 0, 0, 0];
        for (var i = 0; i < 5; i++) {
            c[i] = mezclar(a[i], b[i], f);
        }

        var filas = new [ANCHO];
        for (var y = 0; y < HORIZONTE; y++) {
            filas[y] = colorCielo(c, y);
        }
        for (var y = HORIZONTE; y < ANCHO; y++) {
            filas[y] = mezclar(c[4], 0x04070D, (y - HORIZONTE) / 187.0);
        }
        _filas = filas;
        _colores = c;
        _estrellas = estrellas;
    }

    function dibujarFondo(dc, minuto, orto, ocaso) {
        var c = _colores;
        for (var y = 0; y < ANCHO; y++) {
            dc.setColor(_filas[y], Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(0, y, ANCHO, 1);
        }

        if (_estrellas > 0.05) {
            for (var i = 0; i < ESTRELLAS.size(); i += 2) {
                dc.setColor(mezclar(_filas[ESTRELLAS[i + 1]], C_BLANCO, 0.65 * _estrellas), Graphics.COLOR_TRANSPARENT);
                dc.fillRectangle(ESTRELLAS[i], ESTRELLAS[i + 1], 2, 2);
            }
        }

        // El borde se funde a negro para que no se note el marco del reloj
        dc.setPenWidth(2);
        for (var i = 0; i < BORDE; i++) {
            var opaco = (255 * (BORDE - i) / BORDE).toNumber();
            dc.setStroke(Graphics.createColor(opaco, 0, 0, 0));
            dc.drawCircle(CX, CX, CX - i);
        }

        // Arco y horizonte
        dc.setPenWidth(3);
        dc.setColor(mezclar(c[1], C_BLANCO, 0.35), Graphics.COLOR_TRANSPARENT);
        dc.drawArc(CX, HORIZONTE, RADIO, Graphics.ARC_CLOCKWISE, 180, 0);
        dc.setColor(mezclar(c[3], C_BLANCO, 0.4), Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(BORDE, HORIZONTE - 1, ANCHO - 2 * BORDE, 2);

        // Parte recorrida: del amanecer al ocaso, o del ocaso al amanecer
        var dia = esDeDia(minuto, orto, ocaso);
        var total = dia ? (ocaso - orto) : (1440 - ocaso + orto);
        var hecho = dia ? (minuto - orto) : ((minuto - ocaso + 1440) % 1440);
        var p = hecho.toFloat() / total;
        var grados = 180.0 * (1.0 - p);
        dc.setColor(dia ? C_SOL : C_LUNA, Graphics.COLOR_TRANSPARENT);
        if (p > 0.01) {
            dc.drawArc(CX, HORIZONTE, RADIO, Graphics.ARC_CLOCKWISE, 180, grados);
        }
        var rad = Math.toRadians(grados);
        var x = CX + RADIO * Math.cos(rad);
        var y2 = HORIZONTE - RADIO * Math.sin(rad);
        if (dia) {
            dc.drawBitmap((x - 21).toNumber(), (y2 - 21).toNumber(), _iSol);
        } else {
            dc.drawBitmap((x - 14).toNumber(), (y2 - 13).toNumber(), _iLuna);
        }
    }

    function dibujarHora(dc, ahora) {
        dc.setColor(C_FECHA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(CX, 80 - BASE_DATO, _fDato, textoFecha(), Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(C_BLANCO, Graphics.COLOR_TRANSPARENT);
        dc.drawText(CX, 185 - BASE_HORA, _fHora, textoHora(ahora.hour * 60 + ahora.min), Graphics.TEXT_JUSTIFY_CENTER);
    }

    // Amanecer, tiempo y ocaso, justo bajo el horizonte
    function dibujarTiempo(dc, minuto, orto, ocaso) {
        var dia = esDeDia(minuto, orto, ocaso);
        var tOrto = (_orto != null) ? textoHora(_orto) : "--";
        var tOcaso = (_ocaso != null) ? textoHora(_ocaso) : "--";
        dc.setColor(dia ? C_SOL : C_LUNA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(50, 225 - BASE_SOL, _fSol, dia ? tOrto : tOcaso, Graphics.TEXT_JUSTIFY_CENTER);
        dc.drawText(340, 225 - BASE_SOL, _fSol, dia ? tOcaso : tOrto, Graphics.TEXT_JUSTIFY_CENTER);

        // Icono, temperatura, máxima y mínima, y lluvia.
        // Se centra según lo que ocupe cada texto.
        var actual = textoGrados(_temp);
        var extremos = textoGrados(_max) + " / " + textoGrados(_min);
        var lluvia = (_lluvia != null) ? _lluvia.toString() + "%" : "--";
        var a1 = dc.getTextWidthInPixels(actual, _fTemp);
        var a2 = dc.getTextWidthInPixels(extremos, _fDato);
        var a3 = dc.getTextWidthInPixels(lluvia, _fDato);
        var x = CX - ((34 + 5 + a1 + 20 + a2 + 20 + 16 + 3 + a3) / 2).toNumber();
        dc.drawBitmap(x, 236, iconoTiempo(dia));
        x += 39;
        dc.setColor(C_BLANCO, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, 261 - BASE_TEMP, _fTemp, actual, Graphics.TEXT_JUSTIFY_LEFT);
        x += a1 + 20;
        dc.setColor(C_SUAVE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, 260 - BASE_DATO, _fDato, extremos, Graphics.TEXT_JUSTIFY_LEFT);
        x += a2 + 20;
        dc.drawBitmap(x, 240, _iGota);
        x += 19;
        dc.setColor(C_LLUVIA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, 260 - BASE_DATO, _fDato, lluvia, Graphics.TEXT_JUSTIFY_LEFT);
    }

    // Batería corporal, pulso y pasos, con su icono debajo
    function dibujarDatos(dc) {
        var n = ActivityMonitor.getInfo().steps;
        var pasos = "--";
        if (n != null) {
            pasos = (n < 1000) ? n.toString()
                : (n / 1000).toNumber().toString() + "." + (n % 1000).format("%03d");
        }
        var textos = [texto(_body), texto(pulso()), pasos];
        var colores = [C_BODY, C_BLANCO, C_BLANCO];
        var iconos = [_iRayo, _iCorazon, _iPasos];
        var mitades = [11, 12, 10];
        var altos = [14, 12, 14];

        // Letra más pequeña si no caben (por ejemplo, con más de 10.000 pasos)
        var fuente = _fGrande;
        var base = BASE_GRANDE;
        var hueco = 26;
        var total = anchoDatos(dc, textos, fuente, hueco);
        if (total > 278) {
            fuente = _fMedia;
            base = BASE_MEDIA;
            hueco = 22;
            total = anchoDatos(dc, textos, fuente, hueco);
        }
        var x = CX - (total / 2).toNumber();
        for (var i = 0; i < 3; i++) {
            var ancho = anchoDato(dc, textos[i], fuente);
            var centro = x + (ancho / 2).toNumber();
            dc.setColor(colores[i], Graphics.COLOR_TRANSPARENT);
            dc.drawText(centro, 313 - base, fuente, textos[i], Graphics.TEXT_JUSTIFY_CENTER);
            dc.drawBitmap(centro - mitades[i], 335 - altos[i], iconos[i]);
            x += ancho + hueco;
        }
    }

    // ---- Ayudas ----

    // Ancho de un dato, con un mínimo para que su icono no se junte con el de al lado
    function anchoDato(dc, t, fuente) {
        var a = dc.getTextWidthInPixels(t, fuente);
        return (a < 40) ? 40 : a;
    }

    function anchoDatos(dc, textos, fuente, hueco) {
        return anchoDato(dc, textos[0], fuente) + anchoDato(dc, textos[1], fuente)
            + anchoDato(dc, textos[2], fuente) + 2 * hueco;
    }

    function textoGrados(t) {
        if (t == null) {
            return "--";
        }
        if (System.getDeviceSettings().temperatureUnits == System.UNIT_STATUTE) {
            t = t * 1.8 + 32;
        }
        return Math.round(t).toNumber().toString() + "°";
    }

    function esDeDia(minuto, orto, ocaso) {
        return minuto >= orto && minuto < ocaso;
    }

    function texto(v) {
        return (v != null) ? v.toString() : "--";
    }

    function textoHora(m) {
        var h = (m / 60).toNumber();
        if (!System.getDeviceSettings().is24Hour) {
            h = h % 12;
            if (h == 0) {
                h = 12;
            }
        }
        return h.toString() + ":" + (m % 60).format("%02d");
    }

    function textoFecha() {
        var hoy = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        return hoy.day.toString() + "/" + hoy.month.toString();
    }

    function colorCielo(c, y) {
        var t = y.toFloat() / HORIZONTE;
        if (t < 0.5) {
            return mezclar(c[0], c[1], t / 0.5);
        }
        if (t < 0.85) {
            return mezclar(c[1], c[2], (t - 0.5) / 0.35);
        }
        return mezclar(c[2], c[3], (t - 0.85) / 0.15);
    }

    // Color intermedio entre a (t = 0) y b (t = 1)
    function mezclar(a, b, t) {
        var r = (a / 65536).toNumber() % 256;
        var g = (a / 256).toNumber() % 256;
        var z = a % 256;
        r += (((b / 65536).toNumber() % 256 - r) * t).toNumber();
        g += (((b / 256).toNumber() % 256 - g) * t).toNumber();
        z += ((b % 256 - z) * t).toNumber();
        return r * 65536 + g * 256 + z;
    }

    // Icono según el estado del cielo (constantes Weather.CONDITION_*)
    function iconoTiempo(dia) {
        var c = _condicion;
        var id = Rez.Drawables.Nubes;
        if (c != null) {
            if ([0, 23, 40].indexOf(c) >= 0) {
                id = dia ? Rez.Drawables.Despejado : Rez.Drawables.DespejadoNoche;
            } else if ([1, 22, 52].indexOf(c) >= 0) {
                id = dia ? Rez.Drawables.Parcial : Rez.Drawables.Nubes;
            } else if ([3, 11, 13, 14, 15, 24, 25, 26, 27, 31, 45, 49].indexOf(c) >= 0) {
                id = Rez.Drawables.Lluvia;
            } else if ([4, 7, 10, 16, 17, 18, 19, 21, 34, 43, 44, 46, 47, 48, 50, 51].indexOf(c) >= 0) {
                id = Rez.Drawables.Nieve;
            } else if ([6, 12, 28, 41, 42].indexOf(c) >= 0) {
                id = Rez.Drawables.Tormenta;
            } else if ([8, 9, 29, 30, 33, 35, 37, 38, 39].indexOf(c) >= 0) {
                id = Rez.Drawables.Niebla;
            } else if ([5, 32, 36].indexOf(c) >= 0) {
                id = Rez.Drawables.Viento;
            }
        }
        if (_iTiempo == null || _iTiempoId != id) {
            _iTiempo = WatchUi.loadResource(id);
            _iTiempoId = id;
        }
        return _iTiempo;
    }
}
