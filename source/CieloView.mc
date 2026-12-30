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

// Esfera "Dawn to Dusk" para el Garmin Venu 4 de 41 mm (390 x 390).
// Todas las posiciones están en píxeles de esa pantalla.
class CieloView extends WatchUi.WatchFace {

    // ---- Medidas ----
    const ANCHO = 390;
    const CX = 195;
    const CIELO_Y = 176;       // donde empieza el resplandor del cielo
    const HORIZONTE = 288;
    const SUELO_Y = 346;       // por debajo, todo negro
    const HORA_X = 134;        // centro de la hora y los minutos
    const ICONO_X = 243;       // centro de los iconos
    const DATO_X = 265;        // donde empiezan los datos

    // Distancia del borde superior del texto a su línea base, por fuente
    const BASE_HORA = 124;
    const BASE_DATO = 27;
    const BASE_FECHA = 25;
    const BASE_TEMP = 28;
    const BASE_EXTRA = 22;
    const BASE_UV = 17;

    // ---- Colores (cámbialos a tu gusto) ----
    const C_BLANCO = 0xFFFFFF;
    const C_HORA = 0xAEB4BB;
    const C_FECHA = 0xC9CDD2;
    const C_BODY = 0x7FE0B0;
    const C_LLUVIA = 0x9FD8FF;
    // Índice UV: bajo, moderado, alto y muy alto
    const C_UV = [0x7FE0B0, 0xFFD66B, 0xFFA24D, 0xFF6B5E];

    // Paletas del paisaje: cielo alto, medio y horizonte; y color de las montañas
    const NOCHE      = [0x0C1230, 0x232C62, 0x4A5296, 0x161C42];
    const ALBA       = [0x1A1B48, 0x4F4480, 0xB07A98, 0x33284F];
    const AMANECER   = [0x7A4A7E, 0xFF9A6A, 0xFFD9A0, 0x5B3A5C];
    const MANANA     = [0x35507F, 0x7FA3BE, 0xE3D3B4, 0x35506E];
    const DIA        = [0x103A68, 0x2F7FBC, 0x8CC4E4, 0x1A4A70];
    const TARDE      = [0x3A4478, 0xA9849A, 0xF2CB92, 0x46406A];
    const ATARDECER  = [0x6A2A62, 0xF0603F, 0xFFC36B, 0x5A2648];
    const CREPUSCULO = [0x241A52, 0x7A3A72, 0xD07A78, 0x3A2048];

    // Perfil de las montañas: altura cada 6,1 píxeles, de izquierda a derecha
    const LEJOS = [
        270, 272, 270, 275, 277, 280, 279, 280, 283, 286, 288, 291, 292, 289, 286, 287, 288,
        292, 294, 292, 293, 289, 286, 287, 286, 283, 281, 276, 272, 268, 268, 261, 257, 259,
        259, 254, 254, 258, 259, 260, 261, 261, 262, 267, 269, 269, 270, 269, 265, 268, 272,
        274, 279, 280, 281, 281, 285, 285, 283, 280, 279, 278, 278, 277, 277
    ];
    const MEDIO = [
        310, 311, 312, 310, 307, 302, 297, 297, 294, 298, 297, 299, 303, 301, 297, 296, 297,
        296, 292, 289, 290, 287, 288, 283, 279, 278, 280, 279, 278, 278, 279, 281, 280, 285,
        289, 289, 292, 291, 287, 287, 290, 289, 291, 291, 290, 295, 298, 299, 300, 299, 298,
        297, 300, 300, 299, 297, 292, 292, 289, 290, 292, 288, 289, 286, 284
    ];
    const CERCA = [
        332, 330, 330, 329, 326, 325, 324, 324, 322, 324, 326, 326, 325, 325, 326, 327, 328,
        324, 319, 317, 313, 313, 311, 311, 308, 306, 306, 306, 307, 305, 304, 306, 306, 308,
        308, 310, 311, 312, 312, 315, 315, 315, 314, 312, 309, 311, 313, 312, 312, 311, 310,
        312, 313, 315, 317, 317, 318, 320, 323, 325, 326, 327, 326, 328, 330
    ];

