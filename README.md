<p align="center">
  <img src="icono_casa_abandonada.svg" alt="La Casa Abandonada" width="160">
</p>

# La Casa Abandonada

Aventura en primera persona de escape y misterio, en 3D, hecha con **Godot 4**. Camila queda atrapada en la casa de su abuela Inés, desaparecida hace diez años. Para salir tiene que resolver los retos que Inés dejó cuarto por cuarto, con la linterna como única defensa, antes de que **la presencia** que camina con ella en la oscuridad la alcance.

Proyecto del curso *Desarrollo Conceptual de Videojuegos* (Uniempresarial).

| | |
|---|---|
| **Género** | Aventura en primera persona, escape room, misterio |
| **Plataforma** | PC (Windows) |
| **Motor** | Godot 4.7, renderer GL Compatibility, física Jolt |
| **Duración de una partida** | 20 a 40 minutos (estimada, pendiente de pruebas de juego) |
| **Referentes** | Resident Evil 7, Outlast, Escape Simulator |

## Cómo se juega

No hay combate. Se explora cada habitación, se leen las notas de Inés, se resuelven sus retos y se usan las llaves encontradas para abrir la siguiente puerta. La linterna ayuda a ver, pero su batería es limitada, y la presencia se acerca cuando la luz se apaga.

### Controles

| Acción | Control |
|---|---|
| Moverse | `W` `A` `S` `D` |
| Mirar | Mouse |
| Correr (mientras dure el aguante) | `Shift` |
| Interactuar, recoger, leer notas y usar el objeto seleccionado (por ejemplo, una llave en una puerta) | Clic izquierdo |
| Seleccionar casilla del inventario | `1` `2` `3` |
| Linterna | `F` |
| Ver el objetivo actual | `Tab` |
| Pausa y opciones | `Esc` |

## Recorrido

1. **Menú principal → prólogo → intro.** Camila camina de noche por el bosque hasta la casa y la presencia la sorprende por la espalda.
2. **Cocina.** La nota de Inés lleva al cuchillo, que sirve para forzar el gabinete atascado; adentro está la llave de la cocina.
3. **Sala.** Panel de cuatro símbolos (luna, ojo, mano, puerta) que solo se ven con la linterna apagada; con la linterna encendida aparecen números romanos que dan el orden. Al resolverlo se abre el cajón de la cómoda con la siguiente llave.
4. **Pasillo.** Un retrato partido en seis fragmentos escondidos por la casa. Completarlo abre la puerta del fondo. Mientras tanto, un maniquí cambia de lugar cuando el jugador no lo mira.
5. **Sótano.** Junto a cada reto resuelto quedó un número en rojo. Puestos en orden en el candado del cofre, dan la **llave maestra**.
6. **Persecución.** Al cruzar la puerta del sótano con la llave maestra, la presencia deja de temerle a la luz y persigue a Camila hasta la puerta principal. Se mantiene pegada a su espalda: si se detiene, la alcanza; si voltea a verla, se acerca más rápido por un momento.
7. **Finales.** Afuera, la regla es no mirar atrás.
   - **Final bueno:** llegar hasta la luz del amanecer sin voltear. La casa se cierra sola detrás de ella y sigue el epílogo.
   - **Final malo:** mirar atrás. La presencia espera en la puerta y la casa arrastra a Camila de vuelta.

**Morir:** si la presencia alcanza a Camila (a oscuras, sin batería o en la persecución), el susto ocurre dentro del juego y la pantalla final indica cómo murió. "Reintentar" vuelve a empezar la casa.

## Estado actual

- Menú principal, menú de pausa (volumen, sensibilidad y pantalla completa) y pantalla de carga.
- Prólogo, intro en el bosque, epílogo y pantalla de final malo.
- Jugador con movimiento, aguante para correr, pasos según el suelo (madera adentro, pasto afuera), interacción y visor de notas.
- Inventario de tres casillas con selección del objeto activo.
- Linterna con batería que se gasta, se debilita y parpadea cuando queda poca. Hay baterías de recarga en el mapa.
- Puertas que se abren con su llave (la llave se consume) o al completar un reto.
- Los puzles de la cocina, la sala, el pasillo y el sótano, más el maniquí que cambia de lugar.
- La presencia: aparece en la oscuridad y se acerca; la desaturación, la viñeta y el latido suben con su cercanía. Persecución final y jumpscare al atrapar.
- Los dos finales.

