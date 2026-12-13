STACK SEGMENT PARA STACK    ; Inicio del stack de 64
	DB 64 DUP (' ')
STACK ENDS                  ; Cierre del stack de 64

DATA SEGMENT PARA 'DATA'

;				 Inicio de los datos

;             			VENTANA
	WINDOW_WIDTH DW 140h    ; Ancho de la ventana, 320 píxeles
	WINDOW_HEIGHT DW 0c8h   ; Altura de la ventana, 200 píxeles
	WINDOW_BOUNDS DW 6      ; Margen de paredes, techo y piso

;                   ESTADO DEL JUEGO
	TIME_AUX DB 0       ; Variable para verificar si cambió el tiempo
	GAME_ACTIVE DB 1    ; Si el juego está activo == 1, si no == 0
	EXITING_GAME DB 0   ; Si == 1, salir del juego
	WINNER_INDEX DB 0   ; El número del jugador que ganó
	CURRENT_SCENE DB 0  ; Si el índice es 0, la escena es el menú principal, 1 es el juego

;						TEXTOS
	TEXT_PLAYER_ONE_POINTS DB '0','$'                                       ; Texto de los puntos del jugador 1
	TEXT_PLAYER_TWO_POINTS DB '0','$'                                       ; Texto de los puntos del jugador 2
	TEXT_PLAYER_ONE_LABEL DB 'Jugador 1','$'                                ; Nombre del jugador 1 sobre sus puntos
	TEXT_PLAYER_TWO_LABEL DB 'Jugador 2','$'                                ; Nombre del jugador 2 sobre sus puntos
	TEXT_GAME_OVER_TITLE DB 'G A M E  O V E R', '$'                         ; texto de la pantalla de game over
	TEXT_GAME_OVER_WINNER DB 'Jugador 0  gana', '$'                         ; Texto para mostrar al ganador, dígito en la posición 8
	TEXT_GAME_OVER_SCORE DB 'Marcador final 0 - 0', '$'                     ; Texto del marcador final, dígitos en posición 15 y 19
	TEXT_GAME_OVER_PLAY_AGAIN DB 'Presiona R para volver a jugar ','$'      ; Mensaje para volver a jugar
	TEXT_GAME_OVER_MAIN_MENU DB 'Presiona E para el menu principal', '$'    ; Mensaje para el menú
	TEXT_MAIN_MENU_TITLE DB 'V O L L E Y B A L L','$'                       ; Título del menú principal
	TEXT_MAIN_MENU_ARCADE DB 'A R C A D E','$'                              ; Texto pequeño sobre el título
	TEXT_MAIN_MENU_SINGLEPLAYER DB 'Un solo jugador - S ','$'               ; Texto para un solo jugador
	TEXT_MAIN_MENU_MULTIPLAYER DB 'MULTIJUGADOR - M ','$'                   ; Texto para multiplayer
	TEXT_MAIN_MENU_EXIT DB 'Salir del juego - E ','$'                       ; Texto para salir del juego

;						BOLA
	BALL_ORIGINAL_X DW 2Eh      ; Posición X inicial de la bola, recalculado en cada saque
	BALL_ORIGINAL_Y DW 64h      ; Posición Y inicial de la bola (centro)
	BALL_X DW 2Eh               ; Posición X actual para la bola
	BALL_Y DW 64h               ; Posición Y actual para la bola
	BALL_SIZE DW 08h            ; ancho y alto de la bola
	BALL_VELOCITY_X DW 00h      ; Velocidad en x para la bola
	BALL_VELOCITY_Y DW 00h      ; Velocidad en y para la bola
	BALL_GRAVITY DW 01h         ; Gravedad, se suma a la velocidad en Y en cada actualización de pantalla
	BALL_HIT_VELOCITY_Y DW 0Eh  ; Velocidad en Y después de golpear la bola, se aplica negativa (hacia arriba)
	BALL_HIT_VELOCITY_X DW 04h  ; Velocidad horizontal mínima con la que sale la bola al ser golpeada

;						JUGADORES E IA
	PLAYER_LEFT_X DW 28h        ; Posición X actual del jugador izquierdo
	PLAYER_LEFT_Y DW 0A4h       ; Posición Y actual del jugador izquierdo
	PLAYER_LEFT_POINTS DB 0     ; Puntaje del jugador uno
	PLAYER_RIGHT_X DW 0E6h      ; Posición X actual del jugador derecho
	PLAYER_RIGHT_Y DW 0A4h      ; Posición Y actual del jugador derecho
	PLAYER_RIGHT_POINTS DB 0    ; Puntaje del jugador 2
	AI_CONTROLLED DB 0          ; Si == 1, la IA controla al jugador derecho
	AI_VELOCITY DW 08h          ; Velocidad del jugador derecho cuando lo controla la IA, píxeles por actualización
	PLAYER_WIDTH DW 14h         ; Ancho de los jugadores
	PLAYER_HEIGHT DW 1Eh        ; Alto de los jugadores
	PLAYER_VELOCITY DW 08h      ; Velocidad de los jugadores, píxeles por tecla leída

;						DATOS DE LA RED
	RED_X DW 9Eh        ; Posición en X
	RED_Y DW 8Ch        ; Posición en Y
	RED_WIDTH DW 04h    ; Ancho de la RED
	RED_HEIGHT DW 36h   ; Alto de la RED

;					    Datos para DRAW_RECT
	RECT_X DW 00h       ; Posición X del rectángulo a dibujar
	RECT_Y DW 00h       ; Posición Y del rectángulo a dibujar
	RECT_WIDTH DW 00h   ; Ancho del rectángulo
	RECT_HEIGHT DW 00h  ; Alto del rectángulo
	RECT_COLOR DB 03h   ; Color del rectángulo (0 negro, 1 cyan, 2 magenta, 3 blanco)

DATA ENDS   ; fin de los datos