    // Estrellas: x, y, tamaño, brillo (0-100) y tono (0 blanco, 1 azul, 2 cálido)
    const ESTRELLAS = [
        [131, 50, 2, 55, 1], [250, 31, 2, 64, 0], [33, 134, 2, 93, 0], [26, 172, 2, 95, 2],
        [34, 195, 2, 96, 0], [21, 220, 3, 71, 1], [277, 54, 2, 56, 0], [314, 64, 3, 53, 1],
        [204, 18, 3, 53, 2], [36, 246, 2, 54, 1], [111, 45, 3, 87, 2], [43, 216, 2, 80, 2],
        [282, 74, 2, 86, 2], [251, 62, 3, 71, 0], [36, 153, 2, 75, 0], [142, 27, 2, 91, 0],
        [224, 69, 2, 81, 2], [43, 107, 3, 56, 0], [297, 50, 3, 86, 1], [177, 18, 3, 100, 0],
        [92, 52, 3, 76, 0], [224, 20, 3, 51, 0], [269, 37, 2, 62, 0]
    ];
    const TONOS = [0xFFFFFF, 0xBFD4FF, 0xFFD9B8];

    // ---- Estado ----
    var _reposo = false;
    var _filas = null;         // color de cada línea del cielo, se recalcula cada minuto
    var _montes = [0, 0, 0];   // color de cada fila de montañas
    var _estrellas = 0.0;
    var _filasMinuto = -1;
    var _lejos;
    var _medio;
    var _cerca;
    var _fHora;
    var _fMinuto;
    var _fFina;
    var _fDato;
    var _fFecha;
    var _fTemp;
    var _fExtra;
    var _fUv;
    var _iRayo;
    var _iCorazon;
    var _iPasos;
    var _iGota;
    var _iRecuperacion;
    var _iVelo;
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
    var _uv = null;
    var _recuperacion = null;  // minutos
    var _condicion = null;
    var _datosMinuto = -1;

    function initialize() {
        WatchFace.initialize();
    }

    function onLayout(dc) {
        _fHora = WatchUi.loadResource(Rez.Fonts.Hora);
        _fMinuto = WatchUi.loadResource(Rez.Fonts.Minuto);
        _fFina = WatchUi.loadResource(Rez.Fonts.Fina);
        _fDato = WatchUi.loadResource(Rez.Fonts.Dato);
        _fFecha = WatchUi.loadResource(Rez.Fonts.Fecha);
        _fTemp = WatchUi.loadResource(Rez.Fonts.Temp);
        _fExtra = WatchUi.loadResource(Rez.Fonts.Extra);
        _fUv = WatchUi.loadResource(Rez.Fonts.Uv);
        _iGota = WatchUi.loadResource(Rez.Drawables.Gota);
        _iRecuperacion = WatchUi.loadResource(Rez.Drawables.Recuperacion);
        _iRayo = WatchUi.loadResource(Rez.Drawables.Rayo);
        _iCorazon = WatchUi.loadResource(Rez.Drawables.Corazon);
        _iPasos = WatchUi.loadResource(Rez.Drawables.Pasos);
        _iVelo = WatchUi.loadResource(Rez.Drawables.Velo);
        _lejos = poligonos(LEJOS);
        _medio = poligonos(MEDIO);
        _cerca = poligonos(CERCA);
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
            Complications.COMPLICATION_TYPE_RECOVERY_TIME,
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
        _recuperacion = leer(Complications.COMPLICATION_TYPE_RECOVERY_TIME);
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
        _uv = null;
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
                _uv = w.uvIndex;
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
        dibujarFondo(dc);
        dibujarHora(dc, ahora);
        dibujarDatos(dc);
        dibujarTiempo(dc, esDeDia(minuto, orto, ocaso));
    }

