extends RefCounted
## Poses clave de locomoción de Sprout (en grados).
##
## Cada ciclo (caminar / correr / sprint) tiene 4 poses clave repartidas en la zancada,
## tomando como referencia la PIERNA DERECHA:
##   0.00 = contacto  (pie derecho adelante tocando el suelo)
##   0.25 = recepción (cuerpo sobre la pierna derecha, en lo más bajo/alto según el ciclo)
##   0.50 = impulso   (pierna derecha atrás empujando)
##   0.75 = paso      (pierna derecha cruzando adelante, rodilla arriba)
## El lado izquierdo usa las mismas poses desfasadas medio ciclo (y espejadas).
##
## Cada valor es Vector3(pitch, yaw, roll):
##   pitch: giro sobre el eje "derecha" del personaje. En huesos que cuelgan (piernas, brazos)
##          positivo = hacia adelante. En rodillas negativo = doblar. En codos positivo = doblar.
##          En columna/pecho/cabeza negativo = inclinarse adelante.
##   yaw:   giro sobre el eje vertical (torsión de cadera y pecho).
##   roll:  giro sobre el eje "adelante". En brazos positivo = pegarlos al cuerpo.
##          En muslos positivo = abrir la pierna hacia afuera. En la cadera = ladeo.
## "bob" (metros) sube/baja la cadera, "vaiven" (metros) la mueve de lado,
## "dedos" (grados) cierra los dedos (0 = mano abierta, 80 = puño).

## Caminar usa 8 poses (ciclo clásico de animación), referidas a la pierna derecha:
##   0 contacto (talón der. adelante)  1 bajada (rodilla absorbe el peso)  2 paso (pierna izq. cruza)
##   3 subida (se eleva sobre la punta)  4 contacto izq. (der. atrás en punta)  5 der. despega
##   6 der. cruza (rodilla arriba)  7 der. se estira para el siguiente contacto
## Los brazos van un poco retrasados respecto a las piernas (se ven sueltos, no robóticos).
const CAMINAR := {
	"muslo":   [Vector3(30, 0, 3), Vector3(20, 0, 3), Vector3(4, 0, 3), Vector3(-12, 0, 3),
				Vector3(-26, 0, 3), Vector3(-12, 0, 4), Vector3(18, 0, 4), Vector3(32, 0, 3)],
	"rodilla": [Vector3(-4, 0, 0), Vector3(-24, 0, 0), Vector3(-12, 0, 0), Vector3(-4, 0, 0),
				Vector3(-16, 0, 0), Vector3(-50, 0, 0), Vector3(-64, 0, 0), Vector3(-22, 0, 0)],
	"pie":     [Vector3(-20, 0, 0), Vector3(4, 0, 0), Vector3(4, 0, 0), Vector3(16, 0, 0),
				Vector3(34, 0, 0), Vector3(24, 0, 0), Vector3(4, 0, 0), Vector3(-12, 0, 0)],
	"punta":   [Vector3(0, 0, 0), Vector3(0, 0, 0), Vector3(0, 0, 0), Vector3(-8, 0, 0),
				Vector3(-28, 0, 0), Vector3(-10, 0, 0), Vector3(4, 0, 0), Vector3(6, 0, 0)],
	"brazo":   [Vector3(-22, 0, 32), Vector3(-26, 0, 33), Vector3(-14, 0, 34), Vector3(4, 0, 34),
				Vector3(22, 0, 32), Vector3(26, 0, 31), Vector3(14, 0, 32), Vector3(-4, 0, 33)],
	"codo":    [Vector3(14, 0, 0), Vector3(12, 0, 0), Vector3(16, 0, 0), Vector3(24, 0, 0),
				Vector3(34, 0, 0), Vector3(38, 0, 0), Vector3(30, 0, 0), Vector3(20, 0, 0)],
	"cadera":  [Vector3(0, 8, 0), Vector3(0, 6, 4), Vector3(0, 1, 5), Vector3(0, -4, 2),
				Vector3(0, -8, 0), Vector3(0, -6, -4), Vector3(0, -1, -5), Vector3(0, 4, -2)],
	"columna": [Vector3(-3, -4, 0), Vector3(-1, -3, -1), Vector3(-2, 0, -1), Vector3(-4, 3, 0),
				Vector3(-3, 4, 0), Vector3(-1, 3, 1), Vector3(-2, 0, 1), Vector3(-4, -3, 0)],
	"pecho":   [Vector3(-1, -7, 0), Vector3(1, -5, -2), Vector3(0, 0, -2), Vector3(-2, 5, 0),
				Vector3(-1, 7, 0), Vector3(1, 5, 2), Vector3(0, 0, 2), Vector3(-2, -5, 0)],
	"cabeza":  [Vector3(3, 0, 0), Vector3(6, 0, 2), Vector3(4, 0, 2), Vector3(1, 0, 0),
				Vector3(3, 0, 0), Vector3(6, 0, -2), Vector3(4, 0, -2), Vector3(1, 0, 0)],
	"bob":     [-0.004, -0.03, -0.006, 0.024, -0.004, -0.03, -0.006, 0.024],
	"vaiven":  [0.006, 0.016, 0.02, 0.012, -0.006, -0.016, -0.02, -0.012],
	"dedos":   16.0,
}