CODE SEGMENT PARA 'CODE'

	MAIN PROC FAR
	ASSUME cs:CODE,DS:DATA,SS: STACK    ; Indica al ensamblador qué segmento corresponde a cada registro de segmento
	PUSH DS                             ; Guarda DS, que apunta al PSP
	SUB AX,AX                           ; limpiamos el registro AX, AX = 0
	PUSH AX                             ; Con DS forma la dirección de retorno a DOS
	MOV AX,DATA                         ; AX = dirección del segmento DATA
	MOV DS,AX                           ; DS apunta a DATA
	POP AX                              ; Descarta el 0 que fue guardado
	POP AX                              ; Descarta el DS guardado, la pila queda balanceada

		CALL CLEAR_SCREEN   ; Configuración inicial del modo de video, CGA 04h (320x200)

		CHECK_TIME:     ; Loop principal del juego

			CMP EXITING_GAME,01h    ; Si la variable es 1, entonces comienza el proceso START_EXIT_PROCESS
			JE START_EXIT_PROCESS

			CMP CURRENT_SCENE,00h   ; si la escena es 0, estamos en el menú
			JE SHOW_MAIN_MENU       ; muestra el menú principal

			CMP GAME_ACTIVE,00h     ; Comprobación de la variable GAME_ACTIVE
			JE SHOW_GAME_OVER       ; Si no está activo, salta a SHOW_GAME_OVER

			MOV AH,2Ch  ; Obtener del sistema el tiempo
			INT 21h     ; CH = hora, CL = minutos, DH = segundos, DL = centésimas de segundo

			CMP	DL,TIME_AUX     ; ¿el tiempo actual es igual al anterior (TIME_AUX)?
			JE CHECK_TIME       ; si el tiempo es igual, chequea de nuevo

			; Si es diferente, dibuja de nuevo
			; Si llegamos aquí es porque el tiempo ya pasó

			MOV TIME_AUX,DL     ; Actualiza el tiempo

			CALL CLEAR_SCREEN   ; Limpia la pantalla reiniciando el modo de video
			CALL DRAW_FLOOR     ; Dibuja el piso

			CALL MOVE_BALL  ; Mueve la bola antes de dibujarla
			CALL DRAW_BALL  ; dibuja la bola
			CALL DRAW_RED   ; Dibujo de la RED

			CALL MOVE_PLAYERS   ; Revisa las teclas y mueve a los jugadores
			CALL DRAW_PLAYERS   ; Dibuja a los jugadores con la posición actualizada
			CALL DRAW_UI        ; Dibujar interfaz de usuario
			JMP CHECK_TIME      ; Vuelve al inicio del bucle

			SHOW_GAME_OVER:                 ; pantalla de game over
				CALL DRAW_GAME_OVER_MENU    ; espera la tecla R o E
				JMP CHECK_TIME

			SHOW_MAIN_MENU:             ; menú principal
				CALL DRAW_MAIN_MENU     ; espera la tecla S, M o E
				JMP CHECK_TIME

			START_EXIT_PROCESS:             ; salida del juego
				CALL CONCLUDE_EXIT_GAME     ; vuelve al modo texto y termina el programa

			RET     ; el programa termina con 4Ch
	MAIN ENDP

	; Procesa el movimiento de la bola y sus colisiones con los bordes y los jugadores
	MOVE_BALL PROC NEAR

		; Movimiento horizontal
		MOV AX,BALL_VELOCITY_X  ; AX = velocidad en X de la bola
		ADD BALL_X,AX           ; mueve la bola en X

		; Borde izquierdo
		MOV AX,WINDOW_BOUNDS    ; AX = margen de la pared
		CMP BALL_X,AX
		JL NEG_VELOCITY_X       ; BALL_X < 0 + WINDOW_BOUNDS, rebota en la pared izquierda

		; Borde derecho
		MOV AX,WINDOW_WIDTH
		SUB AX,BALL_SIZE            ; ancho de la ventana - tamaño de la bola
		SUB AX,WINDOW_BOUNDS        ; menos el margen, límite derecho
		CMP BALL_X,AX               ; BALL_X > WINDOW_WIDTH - BALL_SIZE - WINDOW_BOUNDS
		JG NEG_VELOCITY_X           ; rebota en la pared derecha
		JMP MOVE_BALL_VERTICALLY    ; si no rebotó, sigue con el movimiento vertical

		NEG_VELOCITY_X:                 ; Invierte la dirección en X de la bola
			NEG BALL_VELOCITY_X         ; BALL_VELOCITY_X = - BALL_VELOCITY_X
			JMP MOVE_BALL_VERTICALLY    ; sigue con el movimiento vertical

		GIVE_POINT_TO_PLAYER_ONE:       ; Da un punto al jugador uno y reinicia la posición del balón
			INC PLAYER_LEFT_POINTS      ; Incrementar punto al jugador 1
			MOV AX,PLAYER_WIDTH         ; el que gana el punto saca, la bola sale encima de su jugador
			SUB AX,BALL_SIZE            ; ancho del jugador - tamaño de la bola
			SHR AX,1                    ; AX = (PLAYER_WIDTH - BALL_SIZE) / 2, para centrar la bola
			ADD AX,PLAYER_LEFT_X        ; más la posición del jugador, la bola queda encima
			MOV BALL_ORIGINAL_X,AX      ; nueva posición X de la bola
			CALL RESET_BALL_POSITION    ; Regresa la bola a su posición de saque

			CALL UPDATE_TEXT_PLAYER_ONE_POINTS  ; Actualiza el texto con los puntos del jugador 1

			CALL SOUND_POINT    ; suena el sonido del punto

			CMP PLAYER_LEFT_POINTS, 05h     ; Revisar si el jugador 1 tiene 5 puntos
			JGE GAME_OVER                   ; Si el jugador tiene 5 puntos, ir a GAME_OVER
			RET                             ; si no llegó a 5, sigue el juego

		GIVE_POINT_TO_PLAYER_TWO:       ; Da punto al jugador dos y reinicia la posición del balón
			INC PLAYER_RIGHT_POINTS     ; Incrementar punto al jugador 2
			MOV AX,PLAYER_WIDTH         ; el que gana el punto saca, la bola sale encima de su jugador
			SUB AX,BALL_SIZE            ; ancho del jugador - tamaño de la bola
			SHR AX,1                    ; AX = (PLAYER_WIDTH - BALL_SIZE) / 2, para centrar la bola
			ADD AX,PLAYER_RIGHT_X       ; más la posición del jugador, la bola queda encima de él
			MOV BALL_ORIGINAL_X,AX      ; nueva posición X de la bola
			CALL RESET_BALL_POSITION    ; Regresa la bola a su posición de saque

			CALL UPDATE_TEXT_PLAYER_TWO_POINTS  ; Actualiza el texto con los puntos del jugador 2

			CALL SOUND_POINT    ; suena el sonido del punto

			CMP PLAYER_RIGHT_POINTS, 05h    ; Revisar si el jugador 2 tiene 5 puntos
			JGE GAME_OVER                   ; Si el jugador tiene 5 puntos, ir a GAME_OVER
			RET                             ; si no llegó a 5, sigue el juego

		GAME_OVER:                          ; Si algún jugador tiene 5 puntos
			CMP PLAYER_LEFT_POINTS, 05h     ; verifica qué jugador tiene 5 puntos
			JNL WINNER_IS_PLAYER_ONE        ; Si el jugador 1 tiene 5 puntos es el ganador
			JMP WINNER_IS_PLAYER_TWO        ; El jugador 2 es el ganador

			WINNER_IS_PLAYER_ONE:
				mov WINNER_INDEX,01h    ; Actualiza el número del ganador
				JMP CONTINUE_GAME_OVER

			WINNER_IS_PLAYER_TWO:
				mov WINNER_INDEX,02h    ; Actualiza el número del ganador
				JMP CONTINUE_GAME_OVER

			CONTINUE_GAME_OVER:
				CALL SOUND_WIN  ; suena la melodía de victoria

				MOV AL,PLAYER_LEFT_POINTS           ; guarda el marcador final antes de reiniciar los puntos
				ADD AL,30h                          ; número a ascii
				MOV [TEXT_GAME_OVER_SCORE+15],AL    ; guarda el dígito en la posición 15 del texto
				MOV AL,PLAYER_RIGHT_POINTS          ; marcador del jugador 2
				ADD AL,30h                          ; número a ascii
				MOV [TEXT_GAME_OVER_SCORE+19],AL    ; guarda el dígito en la posición 19 del texto
				MOV PLAYER_LEFT_POINTS, 00h         ; Reinicio de puntos
				MOV PLAYER_RIGHT_POINTS, 00h        ; Reinicio de puntos
				CALL UPDATE_TEXT_PLAYER_ONE_POINTS  ; Regresa el texto del jugador 1 a 0
				CALL UPDATE_TEXT_PLAYER_TWO_POINTS  ; Regresa el texto del jugador 2 a 0
				MOV GAME_ACTIVE,00h                 ; Detiene el juego
				RET                                 ; regresa al bucle principal

		MOVE_BALL_VERTICALLY:
		; Movimiento vertical
		MOV AX,BALL_GRAVITY     ; AX = gravedad
		ADD BALL_VELOCITY_Y,AX  ; Aumento de la velocidad por gravedad
		MOV AX,BALL_VELOCITY_Y  ; AX = velocidad en Y
		ADD BALL_Y,AX           ; mueve la bola en Y

		; Borde superior
		MOV AX, WINDOW_BOUNDS   ; AX = margen del techo
		CMP BALL_Y,AX           ; BALL_Y < WINDOW_BOUNDS
		JL NEG_VELOCITY_Y       ; si toca el techo, rebota

		; Borde inferior
		MOV AX,WINDOW_HEIGHT
		SUB AX,BALL_SIZE                ; alto de la ventana - tamaño de la bola
		SUB AX,WINDOW_BOUNDS            ; menos el margen, límite del piso
		CMP BALL_Y,Ax                   ; ¿la bola pasó el límite del piso?
		JG CHECK_FLOOR_SIDE             ; BALL_Y > WINDOW_HEIGHT - BALL_SIZE - WINDOW_BOUNDS, la bola tocó el piso
		JMP CHECK_COLLISION_WITH_RED    ; si no rebota con techo o piso, revisa la RED

		NEG_VELOCITY_Y:             ; Invierte la dirección en Y de la bola
			NEG BALL_VELOCITY_Y     ; BALL_VELOCITY_Y = - BALL_VELOCITY_Y
			RET                     ; rebota en el techo y termina

		; Revisa en qué lado cayó la bola, el punto es para el jugador del otro lado
		CHECK_FLOOR_SIDE:
			MOV AX,WINDOW_WIDTH             ; AX = ancho de la ventana
			SHR AX,1                        ; AX = WINDOW_WIDTH / 2 (la red)
			CMP BALL_X,AX
			JL BALL_FELL_LEFT_SIDE          ; BALL_X < mitad, cayó en el lado izquierdo
			JMP GIVE_POINT_TO_PLAYER_ONE    ; cayó en el lado derecho, punto al jugador 1

			BALL_FELL_LEFT_SIDE:
				JMP GIVE_POINT_TO_PLAYER_TWO    ; cayó en el lado izquierdo, punto al jugador 2

		; Verificación si la bola choca con la red
		CHECK_COLLISION_WITH_RED:
		; BALL_X + BALL_SIZE > RED_X && BALL_X < RED_X + RED_WIDTH
		; && BALL_Y + BALL_SIZE > RED_Y && BALL_Y < RED_Y + RED_HEIGHT

		MOV AX,BALL_X
		ADD AX,BALL_SIZE                        ; borde derecho de la bola
		CMP AX,RED_X
		JNG CHECK_COLLISION_WITH_RIGHT_PLAYER   ; si no hay colisión con la red, revisa a los jugadores

		MOV AX,RED_X
		ADD AX,RED_WIDTH                        ; borde derecho de la red
		CMP BALL_X,AX
		JNL CHECK_COLLISION_WITH_RIGHT_PLAYER   ; si está a la derecha de la red, no hay colisión

		MOV AX,BALL_Y
		ADD AX,BALL_SIZE                        ; borde de abajo de la bola
		CMP AX,RED_Y
		JNG CHECK_COLLISION_WITH_RIGHT_PLAYER   ; no hay colisión, está arriba de la red

		MOV AX,RED_Y
		ADD AX,RED_HEIGHT                       ; borde de abajo de la red
		CMP BALL_Y,AX
		JNL CHECK_COLLISION_WITH_RIGHT_PLAYER   ; si está debajo de la red, no hay colisión

		; si llega a este punto, la bola colisiona con la red
		; parte de abajo de la bola en el frame anterior = BALL_Y + BALL_SIZE - BALL_VELOCITY_Y
		MOV AX,BALL_Y
		ADD AX,BALL_SIZE
		SUB AX,BALL_VELOCITY_Y
		CMP AX,RED_Y
		JG BOUNCE_ON_RED_SIDE   ; si ya estaba a la altura de la red, chocó de lado

		NEG BALL_VELOCITY_Y     ; estaba arriba de la red, rebota hacia arriba
		MOV AX,RED_Y
		SUB AX,BALL_SIZE        ; RED_Y - BALL_SIZE
		MOV BALL_Y,AX           ; deja la bola justo encima de la red para que no quede dentro
		RET                     ; termina, ya rebotó

		BOUNCE_ON_RED_SIDE:
			NEG BALL_VELOCITY_X     ; invierte la velocidad horizontal de la bola
			RET                     ; termina, ya rebotó

		; Verificación si la bola choca con el jugador derecho
		CHECK_COLLISION_WITH_RIGHT_PLAYER:
		; maxX1 > minX2 && minX1 < maxX2 && maxY1 > minY2 && minY1 < maxY2
		; BALL_X + BALL_SIZE > PLAYER_RIGHT_X && BALL_X < PLAYER_RIGHT_X + PLAYER_WIDTH
		; && BALL_Y + BALL_SIZE > PLAYER_RIGHT_Y && BALL_Y < PLAYER_RIGHT_Y + PLAYER_HEIGHT

		MOV AX,BALL_X
		ADD AX,BALL_SIZE                        ; borde derecho de la bola
		CMP AX,PLAYER_RIGHT_X
		JNG CHECK_COLLISION_WITH_LEFT_PLAYER    ; si no hay colisión, revisa al jugador izquierdo

		MOV AX,PLAYER_RIGHT_X
		ADD AX,PLAYER_WIDTH                     ; borde derecho del jugador
		CMP BALL_x,AX
		JNL CHECK_COLLISION_WITH_LEFT_PLAYER    ; si no hay colisión, revisa al jugador izquierdo

		MOV AX,BALL_Y
		ADD AX,BALL_SIZE                        ; borde de abajo de la bola
		CMP AX,PLAYER_RIGHT_Y
		JNG CHECK_COLLISION_WITH_LEFT_PLAYER    ; si no hay colisión, revisa al jugador izquierdo

		MOV AX,PLAYER_RIGHT_Y
		ADD AX,PLAYER_HEIGHT                    ; borde de abajo del jugador
		CMP BALL_Y,AX
		JNL CHECK_COLLISION_WITH_LEFT_PLAYER    ; si no hay colisión, revisa al jugador izquierdo

		; si llega a este punto, la bola colisiona con el jugador derecho
		MOV AX,BALL_HIT_VELOCITY_Y
		NEG AX                  ; hacia arriba la velocidad en Y es negativa
		MOV BALL_VELOCITY_Y,AX  ; la bola sale lanzada hacia arriba

		; el jugador derecho manda la bola hacia la izquierda
		; mientras más cerca de la red toca la bola, más fuerte sale
		MOV AX,PLAYER_RIGHT_X
		ADD AX,PLAYER_WIDTH
		SUB AX,BALL_X               ; AX = distancia desde el borde derecho del jugador hasta la bola
		SHR AX,1
		SHR AX,1
		SHR AX,1                    ; AX = AX / 8
		ADD AX,BALL_HIT_VELOCITY_X  ; velocidad mínima + extra por el punto de contacto
		NEG AX                      ; hacia la izquierda la velocidad en X es negativa
		MOV BALL_VELOCITY_X,AX
		CALL SOUND_HIT              ; suena el golpe
		RET                         ; termina, ya hubo golpe

		; Verificación si la bola choca con el jugador izquierdo
		CHECK_COLLISION_WITH_LEFT_PLAYER:
		; maxX1 > minX2 && minX1 < maxX2 && maxY1 > minY2 && minY1 < maxY2
		; BALL_X + BALL_SIZE > PLAYER_LEFT_X && BALL_X < PLAYER_LEFT_X + PLAYER_WIDTH
		; && BALL_Y + BALL_SIZE > PLAYER_LEFT_Y && BALL_Y < PLAYER_LEFT_Y + PLAYER_HEIGHT

		MOV AX,BALL_X
		ADD AX,BALL_SIZE            ; borde derecho de la bola
		CMP AX,PLAYER_LEFT_X
		JNG EXIT_COLLISION_CHECK    ; si no hay colisión, ya no hay más jugadores que revisar

		MOV AX,PLAYER_LEFT_X
		ADD AX,PLAYER_WIDTH         ; borde derecho del jugador
		CMP BALL_X,AX
		JNL EXIT_COLLISION_CHECK    ; sin colisión

		MOV AX,BALL_Y
		ADD AX,BALL_SIZE            ; borde de abajo de la bola
		CMP AX,PLAYER_LEFT_Y
		JNG EXIT_COLLISION_CHECK    ; sin colisión

		MOV AX,PLAYER_LEFT_Y
		ADD AX,PLAYER_HEIGHT        ; borde de abajo del jugador
		CMP BALL_Y,AX
		JNL EXIT_COLLISION_CHECK    ; sin colisión

		; si llega a este punto, la bola colisiona con el jugador izquierdo
		MOV AX,BALL_HIT_VELOCITY_Y
		NEG AX                  ; hacia arriba la velocidad en Y es negativa
		MOV BALL_VELOCITY_Y,AX  ; la bola sale lanzada hacia arriba

		; el jugador izquierdo manda la bola hacia la derecha
		; mientras más cerca de la red toca la bola, más fuerte sale
		MOV AX,BALL_X
		ADD AX,BALL_SIZE
		SUB AX,PLAYER_LEFT_X        ; AX = distancia desde el borde izquierdo del jugador hasta la bola
		SHR AX,1
		SHR AX,1
		SHR AX,1                    ; AX = AX / 8
		ADD AX,BALL_HIT_VELOCITY_X  ; velocidad mínima + extra por el punto de contacto
		MOV BALL_VELOCITY_X,AX
		CALL SOUND_HIT              ; suena el golpe
		EXIT_COLLISION_CHECK:
		RET                         ; regresa al bucle principal

	MOVE_BALL ENDP

	; Procesa el movimiento de los jugadores según la tecla presionada
	MOVE_PLAYERS PROC NEAR

		; REVISIÓN SI SE PRESIONÓ ALGUNA TECLA
		MOV AH,01h                      ; revisa si hay una tecla en el buffer
		INT 16h                         ; sin sacarla del buffer
		JNZ READ_KEY                    ; Si ZF = 0 hay una tecla esperando
		MOV AL,00h                      ; si no hay tecla, AL = 0 para que ningún jugador se mueva
		JMP CHECK_LEFT_PLAYER_MOVEMENT  ; sigue con el movimiento

		READ_KEY:
			MOV AH,00h  ; saca la tecla del buffer, queda en AL
			INT 16h
			MOV CL,AL   ; guarda la tecla, porque la función de abajo usa AL
			MOV AH,0Ch  ; vacía el buffer del teclado
			MOV AL,00h  ; 0 = solo vaciar, no esperar otra tecla
			INT 21h     ; ejecuta el vaciado
			MOV AL,CL   ; recupera la tecla

		; movimiento del jugador izquierdo
		CHECK_LEFT_PLAYER_MOVEMENT:
			; si A fue presionada mover a la izquierda
			CMP AL,61h  ; 'a'
			JE MOVE_LEFT_PLAYER_LEFT
			CMP AL,41h  ; 'A'
			JE MOVE_LEFT_PLAYER_LEFT

			; si D fue presionada mover a la derecha
			CMP AL,64h                          ; 'd'
			JE MOVE_LEFT_PLAYER_RIGHT
			CMP AL,44h                          ; 'D'
			JE MOVE_LEFT_PLAYER_RIGHT
			JMP CHECK_RIGHT_PLAYER_MOVEMENT     ; ninguna tecla del jugador izquierdo, sigue con el derecho

			MOVE_LEFT_PLAYER_LEFT:
				MOV BX,PLAYER_VELOCITY  ; BX = velocidad del jugador
				SUB PLAYER_LEFT_X,BX    ; mueve al jugador a la izquierda

				; Revisa que no se salga por la izquierda
				MOV BX,WINDOW_BOUNDS                ; BX = margen izquierdo
				CMP PLAYER_LEFT_X,BX                ; ¿se salió por la izquierda?
				JL FIX_PLAYER_LEFT_LEFT_POSITION    ; si se salió, lo regresa al margen
				JMP CHECK_RIGHT_PLAYER_MOVEMENT     ; si no, sigue con el jugador derecho

				FIX_PLAYER_LEFT_LEFT_POSITION:
					MOV PLAYER_LEFT_X,BX                ; lo deja en el margen
					JMP CHECK_RIGHT_PLAYER_MOVEMENT     ; sigue con el jugador derecho

			MOVE_LEFT_PLAYER_RIGHT:
				MOV BX,PLAYER_VELOCITY  ; BX = velocidad del jugador
				ADD PLAYER_LEFT_X,BX    ; mueve al jugador a la derecha

				; Revisa que no pase de la red
				MOV BX,RED_X                        ; BX = posición X de la red
				SUB BX,PLAYER_WIDTH                 ; menos el ancho del jugador, límite derecho
				CMP PLAYER_LEFT_X,BX                ; ¿pasó la red?
				JG FIX_PLAYER_LEFT_RIGHT_POSITION   ; si pasó, lo regresa al límite
				JMP CHECK_RIGHT_PLAYER_MOVEMENT     ; si no, sigue con el jugador derecho

				FIX_PLAYER_LEFT_RIGHT_POSITION:
					MOV PLAYER_LEFT_X,BX                ; lo deja en el límite
					JMP CHECK_RIGHT_PLAYER_MOVEMENT     ; sigue con el jugador derecho

		; movimiento del jugador derecho
		CHECK_RIGHT_PLAYER_MOVEMENT:

			CMP AI_CONTROLLED,01h   ; ¿el jugador derecho lo controla la IA?
			JE CONTROL_BY_AI        ; si es la IA, salta a su control

			; JUGADOR CONTROLADO POR USUARIO
			CHECK_FOR_KEYS:
				; si J fue presionada mover a la izquierda
				CMP AL,6Ah  ; 'j'
				JE MOVE_RIGHT_PLAYER_LEFT
				CMP AL,4Ah  ; 'J'
				JE MOVE_RIGHT_PLAYER_LEFT

				; si L fue presionada mover a la derecha
				CMP AL,6Ch                  ; 'l'
				JE MOVE_RIGHT_PLAYER_RIGHT
				CMP AL,4Ch                  ; 'L'
				JE MOVE_RIGHT_PLAYER_RIGHT
				JMP EXIT_PLAYER_MOVEMENT    ; el jugador no se mueve

			; Jugador controlado por la IA
			CONTROL_BY_AI:

				; Verifica si la bola está a la izquierda del jugador
				; Si está a la izquierda, mover a la izquierda
				MOV BX,BALL_X               ; BX = posición X de la bola
				ADD BX,BALL_SIZE            ; más el tamaño, borde derecho de la bola
				CMP BX,PLAYER_RIGHT_X       ; ¿la bola está a la izquierda del jugador?
				JLE MOVE_RIGHT_PLAYER_LEFT  ; si es así, mueve a la izquierda

				; verifica si la bola está a la derecha del jugador
				; Si está a la derecha, mover a la derecha
				MOV BX,PLAYER_RIGHT_X           ; BX = posición X del jugador
				ADD BX,PLAYER_WIDTH             ; más el ancho, borde derecho del jugador
				CMP BX,BALL_X                   ; ¿la bola está a la derecha del jugador?
				JLE MOVE_RIGHT_PLAYER_RIGHT     ; si es así, mueve a la derecha

				; Si ninguna condición es verdad, no se mueve el jugador
				JMP EXIT_PLAYER_MOVEMENT

			MOVE_RIGHT_PLAYER_LEFT:
				MOV BX,PLAYER_VELOCITY  ; BX = velocidad del jugador
				CMP AI_CONTROLLED,01h   ; si el jugador es de la IA usa su velocidad
				JNE APPLY_RIGHT_PLAYER_LEFT
				MOV BX,AI_VELOCITY      ; BX = velocidad de la IA
				APPLY_RIGHT_PLAYER_LEFT:
				SUB PLAYER_RIGHT_X,BX   ; mueve al jugador a la izquierda

				; Revisa que no pase de la red
				MOV BX,RED_X                        ; BX = posición X de la red
				ADD BX,RED_WIDTH                    ; más el ancho de la red, límite izquierdo
				CMP PLAYER_RIGHT_X,BX               ; ¿pasó la red?
				JL FIX_PLAYER_RIGHT_LEFT_POSITION   ; si pasó, lo regresa al límite
				JMP EXIT_PLAYER_MOVEMENT            ; si no, termina el movimiento

				FIX_PLAYER_RIGHT_LEFT_POSITION:
					MOV PLAYER_RIGHT_X,BX       ; lo deja en el límite
					JMP EXIT_PLAYER_MOVEMENT    ; termina el movimiento

			MOVE_RIGHT_PLAYER_RIGHT:
				MOV BX,PLAYER_VELOCITY  ; BX = velocidad del jugador
				CMP AI_CONTROLLED,01h   ; si el jugador es de la IA usa su velocidad
				JNE APPLY_RIGHT_PLAYER_RIGHT
				MOV BX,AI_VELOCITY      ; BX = velocidad de la IA
				APPLY_RIGHT_PLAYER_RIGHT:
				ADD PLAYER_RIGHT_X,BX   ; mueve al jugador a la derecha

				; Revisa que no se salga por la derecha
				MOV BX,WINDOW_WIDTH                 ; BX = ancho de la ventana
				SUB BX,WINDOW_BOUNDS                ; menos el margen
				SUB BX,PLAYER_WIDTH                 ; menos el ancho del jugador, límite derecho
				CMP PLAYER_RIGHT_X,BX               ; ¿se salió por la derecha?
				JG FIX_PLAYER_RIGHT_RIGHT_POSITION  ; si se salió, lo regresa al límite
				JMP EXIT_PLAYER_MOVEMENT            ; si no, termina el movimiento

				FIX_PLAYER_RIGHT_RIGHT_POSITION:
					MOV PLAYER_RIGHT_X,BX       ; lo deja en el límite
					JMP EXIT_PLAYER_MOVEMENT    ; termina el movimiento

		EXIT_PLAYER_MOVEMENT:

		RET     ; regresa al bucle principal
	MOVE_PLAYERS ENDP

	; Regresa la bola a su posición de saque
	RESET_BALL_POSITION PROC NEAR
		MOV AX,BALL_ORIGINAL_X  ; X de saque
		MOV BALL_X,AX           ; BALL_X = posición de saque

		MOV AX,BALL_ORIGINAL_Y      ; Y original
		MOV BALL_Y, AX              ; BALL_Y = posición original
		MOV BALL_VELOCITY_Y,00h     ; Reinicia la velocidad en Y
		MOV BALL_VELOCITY_X,00h     ; La bola cae derecha

		RET
	RESET_BALL_POSITION ENDP

	; Reproduce un tono en el PC speaker
	; El divisor del PIT va en AX (1193180 / frecuencia), la duración en CX:DX en microsegundos
	PLAY_TONE PROC NEAR

		PUSH AX         ; guarda el divisor
		MOV AL,0B6h     ; canal 2 del PIT, modo 3 (onda cuadrada)
		OUT 43h,AL      ; manda el comando al puerto 43h
		POP AX          ; recupera el divisor
		OUT 42h,AL      ; byte bajo del divisor
		MOV AL,AH
		OUT 42h,AL      ; byte alto del divisor

		IN AL,61h   ; lee el puerto 61h
		OR AL,03h   ; bits 0 y 1 = conectan el timer con el altavoz
		OUT 61h,AL  ; escribe en el puerto 61h, enciende el altavoz

		MOV AH,86h  ; espera CX:DX microsegundos mientras suena
		INT 15h

		IN AL,61h       ; lee el puerto 61h
		AND AL,0FCh     ; bits 0 y 1 en 0 = apaga el altavoz
		OUT 61h,AL      ; escribe en el puerto 61h, apaga el altavoz

		RET
	PLAY_TONE ENDP

	; Sonido corto cuando un jugador golpea la bola (880 Hz, 30 ms)
	SOUND_HIT PROC NEAR
		MOV AX,054Ch    ; divisor para 880 Hz
		MOV CX,0000h    ; CX:DX = duración en microsegundos
		MOV DX,7530h    ; 30000 microsegundos = 30 ms
		CALL PLAY_TONE
		RET
	SOUND_HIT ENDP

	; Sonido grave cuando alguien anota un punto (440 Hz, 200 ms)
	SOUND_POINT PROC NEAR
		MOV AX,0A98h    ; divisor para 440 Hz
		MOV CX,0003h    ; CX:DX = duración en microsegundos
		MOV DX,0D40h    ; 200000 microsegundos = 200 ms
		CALL PLAY_TONE
		RET
	SOUND_POINT ENDP

	; Melodía de victoria, cuatro notas que suben (do, mi, sol, do agudo, 150 ms cada una)
	SOUND_WIN PROC NEAR
		MOV AX,08E9h    ; 523 Hz
		MOV CX,0002h    ; CX:DX = duración en microsegundos
		MOV DX,49F0h    ; 150000 microsegundos = 150 ms
		CALL PLAY_TONE
		MOV AX,0712h    ; 659 Hz
		MOV CX,0002h
		MOV DX,49F0h
		CALL PLAY_TONE
		MOV AX,05F2h    ; 784 Hz
		MOV CX,0002h
		MOV DX,49F0h
		CALL PLAY_TONE
		MOV AX,0474h    ; 1047 Hz
		MOV CX,0002h
		MOV DX,49F0h
		CALL PLAY_TONE
		RET
	SOUND_WIN ENDP

	; Dibuja un rectángulo relleno, los datos llegan por las variables RECT_
	DRAW_RECT PROC NEAR

		MOV	CX,RECT_X   ; establecer columna inicial
		MOV DX,RECT_Y   ; establecer fila inicial

		DRAW_RECT_HORIZONTAL:
			MOV AH,0Ch          ; inicia la configuración para escribir un píxel
			MOV AL,RECT_COLOR   ; color del rectángulo
			MOV BH,00h          ; colocar página
			INT 10h             ; Ejecuta la configuración con la interrupción

			INC CX                      ; siguiente columna
			MOV AX,CX                   ; CX - RECT_X < RECT_WIDTH, sigue en la misma fila
			SUB AX,RECT_X
			CMP AX,RECT_WIDTH
			JL DRAW_RECT_HORIZONTAL     ; si falta ancho, sigue con el siguiente píxel

			MOV CX,RECT_X   ; restablecer la columna inicial
			INC DX          ; avanzamos una línea

			MOV AX,DX                   ; DX - RECT_Y < RECT_HEIGHT, sigue con la siguiente fila
			SUB AX,RECT_Y
			CMP AX,RECT_HEIGHT
			JL DRAW_RECT_HORIZONTAL     ; si falta alto, sigue con la siguiente fila

		RET
	DRAW_RECT ENDP

	; Dibuja la bola como dos barras cruzadas para que parezca redonda
	DRAW_BALL PROC NEAR

		; barra horizontal
		MOV AX,BALL_X
		MOV RECT_X,AX
		MOV AX,BALL_Y
		ADD AX,02h          ; baja 2 píxeles para quedar en el centro
		MOV RECT_Y,AX
		MOV AX,BALL_SIZE
		MOV RECT_WIDTH,AX
		SUB AX,04h
		MOV RECT_HEIGHT,AX  ; alto = BALL_SIZE - 4
		MOV RECT_COLOR,03h  ; color blanco
		CALL DRAW_RECT

		; barra vertical
		MOV AX,BALL_X
		ADD AX,02h          ; se mueve 2 píxeles para quedar en el centro
		MOV RECT_X,AX
		MOV AX,BALL_Y
		MOV RECT_Y,AX
		MOV AX,BALL_SIZE
		MOV RECT_HEIGHT,AX
		SUB AX,04h
		MOV RECT_WIDTH,AX   ; ancho = BALL_SIZE - 4
		CALL DRAW_RECT      ; el color sigue siendo blanco

		RET
	DRAW_BALL ENDP

	; Dibuja la RED, un poste blanco con una banda de color arriba
	DRAW_RED PROC NEAR

		; poste de la red
		MOV AX,RED_X
		MOV RECT_X,AX
		MOV AX,RED_Y
		MOV RECT_Y,AX
		MOV AX,RED_WIDTH
		MOV RECT_WIDTH,AX
		MOV AX,RED_HEIGHT
		MOV RECT_HEIGHT,AX
		MOV RECT_COLOR,03h  ; color blanco
		CALL DRAW_RECT

		; banda superior de la red
		MOV AX,RED_X
		SUB AX,02h              ; sobresale 2 píxeles a cada lado
		MOV RECT_X,AX
		MOV AX,RED_Y
		MOV RECT_Y,AX
		MOV AX,RED_WIDTH
		ADD AX,04h
		MOV RECT_WIDTH,AX
		MOV RECT_HEIGHT,04h     ; 4 píxeles de alto
		MOV RECT_COLOR,02h      ; color magenta
		CALL DRAW_RECT

		RET
	DRAW_RED ENDP

	; Dibuja la línea del piso en toda la pantalla
	DRAW_FLOOR PROC NEAR

		MOV RECT_X,00h
		MOV AX,WINDOW_HEIGHT
		SUB AX,WINDOW_BOUNDS
		MOV RECT_Y,AX       ; el piso empieza en WINDOW_HEIGHT - WINDOW_BOUNDS
		MOV AX,WINDOW_WIDTH
		MOV RECT_WIDTH,AX
		MOV AX,WINDOW_BOUNDS
		MOV RECT_HEIGHT,AX
		MOV RECT_COLOR,01h  ; color cyan
		CALL DRAW_RECT

		RET
	DRAW_FLOOR ENDP

	; Dibuja los dos jugadores, cada uno con cuerpo de color y cabeza blanca
	DRAW_PLAYERS PROC NEAR

		; cuerpo del jugador izquierdo
		MOV AX,PLAYER_LEFT_X
		MOV RECT_X,AX
		MOV AX,PLAYER_LEFT_Y
		ADD AX,0Ah          ; el cuerpo empieza debajo de la cabeza
		MOV RECT_Y,AX
		MOV AX,PLAYER_WIDTH
		MOV RECT_WIDTH,AX
		MOV AX,PLAYER_HEIGHT
		SUB AX,0Ah          ; alto del jugador menos la cabeza
		MOV RECT_HEIGHT,AX
		MOV RECT_COLOR,01h  ; cuerpo cyan
		CALL DRAW_RECT

		; cabeza del jugador izquierdo
		MOV AX,PLAYER_LEFT_X
		ADD AX,04h              ; centrada sobre el cuerpo
		MOV RECT_X,AX
		MOV AX,PLAYER_LEFT_Y
		MOV RECT_Y,AX
		MOV AX,PLAYER_WIDTH
		SUB AX,08h              ; ancho menos 8, 4 píxeles por lado
		MOV RECT_WIDTH,AX
		MOV RECT_HEIGHT,0Ah     ; la cabeza mide 10 píxeles de alto
		MOV RECT_COLOR,03h      ; cabeza blanca
		CALL DRAW_RECT

		; cuerpo del jugador derecho
		MOV AX,PLAYER_RIGHT_X
		MOV RECT_X,AX
		MOV AX,PLAYER_RIGHT_Y
		ADD AX,0Ah
		MOV RECT_Y,AX
		MOV AX,PLAYER_WIDTH
		MOV RECT_WIDTH,AX
		MOV AX,PLAYER_HEIGHT
		SUB AX,0Ah
		MOV RECT_HEIGHT,AX
		MOV RECT_COLOR,02h  ; cuerpo magenta
		CALL DRAW_RECT

		; cabeza del jugador derecho
		MOV AX,PLAYER_RIGHT_X
		ADD AX,04h
		MOV RECT_X,AX
		MOV AX,PLAYER_RIGHT_Y
		MOV RECT_Y,AX
		MOV AX,PLAYER_WIDTH
		SUB AX,08h
		MOV RECT_WIDTH,AX
		MOV RECT_HEIGHT,0Ah
		MOV RECT_COLOR,03h  ; cabeza blanca
		CALL DRAW_RECT

		RET
	DRAW_PLAYERS ENDP

	; Dibuja el fondo de los menús, la banda del título y la cancha con la red y los jugadores
	DRAW_MENU_BACKGROUND PROC NEAR

		; Dibujar la banda del título, franja magenta con una línea cyan arriba y otra abajo
		MOV RECT_X,28h          ; X inicial de la banda
		MOV RECT_WIDTH,0F0h     ; 240 píxeles de ancho, centrada en la pantalla
		MOV RECT_HEIGHT,02h
		MOV RECT_COLOR,01h      ; color cyan
		MOV RECT_Y,16h          ; línea superior
		CALL DRAW_RECT
		MOV RECT_Y,30h          ; línea inferior
		CALL DRAW_RECT
		MOV RECT_Y,18h          ; franja magenta entre las dos lineas
		MOV RECT_HEIGHT,18h
		MOV RECT_COLOR,02h      ; color magenta
		CALL DRAW_RECT

		; Dibujar la escena de fondo, la cancha con la red y los jugadores
		CALL DRAW_FLOOR
		CALL DRAW_RED
		CALL DRAW_PLAYERS

		RET
	DRAW_MENU_BACKGROUND ENDP

	; Dibuja los nombres y los puntos de cada jugador
	DRAW_UI PROC NEAR

		; Dibujar el nombre del jugador 1 encima de sus puntos
		MOV DH,03h                      ; Iniciar Fila
		MOV DL,02h                      ; Iniciar columna
		MOV BL,01h                      ; Color cyan
		LEA SI,TEXT_PLAYER_ONE_LABEL    ; SI = texto a escribir
		CALL PRINT_COLOR_TEXT

		; Dibujar el nombre del jugador 2 encima de sus puntos
		MOV DH,03h                      ; Iniciar Fila
		MOV DL,1Bh                      ; Iniciar columna
		MOV BL,02h                      ; Color magenta
		LEA SI,TEXT_PLAYER_TWO_LABEL    ; SI = texto a escribir
		CALL PRINT_COLOR_TEXT

		; Dibujar los puntos en la pantalla para el jugador de la izquierda (1)

		MOV AH,02h  ; Iniciar la posición del cursor
		MOV BH,00h  ; Inicio de número página
		MOV DH,04h  ; Iniciar Fila
		MOV DL,06h  ; Iniciar columna
		INT 10h     ; coloca el cursor

		MOV AH,09h                      ; Escribir en la salida estándar
		LEA DX,TEXT_PLAYER_ONE_POINTS   ; dar a DX un puntero para el string TEXT_PLAYER_ONE_POINTS
		INT 21h                         ; Imprimir el string

		; Dibujar los puntos en la pantalla para el jugador de la derecha (2)
		MOV AH,02h  ; Iniciar la posición del cursor
		MOV BH,00h  ; Inicio de número página
		MOV DH,04h  ; Iniciar Fila
		MOV DL,1Fh  ; Iniciar columna
		INT 10h     ; coloca el cursor

		MOV AH,09h                      ; Escribir en la salida estándar
		LEA DX,TEXT_PLAYER_TWO_POINTS   ; dar a DX un puntero para el string TEXT_PLAYER_TWO_POINTS
		INT 21h                         ; Imprimir el string

		RET
	DRAW_UI ENDP

	; Pasa los puntos del jugador 1 (número) a texto para poder dibujarlos
	UPDATE_TEXT_PLAYER_ONE_POINTS PROC NEAR

		XOR AX,AX                   ; limpiamos AX
		MOV AL,PLAYER_LEFT_POINTS   ; AL = puntos del jugador 1, por ejemplo 2

		; antes de imprimir hay que pasar el número a su caracter ascii
		; número a ascii se suma 30h, ascii a número se resta 30h
		ADD AL,30h                          ; AL = '2'
		MOV [TEXT_PLAYER_ONE_POINTS],AL     ; guardamos el caracter en la primera posición del texto

		RET
	UPDATE_TEXT_PLAYER_ONE_POINTS ENDP

	; Pasa los puntos del jugador 2 (número) a texto para poder dibujarlos
	UPDATE_TEXT_PLAYER_TWO_POINTS PROC NEAR

		XOR AX,AX                   ; limpiamos AX
		MOV AL,PLAYER_RIGHT_POINTS  ; AL = puntos del jugador 2, por ejemplo 2

		; antes de imprimir hay que pasar el número a su caracter ascii
		; número a ascii se suma 30h, ascii a número se resta 30h
		ADD AL,30h                          ; AL = '2'
		MOV [TEXT_PLAYER_TWO_POINTS],AL     ; guardamos el caracter en la primera posición del texto

		RET
	UPDATE_TEXT_PLAYER_TWO_POINTS ENDP

	; Dibuja el menú de game over con el ganador y los puntos
	DRAW_GAME_OVER_MENU PROC NEAR

		CALL CLEAR_SCREEN   ; Limpiar la pantalla antes de mostrar el menú

		; Dibujar el fondo, la banda del título y la cancha
		CALL DRAW_MENU_BACKGROUND

		; Mostrar el título de game over sobre la banda
		MOV DH,04h                      ; Iniciar Fila
		MOV DL,0Ch                      ; Iniciar columna
		MOV BL,03h                      ; Color blanco
		LEA SI,TEXT_GAME_OVER_TITLE     ; SI = texto a escribir
		CALL PRINT_COLOR_TEXT

		; MOSTRAR EL JUGADOR GANADOR
		CALL UPDATE_WINNER_TEXT     ; pone el número del ganador en el texto

		MOV BL,01h                      ; Color cyan si ganó el jugador 1
		CMP WINNER_INDEX,01h            ; ¿ganó el jugador 1?
		JE PRINT_WINNER_TEXT            ; si es así, deja el cyan
		MOV BL,02h                      ; Color magenta si ganó el jugador 2
		PRINT_WINNER_TEXT:
		MOV DH,08h                      ; Iniciar Fila
		MOV DL,0Ch                      ; Iniciar columna
		LEA SI,TEXT_GAME_OVER_WINNER    ; SI = texto a escribir
		CALL PRINT_COLOR_TEXT

		; Mostrar el marcador final
		MOV DH,0Ah                      ; Iniciar Fila
		MOV DL,0Ah                      ; Iniciar columna
		MOV BL,03h                      ; Color blanco
		LEA SI,TEXT_GAME_OVER_SCORE     ; SI = texto a escribir
		CALL PRINT_COLOR_TEXT

		; Mostrar el mensaje de jugar de nuevo
		MOV DH,0Dh                          ; Iniciar Fila
		MOV DL,05h                          ; Iniciar columna
		MOV BL,01h                          ; Color cyan
		LEA SI,TEXT_GAME_OVER_PLAY_AGAIN    ; SI = texto a escribir
		CALL PRINT_COLOR_TEXT

		; Mostrar el mensaje de volver al menú principal
		MOV DH,0Fh                          ; Iniciar Fila
		MOV DL,03h                          ; Iniciar columna
		MOV BL,03h                          ; Color blanco
		LEA SI,TEXT_GAME_OVER_MAIN_MENU     ; SI = texto a escribir
		CALL PRINT_COLOR_TEXT

		; Esperar a presionar una tecla
		MOV AH,00h  ; espera una tecla, queda en AL
		INT 16h

		; Si presiona la tecla R, vuelve a iniciar el juego
		CMP AL,'R'
		JE RESTAR_GAME
		CMP AL,'r'
		JE RESTAR_GAME

		; Si presiona la tecla E, vuelve al menú principal
		CMP AL,'E'
		JE EXIT_TO_MAIN_MENU
		CMP AL,'e'
		JE EXIT_TO_MAIN_MENU
		RET     ; otra tecla, no hace nada y vuelve al bucle

		RESTAR_GAME:
			MOV GAME_ACTIVE,01h     ; reactiva el juego
			RET

		EXIT_TO_MAIN_MENU:
			MOV GAME_ACTIVE, 00h    ; detiene el juego
			MOV CURRENT_SCENE, 00h  ; vuelve al menú principal
			RET
	DRAW_GAME_OVER_MENU ENDP

	; Dibuja el menú principal y espera la tecla para elegir el modo
	DRAW_MAIN_MENU PROC NEAR

		CALL CLEAR_SCREEN   ; limpia la pantalla

		; Dibujar el fondo, la banda del título y la cancha
		CALL DRAW_MENU_BACKGROUND

		; Mostrar ARCADE sobre la banda
		MOV DH,01h                      ; Iniciar Fila
		MOV DL,0Eh                      ; Iniciar columna
		MOV BL,01h                      ; Color cyan
		LEA SI,TEXT_MAIN_MENU_ARCADE    ; SI = texto a escribir
		CALL PRINT_COLOR_TEXT

		; Mostrar el título del menú sobre la banda
		MOV DH,04h                      ; Iniciar Fila
		MOV DL,0Ah                      ; Iniciar columna
		MOV BL,03h                      ; Color blanco
		LEA SI,TEXT_MAIN_MENU_TITLE     ; SI = texto a escribir
		CALL PRINT_COLOR_TEXT

		; Mostrar un solo jugador
		MOV DH,0Ah                          ; Iniciar Fila
		MOV DL,0Ah                          ; Iniciar columna
		MOV BL,01h                          ; Color cyan
		LEA SI,TEXT_MAIN_MENU_SINGLEPLAYER  ; SI = texto a escribir
		CALL PRINT_COLOR_TEXT

		; Mostrar multijugador
		MOV DH,0Ch                          ; Iniciar Fila
		MOV DL,0Ah                          ; Iniciar columna
		MOV BL,01h                          ; Color cyan
		LEA SI,TEXT_MAIN_MENU_MULTIPLAYER   ; SI = texto a escribir
		CALL PRINT_COLOR_TEXT

		; Mostrar la salida del juego
		MOV DH,0Eh                  ; Iniciar Fila
		MOV DL,0Ah                  ; Iniciar columna
		MOV BL,03h                  ; Color blanco
		LEA SI,TEXT_MAIN_MENU_EXIT  ; SI = texto a escribir
		CALL PRINT_COLOR_TEXT

		MAIN_MENU_WAIT_FOR_KEY:
			; Esperar a presionar una tecla
			MOV AH,00h  ; espera una tecla, queda en AL
			INT 16h

			; Revisar qué tecla se presionó
			; Si presiona la tecla S, inicia el juego de un jugador
			CMP AL,'S'
			JE START_SINGLEPLAYER
			CMP AL,'s'
			JE START_SINGLEPLAYER

			; Si presiona la tecla M, inicia el Multijugador
			CMP AL,'M'
			JE START_MULTIPLAYER
			CMP AL,'m'
			JE START_MULTIPLAYER

			; Si presiona la tecla E, sale del juego
			CMP AL,'E'
			JE EXIT_GAME
			CMP AL,'e'
			JE EXIT_GAME
			JMP MAIN_MENU_WAIT_FOR_KEY  ; otra tecla, sigue esperando

		START_SINGLEPLAYER:
			MOV CURRENT_SCENE, 01h  ; escena = juego
			MOV GAME_ACTIVE,01h     ; juego activo
			MOV AI_CONTROLLED,01h   ; la IA controla al jugador derecho
			RET

		START_MULTIPLAYER:
			MOV CURRENT_SCENE,01h   ; escena = juego
			MOV GAME_ACTIVE,01h     ; juego activo
			MOV AI_CONTROLLED,00h   ; sin IA, dos jugadores
			RET

		EXIT_GAME:
			MOV EXITING_GAME,01h    ; activa la salida del juego
			RET

		RET     ; no se llega
	DRAW_MAIN_MENU ENDP

	; Pasa el número del ganador a texto para poder dibujarlo
	UPDATE_WINNER_TEXT PROC NEAR
		MOV AL,WINNER_INDEX                 ; Índice del ganador
		ADD AL,30h                          ; AL = 31h, que es el caracter '1'
		MOV[TEXT_GAME_OVER_WINNER+8],AL     ; actualiza el índice del ganador en el texto (posición 8)

		RET
	UPDATE_WINNER_TEXT ENDP

	; Escribe un texto a color en modo gráfico
	; El texto va en SI (termina en $), la fila en DH, la columna en DL y el color en BL (1 cyan, 2 magenta, 3 blanco)
	PRINT_COLOR_TEXT PROC NEAR

		PRINT_COLOR_CHAR:
			MOV AL,[SI]         ; AL = caracter actual del texto
			CMP AL,'$'
			JE PRINT_COLOR_END  ; si es '$' el texto terminó

			MOV AH,02h  ; coloca el cursor en la fila DH, columna DL
			MOV BH,00h
			INT 10h

			MOV AH,09h  ; escribe el caracter con el color de BL
			MOV BH,00h
			MOV CX,01h  ; un solo caracter
			INT 10h

			INC SI                  ; siguiente caracter
			INC DL                  ; siguiente columna
			JMP PRINT_COLOR_CHAR    ; repite con el siguiente caracter

		PRINT_COLOR_END:
		RET
	PRINT_COLOR_TEXT ENDP

	; Limpia la pantalla reiniciando el modo de video
	CLEAR_SCREEN PROC NEAR

			MOV AH, 00h     ; Configuración de video
			MOV AL,04h      ; Modo de video 04h
			INT 10h         ; Ejecutar la Configuración con la interrupción

			MOV AH,0Bh  ; Configuración del fondo
			MOV BH,00h  ; color de fondo
			MOV BL,00h  ; Color negro para el fondo
			INT 10h     ; Ejecuta la Configuración con la interrupción

			RET
	CLEAR_SCREEN ENDP

	CONCLUDE_EXIT_GAME PROC NEAR    ; Volver al modo texto

		MOV AH, 00h     ; Configuración de video
		MOV AL,02h      ; modo de video 02h (texto)
		INT 10h         ; Ejecutar la Configuración con la interrupción

		MOV AH, 4Ch     ; Termina el programa
		INT 21h         ; Ejecuta la configuración de la interrupción

	CONCLUDE_EXIT_GAME ENDP

CODE ENDS
END