## Cómo ejecutarlo

1. Instala **Godot 4.7** (versión estándar, sin .NET).
2. Clona el repositorio:
   ```bash
   git clone https://github.com/Panteve/Casa_abandonada_videojuego.git
   ```
3. Abre Godot, pulsa *Importar* y elige el archivo `project.godot`.
4. Espera a que se importen los assets la primera vez y pulsa `F5`. La escena de inicio es el menú principal (`ui/menus/menu_principal/menu_principal.tscn`).

### Atajos de prueba

Solo funcionan al jugar desde el editor (o en exportaciones de depuración); en la versión final no hacen nada.

| Tecla | Qué hace |
|---|---|
| `K` | Lleva a Camila arriba de la escalera del sótano con la llave maestra, para probar la persecución. |
| `L` | Lleva a Camila frente a la puerta principal abierta, para probar los finales. |

## Estructura del proyecto

```
assets/          Audios, modelos 3D, texturas y escenario importados
interactivos/    Cofre, cómoda con cajones y puertas
jugador/         Jugador: movimiento, vista, interacción, linterna, pasos, notas y aguante
niveles/
  casa/          Escena principal (casa.tscn), reglas del nivel y los finales
  intro/         Escena de introducción en el bosque
  sotano/        Sótano y el umbral que dispara la persecución
presencia/       El fantasma que persigue al jugador, sus efectos, las apariciones y la viñeta
puzles/          Candado, gabinete de la cocina, maniquí, retrato y panel de símbolos
recogibles/      Batería, cuchillo, fragmentos, llaves y notas, con sus datos e iconos
sistemas/
  autoload/      Sonidos, Pensamientos (textos de Camila) y Ajustes
  interaccion/   Resaltado de muebles y destello de objetos
  inventario/    Inventario, ítems y su interfaz
  sustos/        Sustos de luz y sonido
ui/              Pantalla de carga, HUD, menús (principal, pausa, game over, final malo) y narrativa
```

### Sonidos

Todos los sonidos se piden por nombre al autoload `Sonidos` (`sistemas/autoload/sonidos.gd`). Para agregar uno: copiar el archivo a la subcarpeta que toque de `assets/audio/` y añadir una línea al `CATALOGO`. Si un archivo falta, el juego no falla: avisa una vez en la consola y sigue.

## Documentación

El diseño completo está en el *Documento de Concepto: La Casa Abandonada* (Corte 1): ficha, jugador objetivo, referentes, sinopsis, mecánicas, intención visual y alcance. El juego ha cambiado respecto a ese documento en algunos puntos, por ejemplo la linterna con batería limitada, la presencia que persigue al jugador y los dos finales.

## Equipo

- Andrés Felipe Chiquiza Rativa: diseño y programación
- Diego Rojas: diseño y programación
- Omar Isaac Niño Macías: programación de UI y sonido

## Uso de IA

Varias partes del juego se desarrollaron con ayuda de Claude (Anthropic) y el equipo las revisó y probó en el juego. Entre ellas: la mecánica del panel de símbolos y del cajón (indicado en `puzles/simbolos_sala/panel_simbolos.gd`), la intro y la presencia (comentarios `ANEXO IA` y `PROMPT` en `niveles/intro/intro.gd` y `presencia/presencia.gd`), y la última ronda de ajustes: los finales, la persecución, el jumpscare al atrapar, las notas y varios arreglos de interfaz y sonido.

## Créditos de assets

Los audios, el escenario *Abandoned Apartment*, el sótano y los modelos 3D (llave, cuchillo, gabinete, cómoda, cofre, papel, maniquí y fantasma) son de terceros. Antes de publicar el juego hay que revisar y anotar aquí la fuente y la licencia de cada uno.