## Correr usa 8 poses con fase de vuelo, referidas a la pierna derecha:
##   0 contacto (pie der. cae bajo el cuerpo)  1 amortigua (rodilla absorbe, punto más bajo)
##   2 impulso (der. empuja desde la punta)    3 vuelo (der. queda atrás, ningún pie en el suelo)
##   4 contacto izq. (talón der. sube hacia el glúteo)  5 der. cruza con la rodilla doblada
##   6 rodilla der. arriba al frente (empuje de la izq.)  7 vuelo (der. se estira para apoyar)
## Brazos con bombeo fuerte: atrás más abiertos, adelante el codo se cierra; van un poco retrasados.
const CORRER := {
	"muslo":   [Vector3(38, 0, 0), Vector3(14, 0, 0), Vector3(-22, 0, 0), Vector3(-42, 0, 0),
				Vector3(-20, 0, 0), Vector3(36, 0, 0), Vector3(82, 0, 0), Vector3(62, 0, 0)],
	"rodilla": [Vector3(-16, 0, 0), Vector3(-48, 0, 0), Vector3(-22, 0, 0), Vector3(-62, 0, 0),
				Vector3(-126, 0, 0), Vector3(-138, 0, 0), Vector3(-108, 0, 0), Vector3(-46, 0, 0)],
	"pie":     [Vector3(-10, 0, 0), Vector3(14, 0, 0), Vector3(42, 0, 0), Vector3(52, 0, 0),
				Vector3(42, 0, 0), Vector3(26, 0, 0), Vector3(8, 0, 0), Vector3(-10, 0, 0)],
	"punta":   [Vector3(0, 0, 0), Vector3(0, 0, 0), Vector3(-32, 0, 0), Vector3(-20, 0, 0),
				Vector3(0, 0, 0), Vector3(2, 0, 0), Vector3(6, 0, 0), Vector3(4, 0, 0)],
	"brazo":   [Vector3(-56, 0, 30), Vector3(-64, 0, 31), Vector3(-42, 0, 30), Vector3(2, 0, 28),
				Vector3(50, 0, 26), Vector3(68, 0, 26), Vector3(46, 0, 27), Vector3(-6, 0, 29)],
	"codo":    [Vector3(70, 0, 0), Vector3(64, 0, 0), Vector3(74, 0, 0), Vector3(90, 0, 0),
				Vector3(104, 0, 0), Vector3(112, 0, 0), Vector3(102, 0, 0), Vector3(84, 0, 0)],
	"cadera":  [Vector3(0, 11, 0), Vector3(0, 8, 5), Vector3(0, 1, 4), Vector3(0, -6, 0),
				Vector3(0, -11, 0), Vector3(0, -8, -5), Vector3(0, -1, -4), Vector3(0, 6, 0)],
	"columna": [Vector3(-11, -6, 0), Vector3(-13, -4, 0), Vector3(-11, 0, 0), Vector3(-9, 4, 0),
				Vector3(-11, 6, 0), Vector3(-13, 4, 0), Vector3(-11, 0, 0), Vector3(-9, -4, 0)],
	"pecho":   [Vector3(-5, -11, 0), Vector3(-7, -8, 0), Vector3(-5, 0, 0), Vector3(-3, 8, 0),
				Vector3(-5, 11, 0), Vector3(-7, 8, 0), Vector3(-5, 0, 0), Vector3(-3, -8, 0)],
	"cabeza":  [Vector3(14, 0, 0), Vector3(17, 0, 0), Vector3(15, 0, 0), Vector3(12, 0, 0),
				Vector3(14, 0, 0), Vector3(17, 0, 0), Vector3(15, 0, 0), Vector3(12, 0, 0)],
	"bob":     [-0.012, -0.045, -0.004, 0.045, -0.012, -0.045, -0.004, 0.045],
	"vaiven":  [0.006, 0.016, 0.012, 0.0, -0.006, -0.016, -0.012, 0.0],
	"dedos":   44.0,
}

