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
    const CIELO_Y = 182;       // donde empieza el resplandor del cielo
    const HORIZONTE = 299;     // línea del mar
    const SUELO_Y = 350;       // por debajo, todo negro
    const SOL_ANCHO = 128;     // lo que se aparta el sol del centro al salir y ponerse
    const SOL_ALTO = 24;       // lo que sube a mediodía
    const RADIO_SOL = 11;
    const RADIO_LUNA = 11.5;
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
    const C_SOL = 0xFFE7B0;
    const C_LUNA = 0xEEF1FA;
    const C_LUNA_SOMBRA = 0x262C4A;
    const C_REFLEJO_LUNA = 0xC9D2F2;
    const C_LLUVIA = 0x9FD8FF;
    // Índice UV: bajo, moderado, alto y muy alto
    const C_UV = [0x7FE0B0, 0xFFD66B, 0xFFA24D, 0xFF6B5E];

    // Paletas: cielo alto, medio y horizonte; y color del mar
    const NOCHE      = [0x0C1230, 0x232C62, 0x4A5296, 0x161C42];
    const ALBA       = [0x1A1B48, 0x4F4480, 0xB07A98, 0x33284F];
    const AMANECER   = [0x7A4A7E, 0xFF9A6A, 0xFFD9A0, 0x5B3A5C];
    const MANANA     = [0x35507F, 0x7FA3BE, 0xE3D3B4, 0x35506E];
    const DIA        = [0x103A68, 0x2F7FBC, 0x8CC4E4, 0x1A4A70];
    const TARDE      = [0x3A4478, 0xA9849A, 0xF2CB92, 0x46406A];
    const ATARDECER  = [0x6A2A62, 0xF0603F, 0xFFC36B, 0x5A2648];
    const CREPUSCULO = [0x241A52, 0x7A3A72, 0xD07A78, 0x3A2048];

    // Brillos del agua: x, y, ancho
    const OLAS = [
        [292, 310, 16], [233, 329, 27], [319, 306, 22], [248, 321, 14], [181, 306, 29], [314, 323, 16],
        [329, 324, 28], [308, 321, 18], [224, 319, 13], [124, 332, 11], [36, 326, 16], [202, 320, 17],
        [359, 310, 18], [89, 326, 16], [141, 330, 16], [210, 336, 12], [41, 311, 25], [229, 312, 17],
        [80, 320, 11], [257, 335, 29], [270, 338, 10], [118, 338, 26], [160, 337, 22], [298, 314, 14]
    ];

    // Reflejo del sol o la luna, de arriba abajo: ancho y desvío
    const REFLEJO = [[25, -3], [25, -3], [18, -1], [28, 2], [24, -2]];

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
    var _colores = [0, 0, 0, 0];
    var _estrellas = 0.0;
    var _filasMinuto = -1;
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
    var _iBrisa;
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
    var _viento = null;        // metros por segundo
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
        _iBrisa = WatchUi.loadResource(Rez.Drawables.Brisa);
        _iGota = WatchUi.loadResource(Rez.Drawables.Gota);
        _iRecuperacion = WatchUi.loadResource(Rez.Drawables.Recuperacion);
        _iRayo = WatchUi.loadResource(Rez.Drawables.Rayo);
        _iCorazon = WatchUi.loadResource(Rez.Drawables.Corazon);
        _iPasos = WatchUi.loadResource(Rez.Drawables.Pasos);
        _iVelo = WatchUi.loadResource(Rez.Drawables.Velo);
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
        _viento = null;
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
                _viento = w.windSpeed;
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
        dibujarAstro(dc, minuto, orto, ocaso);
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

        var filas = new [HORIZONTE - CIELO_Y];
        for (var i = 0; i < filas.size(); i++) {
            filas[i] = colorCielo(c, i.toFloat() / (HORIZONTE - CIELO_Y));
        }
        _filas = filas;
        _colores = c;
        _estrellas = estrellas;
    }

    function dibujarFondo(dc) {
        for (var i = 0; i < _filas.size(); i++) {
            dc.setColor(_filas[i], Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(0, CIELO_Y + i, ANCHO, 1);
        }
        // El mar, con unos brillos sueltos
        var mar = mezclar(_colores[3], 0, 0.25);
        dc.setColor(mar, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, HORIZONTE, ANCHO, SUELO_Y - HORIZONTE);
        dc.setColor(mezclar(mar, _colores[2], 0.5), Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(0, HORIZONTE, ANCHO, 1);
        dc.setColor(mezclar(mar, _colores[1], 0.35), Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < OLAS.size(); i++) {
            dc.fillRectangle(OLAS[i][0], OLAS[i][1], OLAS[i][2], 1);
        }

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

    // De día, el sol cruza el mar de izquierda a derecha, desde el amanecer hasta
    // el ocaso. De noche hace lo mismo la luna, con la fase real de ese día.
    function dibujarAstro(dc, minuto, orto, ocaso) {
        var dia = esDeDia(minuto, orto, ocaso);
        var total = dia ? (ocaso - orto) : (1440 - ocaso + orto);
        var hecho = dia ? (minuto - orto) : ((minuto - ocaso + 1440) % 1440);
        var angulo = Math.PI * hecho / total;
        var altura = Math.sin(angulo);
        var x = (CX - SOL_ANCHO * Math.cos(angulo)).toFloat();
        var y = (HORIZONTE + 3 - SOL_ALTO * altura).toFloat();

        var color = C_REFLEJO_LUNA;
        var fuerza = 1.0;
        var fase = 0.0;
        if (dia) {
            // Cerca del horizonte toma el color del cielo
            var t = (altura - 0.25) / 0.4;
            t = (t < 0) ? 0.0 : (t > 1) ? 1.0 : t;
            color = mezclar(mezclar(_colores[2], C_BLANCO, 0.3), C_SOL, t);
        } else {
            fase = faseLuna();
            fuerza = 0.25 + 0.75 * (1 - Math.cos(2 * Math.PI * fase)) / 2;
        }

        // Reflejo en el agua: se apaga antes de llegar a los números de abajo.
        // El fondo se calcula ya oscurecido por el velo, según lo lejos que esté del centro.
        var lejos = (x - CX).abs() / CX;
        var claro = (lejos < 0.4) ? 0.85 : 0.85 - (lejos - 0.4) * 1.9;
        claro = (claro < 0) ? 0.0 : claro;
        var mar = mezclar(0, mezclar(_colores[3], 0, 0.25), claro);
        for (var i = 0; i < REFLEJO.size(); i++) {
            var ancho = REFLEJO[i][0];
            dc.setColor(mezclar(mar, color, fuerza * (0.6 - i * 0.12)), Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle((x - ancho / 2 + REFLEJO[i][1]).toNumber(), HORIZONTE + 3 + (i * 3.4).toNumber(), ancho, 2);
        }

        // Lo que queda por debajo del horizonte no se ve
        dc.setClip(0, 0, ANCHO, HORIZONTE);
        if (dia) {
            dc.setFill(Graphics.createColor(56, (color / 65536).toNumber() % 256, (color / 256).toNumber() % 256, color % 256));
            dc.fillCircle(x, y, RADIO_SOL * 2);
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y, RADIO_SOL);
        } else {
            dibujarLuna(dc, x, y, fase);
        }
        dc.clearClip();
    }

    // fase: 0 = nueva, 0.25 = cuarto creciente, 0.5 = llena, 0.75 = cuarto menguante
    function dibujarLuna(dc, x, y, fase) {
        var k = Math.cos(2 * Math.PI * fase);
        if (k < -0.97) {
            dc.setColor(C_LUNA, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y, RADIO_LUNA);
            return;
        }
        dc.setColor(C_LUNA_SOMBRA, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, RADIO_LUNA);
        if (k > 0.98) {
            return;
        }
        // Zona iluminada: a la derecha si crece, a la izquierda si mengua
        var lado = (fase < 0.5) ? 1 : -1;
        var p = [];
        for (var i = 0; i <= 12; i++) {
            var a = Math.toRadians(-90 + i * 15);
            p.add([(x + lado * RADIO_LUNA * Math.cos(a)).toFloat(), (y + RADIO_LUNA * Math.sin(a)).toFloat()]);
        }
        for (var i = 11; i > 0; i--) {
            var a = Math.toRadians(-90 + i * 15);
            p.add([(x + lado * k * RADIO_LUNA * Math.cos(a)).toFloat(), (y + RADIO_LUNA * Math.sin(a)).toFloat()]);
        }
        dc.setColor(C_LUNA, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon(p);
    }

    // Parte del ciclo lunar (0 a 1), contada desde la luna nueva del 6/1/2000 a las 18:14 UTC.
    // Es una media: puede desviarse unas horas de la fase exacta.
    function faseLuna() {
        return ((Time.now().value() - 947182440) % 2551443) / 2551443.0;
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
        dibujarDato(dc, 191, _iRayo, 10, 12, texto(_body), C_BLANCO);
        dibujarDato(dc, 233, _iRecuperacion, 12, 12, horas, C_BLANCO);
    }

    // Abajo: icono (si no está despejado), temperatura, máxima y mínima, y viento; y en otra línea, lluvia y UV.
    // Cada línea se centra según lo que ocupe.
    function dibujarTiempo(dc, dia) {
        var actual = textoGrados(_temp);
        var extremos = textoGrados(_max) + " / " + textoGrados(_min);
        var a1 = dc.getTextWidthInPixels(actual, _fTemp);
        var a2 = dc.getTextWidthInPixels(extremos, _fExtra);
        var viento = textoViento();
        var a3 = dc.getTextWidthInPixels(viento, _fExtra);
        var hueco = 13;
        // Con el cielo despejado no hay icono: ya se ve el sol o la luna
        var icono = iconoTiempo(dia);
        var total = ((icono != null) ? 39 : 0) + a1 + hueco + a2 + hueco + 22 + 3 + a3;
        if (total > 254) {
            // Números muy largos: se junta un poco para no tocar el borde
            hueco = 7;
            total -= 12;
        }
        var x = CX - (total / 2).toNumber();
        if (icono != null) {
            dc.drawBitmap(x, 314, icono);
            x += 39;
        }
        dc.setColor(C_BLANCO, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, 338 - BASE_TEMP, _fTemp, actual, Graphics.TEXT_JUSTIFY_LEFT);
        x += a1 + hueco;
        dc.setColor(C_FECHA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, 337 - BASE_EXTRA, _fExtra, extremos, Graphics.TEXT_JUSTIFY_LEFT);
        x += a2 + hueco;
        dc.drawBitmap(x, 319, _iBrisa);
        dc.drawText(x + 25, 337 - BASE_EXTRA, _fExtra, viento, Graphics.TEXT_JUSTIFY_LEFT);

        var lluvia = (_lluvia != null) ? _lluvia.toString() + "%" : "--";
        var uv = "--";
        var color = C_FECHA;
        if (_uv != null) {
            var n = Math.round(_uv).toNumber();
            uv = n.toString();
            color = C_UV[(n < 3) ? 0 : (n < 6) ? 1 : (n < 8) ? 2 : 3];
        }
        var b1 = dc.getTextWidthInPixels(lluvia, _fExtra);
        var b2 = dc.getTextWidthInPixels("UV", _fUv);
        var b3 = dc.getTextWidthInPixels(uv, _fExtra);
        x = CX - ((12 + 4 + b1 + 16 + b2 + 5 + b3) / 2).toNumber();
        dc.drawBitmap(x, 351, _iGota);
        x += 16;
        dc.setColor(C_LLUVIA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, 369 - BASE_EXTRA, _fExtra, lluvia, Graphics.TEXT_JUSTIFY_LEFT);
        x += b1 + 16;
        dc.setColor(C_FECHA, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, 368 - BASE_UV, _fUv, "UV", Graphics.TEXT_JUSTIFY_LEFT);
        x += b2 + 5;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, 369 - BASE_EXTRA, _fExtra, uv, Graphics.TEXT_JUSTIFY_LEFT);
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

    // km/h, o millas por hora si el reloj usa millas
    function textoViento() {
        if (_viento == null) {
            return "--";
        }
        var millas = System.getDeviceSettings().distanceUnits == System.UNIT_STATUTE;
        return Math.round(_viento * (millas ? 2.237 : 3.6)).toNumber().toString();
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

    // Icono según el estado del cielo, o null si está despejado (constantes Weather.CONDITION_*)
    function iconoTiempo(dia) {
        var c = _condicion;
        if (c == null || [0, 23, 40].indexOf(c) >= 0) {
            return null;
        }
        var id = Rez.Drawables.Nubes;
        if ([1, 22, 52].indexOf(c) >= 0) {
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
        if (_iTiempo == null || _iTiempoId != id) {
            _iTiempo = WatchUi.loadResource(id);
            _iTiempoId = id;
        }
        return _iTiempo;
    }
}
