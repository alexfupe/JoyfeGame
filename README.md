# JoyfeGame

Proyecto fin de trimestre de Blockchain y Web3 hecho por **Alejandro Fuente Peñalver**.

Consiste en la economía de un videojuego ficticio desplegada en la red de pruebas **Sepolia**, usando tres smart contracts que se comunican entre sí.

## Cómo funciona y qué hace cada contrato

El jugador solo interactúa con **JoyfeGame**, que es el contrato principal. Por detrás, JoyfeGame se comunica con los otros dos:

1. **JoyfeToken (`JOY`)**: es la moneda del juego (un token ERC-20 con 18 decimales). Nadie puede crear tokens por su cuenta; solo el contrato `JoyfeGame` tiene permiso para mintear (se lo da el owner con `setMinter`).
2. **JoyfeWhitelist**: es el registro de accesos. Guarda con un `enum` si una dirección está sin registrar, permitida o baneada. Tanto el owner como `JoyfeGame` (con `setGameContract`) pueden permitir o banear cuentas. Si una cuenta está baneada, no puede volver a entrar salvo que el owner la desbanee explícitamente con `unbanAddress`.
3. **JoyfeGame**: es el punto de entrada del juego. Desde aquí el owner da de alta o banea jugadores, crea ítems en la tienda y los activa o desactiva. El jugador permitido se registra con un alias (sin guardar ningún dato personal), cambia ETH por JOY (`1 ETH = 1000 JOY`) y compra ítems.

## Por qué hace falta `approve` antes de comprar

Cuando un jugador quiere comprar un ítem con `comprarItem`, primero tiene que llamar a `approve` en `JoyfeToken` dándole permiso a `JoyfeGame` para gastar sus tokens JOY. Esto es necesario porque en ERC-20 un contrato externo no puede coger tokens de tu cartera sin tu autorización previa; una vez aprobado, `JoyfeGame` usa `transferFrom` para cobrar el ítem, restar stock y añadirlo al inventario del jugador.

## Retirada automática de ETH

El contrato `JoyfeGame` va acumulando el ETH que envían los jugadores al hacer el swap. Como un smart contract solo se ejecuta cuando recibe una transacción, la comprobación se hace justo dentro de `swapEthToJoy` (y también en `receive()` por si alguien envía ETH directo) llamando a la función interna `_retirarSiSuperaUmbral()`.

Cuando el saldo del contrato llega al umbral configurado en el constructor, transfiere todo el ETH automáticamente a la cuenta del owner usando `.call`, sin depender de servicios externos ni que nadie tenga que llamar a una función de retirada.

Para las pruebas en Sepolia se ha usado un umbral pequeño de **`0.001 ETH`** (`1000000000000000` wei) porque los faucets dan poco saldo, pero en un entorno real de producción el umbral sería de **`10 ETH`**.

## Funcionalidad libre (F-10)

Como funcionalidad extra he añadido **`recompensarJugador`**. Permite que el owner premie a un jugador que ya esté registrado y no baneado enviándole una cantidad de tokens JOY directamente (por ejemplo, por ganar un torneo o completar una misión dentro del juego).