## A muy alta velocidad: brazos barridos hacia atrás, piernas en círculo, cuerpo muy inclinado.
const SPRINT := {
	"muslo":   [Vector3(64, 0, 0), Vector3(14, 0, 0), Vector3(-56, 0, 0), Vector3(102, 0, 0)],
	"rodilla": [Vector3(-24, 0, 0), Vector3(-58, 0, 0), Vector3(-46, 0, 0), Vector3(-148, 0, 0)],
	"pie":     [Vector3(-6, 0, 0), Vector3(16, 0, 0), Vector3(56, 0, 0), Vector3(26, 0, 0)],
	"punta":   [Vector3(0, 0, 0), Vector3(0, 0, 0), Vector3(-35, 0, 0), Vector3(0, 0, 0)],
	"brazo":   [Vector3(-76, 0, 22), Vector3(-72, 0, 20), Vector3(-66, 0, 22), Vector3(-72, 0, 20)],
	"codo":    [Vector3(14, 0, 0), Vector3(16, 0, 0), Vector3(18, 0, 0), Vector3(16, 0, 0)],
	"cadera":  [Vector3(0, 8, 0), Vector3(0, 0, 3), Vector3(0, -8, 0), Vector3(0, 0, -3)],
	"columna": [Vector3(-14, -3, 0), Vector3(-15, 0, 0), Vector3(-14, 3, 0), Vector3(-15, 0, 0)],
	"pecho":   [Vector3(-10, -4, 0), Vector3(-11, 0, 0), Vector3(-10, 4, 0), Vector3(-11, 0, 0)],
	"cabeza":  [Vector3(26, 0, 0), Vector3(27, 0, 0), Vector3(26, 0, 0), Vector3(27, 0, 0)],
	"bob":     [-0.025, 0.03, -0.025, 0.03],
	"vaiven":  [0.0, 0.01, 0.0, -0.01],
	"dedos":   6.0,
}

## Postura de reposo (se le suman respiración, cambio de peso, mirar y golpeteo con el pie).
const IDLE := {
	"muslo":   Vector3(3, 0, 5),
	"rodilla": Vector3(-9, 0, 0),
	"pie":     Vector3(6, 0, -3),
	"punta":   Vector3(0, 0, 0),
	"brazo":   Vector3(-7, 0, 27),
	"codo":    Vector3(14, 0, 0),
	"cadera":  Vector3(0, 0, 0),
	"columna": Vector3(1, 0, 0),
	"pecho":   Vector3(2, 0, 0),
	"cabeza":  Vector3(2, 0, 0),
	"dedos":   20.0,
}
