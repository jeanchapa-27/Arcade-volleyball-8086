# ARCADE VOLLEYBALL en ensamblador 8086

Juego de voleibol arcade para uno o dos jugadores escrito en ensamblador 8086 (MASM 5.00).

Se juega en modo gráfico CGA 320x200 con 4 colores. Hay una red en el centro, gravedad, marcador, menú principal, pantalla de Game Over y sonido por el PC speaker. Gana el primer jugador (o la IA) que llega a 5 puntos.

## Archivos Y Link de video:

 `Video` : https://youtu.be/s98psx0h3As 

- `Volley.asm`

## Ensamblado y ejecución

Fue probado en DOSBox 0.74-3 con MASM 5.00 y LINK. El nombre del archivo no debe superar los 8 caracteres, por lo cual el programa se llama `Volley.asm`.

1. Montar la carpeta del proyecto en DOSBox, donde también estén `MASM.EXE` y `LINK.EXE`.

2. Ensamblar:

   ```
   masm /a volley.asm;
   ```

3. Enlazar:

   ```
   link volley;
   ```

4. Ejecutar:

   ```
   volley
   ```

## Controles

**Menú principal**

- `S`: un jugador contra la IA
- `M`: dos jugadores
- `E`: salir a DOS

**Partida**

Jugador izquierdo:

- `A`: mover jugador a la izquierda
- `D`: mover jugador a la derecha

Jugador derecho (sin control de IA):

- `J`: mover jugador a la izquierda
- `L`: mover jugador a la derecha

**Menú de Game Over**

- `R`: jugar de nuevo
- `E`: salir a DOS

## Funcionamiento del juego

- La bola tiene gravedad: en cada actualización de pantalla se suma a su velocidad vertical, así la trayectoria es una parábola.
- Si la bola cae al piso, el punto es para el jugador del lado contrario. Saca quien ganó el punto y la bola aparece encima de su jugador.
- La red central se detecta con colisión entre rectángulos. Si la bola viene desde arriba rebota hacia arriba, y si viene de lado rebota hacia atrás.
- Cuando un jugador golpea la bola, esta sale hacia arriba. La velocidad horizontal depende de qué tan lejos de la red fue el contacto.
- Hay tres sonidos: golpe, punto y una melodía corta de victoria.

## Limitaciones

- Los sonidos bloquean el juego mientras suenan, porque se usa una espera de la interrupción 15h.
- En el modo de dos jugadores, los dos no pueden moverse al mismo tiempo. El programa lee una sola tecla por actualización con la interrupción 16h del BIOS.

## Modificaciones respecto al Pong

1. Modo gráfico CGA 04h (320x200, 4 colores) en lugar del modo 13h.
2. Gravedad: la velocidad vertical aumenta en cada actualización y la bola hace una trayectoria parabólica.
3. Red central con rebote por arriba y de lado, según la posición de la bola en la actualización anterior.
4. Jugadores que se mueven en horizontal, limitados por la pared y la red, y una IA que sigue la bola.
5. El piso da punto al rival, y saca quien gana el punto.
6. Golpe de los jugadores: la bola sale hacia arriba y la velocidad horizontal depende del punto de contacto.
7. Procedimiento `DRAW_RECT` genérico que reemplaza varios bucles de dibujo repetidos. Con él se dibujan los jugadores (con cabeza), la bola (en cruz), la red, el piso y los menús.
8. Sonido por el PIT y el PC speaker: golpe, punto y melodía de victoria.
9. Vaciado del buffer del teclado en cada actualización y velocidad de los jugadores ajustada.
10. `PRINT_COLOR_TEXT` para escribir texto a color en modo gráfico, menú principal y pantalla de Game Over rediseñados, marcador final y nombres de los jugadores sobre sus puntos.