    // Pantalla siempre activa: fondo negro, trazo fino y un pequeño
    // desplazamiento cada minuto para no marcar la pantalla
    function dibujarReposo(dc, ahora) {
        var dx = (ahora.min % 5) * 2 - 4;
        var dy = (ahora.min % 7) * 2 - 6;
        dc.setColor(0x6E7378, Graphics.COLOR_TRANSPARENT);
        dc.drawText(HORA_X + dx, 158 - BASE_HORA + dy, _fFina, textoHora(ahora.hour), Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(0xA8ACB0, Graphics.COLOR_TRANSPARENT);
        dc.drawText(HORA_X + dx, 262 - BASE_HORA + dy, _fFina, ahora.min.format("%02d"), Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(0x666B70, Graphics.COLOR_TRANSPARENT);
        dc.drawText(CX + dx, 50 - BASE_FECHA + dy, _fFecha, textoFecha(), Graphics.TEXT_JUSTIFY_CENTER);
    }

    function calcularFondo(minuto, orto, ocaso) {
        var tiempos = [orto - 90, orto - 40, orto + 5, orto + 45, orto + 80,
                       ocaso - 90, ocaso - 50, ocaso - 10, ocaso + 25, ocaso + 90];
        var paletas = [NOCHE, ALBA, AMANECER, MANANA, DIA, DIA, TARDE, ATARDECER, CREPUSCULO, NOCHE];
        var brillos = [1.0, 0.6, 0.35, 0.0, 0.0, 0.0, 0.0, 0.2, 0.6, 1.0];
        var a = NOCHE;
        var b = NOCHE;
        var f = 0.0;
        var estrellas = 1.0;
        for (var i = 0; i < 9; i++) {
            if (minuto >= tiempos[i] && minuto < tiempos[i + 1]) {
                a = paletas[i];
                b = paletas[i + 1];
                f = (minuto - tiempos[i]).toFloat() / (tiempos[i + 1] - tiempos[i]);
                estrellas = brillos[i] + (brillos[i + 1] - brillos[i]) * f;
            }
        }
        var c = [0, 0, 0, 0];
        for (var i = 0; i < 4; i++) {
            c[i] = mezclar(a[i], b[i], f);
        }

        var filas = new [SUELO_Y - CIELO_Y];
        for (var i = 0; i < filas.size(); i++) {
            filas[i] = colorCielo(c, i.toFloat() / (HORIZONTE - CIELO_Y));
        }
        _filas = filas;
        _montes = [mezclar(c[1], c[3], 0.62), mezclar(c[3], 0, 0.25), mezclar(c[3], 0, 0.55)];
        _estrellas = estrellas;
    }

    function dibujarFondo(dc) {
        for (var i = 0; i < _filas.size(); i++) {
            dc.setColor(_filas[i], Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(0, CIELO_Y + i, ANCHO, 1);
        }
        dibujarMontes(dc, _lejos, _montes[0]);
        dibujarMontes(dc, _medio, _montes[1]);
        dibujarMontes(dc, _cerca, _montes[2]);

        // Velo negro transparente: apaga el paisaje hacia los lados y hacia abajo,
        // para que el color nunca llegue al borde de la pantalla
        dc.drawBitmap(0, CIELO_Y, _iVelo);

        if (_estrellas > 0.05) {
            for (var i = 0; i < ESTRELLAS.size(); i++) {
                var e = ESTRELLAS[i];
                dc.setColor(mezclar(0, TONOS[e[4]], _estrellas * e[3] / 100.0), Graphics.COLOR_TRANSPARENT);
                if (e[2] == 2) {
                    dc.fillRectangle(e[0], e[1], 2, 2);
                } else {
                    dc.fillCircle(e[0], e[1], 1);
                }
            }
        }
    }

    function dibujarMontes(dc, trozos, color) {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < trozos.size(); i++) {
            dc.fillPolygon(trozos[i]);
        }
    }

    // Un polígono admite 64 puntos como mucho, así que cada fila de montañas
    // se parte en trozos que se solapan un poco
    function poligonos(alturas) {
        var trozos = [];
        for (var ini = 0; ini < 64; ini += 21) {
            var fin = (ini + 22 > 64) ? 64 : ini + 22;
            var p = [[punto(ini), SUELO_Y]];
            for (var i = ini; i <= fin; i++) {
                p.add([punto(i), alturas[i]]);
            }
            p.add([punto(fin), SUELO_Y]);
            trozos.add(p);
        }
        return trozos;
    }

    function punto(i) {
        return (i * ANCHO / 64).toNumber();
    }

    function dibujarHora(dc, ahora) {
        dc.setColor(C_HORA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(HORA_X, 158 - BASE_HORA, _fHora, textoHora(ahora.hour), Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(C_BLANCO, Graphics.COLOR_TRANSPARENT);
        dc.drawText(HORA_X, 262 - BASE_HORA, _fMinuto, ahora.min.format("%02d"), Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(C_FECHA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(CX, 50 - BASE_FECHA, _fFecha, textoFecha(), Graphics.TEXT_JUSTIFY_CENTER);
    }

    // Columna de la derecha: pulso, pasos, batería corporal y recuperación
    function dibujarDatos(dc) {
        var n = ActivityMonitor.getInfo().steps;
        var pasos = "--";
        if (n != null) {
            pasos = (n < 1000) ? n.toString()
                : (n / 1000).toNumber().toString() + "." + (n % 1000).format("%03d");
        }
        // Horas que faltan para recuperarse, redondeadas hacia arriba
        var horas = (_recuperacion != null) ? ((_recuperacion + 59) / 60).toNumber().toString() + " h" : "--";
        dibujarDato(dc, 107, _iCorazon, 12, 11, texto(pulso()), C_BLANCO);
        dibujarDato(dc, 149, _iPasos, 10, 12, pasos, C_BLANCO);
        dibujarDato(dc, 191, _iRayo, 10, 12, texto(_body), C_BODY);
        dibujarDato(dc, 233, _iRecuperacion, 12, 12, horas, C_BLANCO);
    }

    // Abajo: icono, temperatura, máxima y mínima, y lluvia; y en otra línea el UV.
    // Cada línea se centra según lo que ocupe.
    function dibujarTiempo(dc, dia) {
        var actual = textoGrados(_temp);
        var extremos = textoGrados(_max) + " / " + textoGrados(_min);
        var lluvia = (_lluvia != null) ? _lluvia.toString() + "%" : "--";
        var a1 = dc.getTextWidthInPixels(actual, _fTemp);
        var a2 = dc.getTextWidthInPixels(extremos, _fExtra);
        var a3 = dc.getTextWidthInPixels(lluvia, _fExtra);
        var hueco = 15;
        // Si no cabe (mucho frío y 100% de lluvia), se junta un poco
        if (a1 + a2 + a3 > 160) {
            hueco = 7;
            extremos = textoGrados(_max) + "/" + textoGrados(_min);
            a2 = dc.getTextWidthInPixels(extremos, _fExtra);
        }
        var x = CX - ((34 + 5 + a1 + hueco + a2 + hueco + 12 + 4 + a3) / 2).toNumber();
        dc.drawBitmap(x, 314, iconoTiempo(dia));
        x += 39;
        dc.setColor(C_BLANCO, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, 338 - BASE_TEMP, _fTemp, actual, Graphics.TEXT_JUSTIFY_LEFT);
        x += a1 + hueco;
        dc.setColor(C_FECHA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, 337 - BASE_EXTRA, _fExtra, extremos, Graphics.TEXT_JUSTIFY_LEFT);
        x += a2 + hueco;
        dc.drawBitmap(x, 319, _iGota);
        x += 16;
        dc.setColor(C_LLUVIA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, 337 - BASE_EXTRA, _fExtra, lluvia, Graphics.TEXT_JUSTIFY_LEFT);

        var uv = "--";
        var color = C_FECHA;
        if (_uv != null) {
            var n = Math.round(_uv).toNumber();
            uv = n.toString();
            color = C_UV[(n < 3) ? 0 : (n < 6) ? 1 : (n < 8) ? 2 : 3];
        }
        var b1 = dc.getTextWidthInPixels("UV", _fUv);
        x = CX - ((b1 + 6 + dc.getTextWidthInPixels(uv, _fExtra)) / 2).toNumber();
        dc.setColor(C_FECHA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, 370 - BASE_UV, _fUv, "UV", Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + b1 + 6, 371 - BASE_EXTRA, _fExtra, uv, Graphics.TEXT_JUSTIFY_LEFT);
    }

    // y = línea base del texto; mx, my = mitad del ancho y del alto del icono
    function dibujarDato(dc, y, icono, mx, my, valor, color) {
        dc.drawBitmap(ICONO_X - mx, y - 10 - my, icono);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(DATO_X, y - BASE_DATO, _fDato, valor, Graphics.TEXT_JUSTIFY_LEFT);
    }

    // ---- Ayudas ----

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

    function textoHora(h) {
        if (!System.getDeviceSettings().is24Hour) {
            h = h % 12;
            if (h == 0) {
                h = 12;
            }
        }
        return h.toString();
    }

    function textoFecha() {
        var hoy = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        return hoy.day.toString() + "/" + hoy.month.toString();
    }

    // t = 0 arriba del resplandor (negro), t = 1 en el horizonte
    function colorCielo(c, t) {
        if (t < 0.35) {
            return mezclar(0, c[0], t / 0.35 * 0.9);
        }
        var color = c[2];
        if (t < 0.75) {
            color = mezclar(c[0], c[1], (t - 0.35) / 0.4);
        } else if (t < 1.0) {
            color = mezclar(c[1], c[2], (t - 0.75) / 0.25);
        }
        return mezclar(0, color, 0.9);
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
