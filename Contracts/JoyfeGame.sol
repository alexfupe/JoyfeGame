// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {JoyfeToken} from "./JoyfeToken.sol";
import {JoyfeWhitelist} from "./JoyfeWhitelist.sol";

/// @title JoyfeGame
/// @author Alejandro Fuente Peñalver
/// @notice Contrato principal de entrada para jugadores y administración de JoyfeGame.
contract JoyfeGame is Ownable {
    /// @notice Información de un jugador registrado (sin datos personales).
    struct Jugador {
        string nick;
        uint256 fechaAlta;
        uint256 itemsComprados;
        bool registrado;
    }

    /// @notice Ítem disponible en la tienda del juego.
    struct Item {
        string nombre;
        uint256 precioJoy;
        uint256 stock;
        bool activo;
    }

    /// @notice Tipo de cambio fijo: 1 ETH equivale a 1000 JOY.
    uint256 public constant TASA_CAMBIO = 1000;

    /// @notice Referencia al contrato del token ERC-20 JOY.
    JoyfeToken public immutable token;

    /// @notice Referencia al contrato de lista blanca y baneos.
    JoyfeWhitelist public immutable whitelist;

    /// @notice Saldo mínimo en wei que activa la retirada automática de ETH al owner.
    uint256 public immutable umbralRetirada;

    /// @notice Identificador que se asignará al próximo ítem creado.
    uint256 public nextItemId = 1;

    /// @notice Catálogo de ítems indexado por su ID.
    mapping(uint256 => Item) public items;

    /// @dev Perfiles de jugadores indexados por su dirección.
    mapping(address => Jugador) private jugadores;

    /// @dev Lista de IDs de ítems comprados por cada jugador.
    mapping(address => uint256[]) private inventario;

    /// @notice Se emite cuando un jugador permitido completa su registro.
    /// @param jugador Dirección del jugador.
    /// @param nick Alias elegido por el jugador.
    /// @param fecha Timestamp del registro.
    event JugadorRegistrado(address indexed jugador, string nick, uint256 fecha);

    /// @notice Se emite cuando un jugador intercambia ETH por tokens JOY.
    /// @param jugador Dirección del jugador.
    /// @param ethEnviado Cantidad de ETH enviada en wei.
    /// @param joyRecibido Cantidad de JOY minteada en wei.
    event SwapRealizado(address indexed jugador, uint256 ethEnviado, uint256 joyRecibido);

    /// @notice Se emite cuando el owner añade un nuevo ítem al catálogo.
    /// @param itemId Identificador del ítem.
    /// @param nombre Nombre del ítem.
    /// @param precioJoy Precio en JOY (con 18 decimales).
    /// @param stock Unidades disponibles inicialmente.
    event ItemCreado(uint256 indexed itemId, string nombre, uint256 precioJoy, uint256 stock);

    /// @notice Se emite cuando el owner activa o desactiva un ítem.
    /// @param itemId Identificador del ítem.
    /// @param activo Nuevo estado del ítem.
    event ItemEstadoCambiado(uint256 indexed itemId, bool activo);

    /// @notice Se emite cuando un jugador compra un ítem con JOY.
    /// @param jugador Dirección del comprador.
    /// @param itemId Identificador del ítem comprado.
    /// @param precioPagado Cantidad de JOY pagada.
    event ItemComprado(address indexed jugador, uint256 indexed itemId, uint256 precioPagado);

    /// @notice Se emite cuando el contrato transfiere automáticamente el ETH acumulado al owner.
    /// @param destinatario Dirección del owner.
    /// @param cantidad Cantidad de ETH retirada en wei.
    event FondosRetirados(address indexed destinatario, uint256 cantidad);

    /// @notice Se emite cuando el owner recompensa a un jugador con tokens JOY.
    /// @param jugador Dirección del jugador premiado.
    /// @param cantidadJoy Cantidad de JOY entregada.
    event JugadorRecompensado(address indexed jugador, uint256 cantidadJoy);

    /// @notice Se lanza cuando la dirección no está permitida en la whitelist.
    error JugadorNoPermitido(address jugador);

    /// @notice Se lanza cuando la dirección está baneada en la whitelist.
    error JugadorBaneado(address jugador);

    /// @notice Se lanza cuando la dirección aún no se ha registrado con un alias.
    error JugadorNoRegistrado(address jugador);

    /// @notice Se lanza si un jugador ya registrado intenta registrarse de nuevo.
    error JugadorYaRegistrado(address jugador);

    /// @notice Se lanza si el alias introducido está vacío.
    error AliasVacio();

    /// @notice Se lanza si se intenta hacer swap enviando 0 ETH.
    error CantidadEthCero();

    /// @notice Se lanza si se consulta o compra un ítem cuyo ID no existe.
    error ItemNoExiste(uint256 itemId);

    /// @notice Se lanza al intentar comprar un ítem desactivado.
    error ItemInactivo(uint256 itemId);

    /// @notice Se lanza al intentar comprar un ítem sin unidades disponibles.
    error SinStock(uint256 itemId);

    /// @notice Se lanza si falla la transferencia automática de ETH al owner.
    error ErrorTransferenciaETH();

    /// @notice Se lanza si falla el cobro de tokens JOY mediante transferFrom.
    error ErrorTransferenciaJOY();

    /// @notice Se lanza si se pasa una dirección cero (0x0) en el constructor.
    error DireccionCero();

    /// @notice Se lanza si el umbral de retirada configurado es cero.
    error UmbralCero();

    /// @notice Se lanza si el nombre del ítem está vacío o el precio/recompensa es cero.
    error ValorInvalido();

    /// @notice Verifica que el usuario esté permitido, no baneado y registrado en el juego.
    modifier onlyRegisteredPlayer() {
        if (whitelist.isBanned(msg.sender)) {
            revert JugadorBaneado(msg.sender);
        }
        if (!whitelist.isAllowed(msg.sender)) {
            revert JugadorNoPermitido(msg.sender);
        }
        if (!jugadores[msg.sender].registrado) {
            revert JugadorNoRegistrado(msg.sender);
        }
        _;
    }

    /// @notice Configura las direcciones de los contratos auxiliares y el umbral de retirada.
    /// @param tokenAddress Dirección del contrato JoyfeToken desplegado.
    /// @param whitelistAddress Dirección del contrato JoyfeWhitelist desplegado.
    /// @param _umbralRetirada Saldo en wei a partir del cual se retira ETH al owner automáticamente.
    constructor(
        address tokenAddress,
        address whitelistAddress,
        uint256 _umbralRetirada
    ) Ownable(msg.sender) {
        if (tokenAddress == address(0) || whitelistAddress == address(0)) {
            revert DireccionCero();
        }
        if (_umbralRetirada == 0) {
            revert UmbralCero();
        }
        token = JoyfeToken(tokenAddress);
        whitelist = JoyfeWhitelist(whitelistAddress);
        umbralRetirada = _umbralRetirada;
    }

    /// @notice Permite recibir ETH directamente y evalúa si debe ejecutarse la retirada automática.
    receive() external payable {
        _retirarSiSuperaUmbral();
    }

    /// @notice Da de alta una dirección en la whitelist llamando a JoyfeWhitelist.
    /// @param jugador Dirección a permitir.
    function permitirJugador(address jugador) external onlyOwner {
        whitelist.allowAddress(jugador);
    }

    /// @notice Banea una dirección en la whitelist llamando a JoyfeWhitelist.
    /// @param jugador Dirección a banear.
    function banearJugador(address jugador) external onlyOwner {
        whitelist.banAddress(jugador);
    }

    /// @notice Crea un nuevo ítem activo en el catálogo de la tienda.
    /// @param nombre Nombre del ítem.
    /// @param precioJoy Precio en JOY (con 18 decimales, ej. 100 * 10**18).
    /// @param stock Cantidad inicial disponible.
    function crearItem(
        string calldata nombre,
        uint256 precioJoy,
        uint256 stock
    ) external onlyOwner {
        if (bytes(nombre).length == 0 || precioJoy == 0) {
            revert ValorInvalido();
        }
        uint256 itemId = nextItemId;
        nextItemId += 1;

        items[itemId] = Item({
            nombre: nombre,
            precioJoy: precioJoy,
            stock: stock,
            activo: true
        });

        emit ItemCreado(itemId, nombre, precioJoy, stock);
    }

    /// @notice Activa o desactiva un ítem existente del catálogo.
    /// @param itemId Identificador del ítem.
    /// @param activo true para activar, false para desactivar.
    function cambiarEstadoItem(uint256 itemId, bool activo) external onlyOwner {
        if (itemId == 0 || itemId >= nextItemId) {
            revert ItemNoExiste(itemId);
        }
        items[itemId].activo = activo;
        emit ItemEstadoCambiado(itemId, activo);
    }

    /// @notice Funcionalidad libre [F-10]: Recompensa a un jugador registrado minteándole JOY.
    /// @param jugador Dirección del jugador premiado.
    /// @param cantidadJoy Cantidad de JOY a otorgar (con 18 decimales).
    function recompensarJugador(address jugador, uint256 cantidadJoy) external onlyOwner {
        if (whitelist.isBanned(jugador)) {
            revert JugadorBaneado(jugador);
        }
        if (!whitelist.isAllowed(jugador)) {
            revert JugadorNoPermitido(jugador);
        }
        if (!jugadores[jugador].registrado) {
            revert JugadorNoRegistrado(jugador);
        }
        if (cantidadJoy == 0) {
            revert ValorInvalido();
        }

        token.mint(jugador, cantidadJoy);
        emit JugadorRecompensado(jugador, cantidadJoy);
    }

    /// @notice Registra al remitente con un alias si está permitido y no baneado.
    /// @param nick Alias del jugador dentro del juego (sin datos personales).
    function registrarJugador(string calldata nick) external {
        if (whitelist.isBanned(msg.sender)) {
            revert JugadorBaneado(msg.sender);
        }
        if (!whitelist.isAllowed(msg.sender)) {
            revert JugadorNoPermitido(msg.sender);
        }
        if (jugadores[msg.sender].registrado) {
            revert JugadorYaRegistrado(msg.sender);
        }
        if (bytes(nick).length == 0) {
            revert AliasVacio();
        }

        jugadores[msg.sender] = Jugador({
            nick: nick,
            fechaAlta: block.timestamp,
            itemsComprados: 0,
            registrado: true
        });

        emit JugadorRegistrado(msg.sender, nick, block.timestamp);
    }

    /// @notice Intercambia ETH por tokens JOY al tipo de cambio fijo y dispara retirada automática si aplica.
    function swapEthToJoy() external payable onlyRegisteredPlayer {
        if (msg.value == 0) {
            revert CantidadEthCero();
        }

        uint256 joyAmount = msg.value * TASA_CAMBIO;
        token.mint(msg.sender, joyAmount);

        emit SwapRealizado(msg.sender, msg.value, joyAmount);

        _retirarSiSuperaUmbral();
    }

    /// @notice Compra un ítem del catálogo pagando en JOY (requiere approve previo en JoyfeToken).
    /// @param itemId Identificador del ítem a comprar.
    function comprarItem(uint256 itemId) external onlyRegisteredPlayer {
        if (itemId == 0 || itemId >= nextItemId) {
            revert ItemNoExiste(itemId);
        }

        Item storage item = items[itemId];
        if (!item.activo) {
            revert ItemInactivo(itemId);
        }
        if (item.stock == 0) {
            revert SinStock(itemId);
        }

        item.stock -= 1;
        jugadores[msg.sender].itemsComprados += 1;
        inventario[msg.sender].push(itemId);

        bool ok = token.transferFrom(msg.sender, address(this), item.precioJoy);
        if (!ok) {
            revert ErrorTransferenciaJOY();
        }

        emit ItemComprado(msg.sender, itemId, item.precioJoy);
    }

    /// @notice Devuelve el perfil completo de un jugador.
    /// @param jugador Dirección del jugador a consultar.
    /// @return Estructura Jugador con alias, fecha de alta, ítems comprados y estado de registro.
    function verPerfil(address jugador) external view returns (Jugador memory) {
        return jugadores[jugador];
    }

    /// @notice Devuelve la lista de IDs de ítems en el inventario de un jugador.
    /// @param jugador Dirección del jugador a consultar.
    /// @return Array de IDs de ítems comprados.
    function verInventario(address jugador) external view returns (uint256[] memory) {
        return inventario[jugador];
    }

    /// @notice Comprueba si el saldo del contrato alcanza el umbral y transfiere todo el ETH al owner.
    function _retirarSiSuperaUmbral() internal {
        if (address(this).balance >= umbralRetirada) {
            uint256 saldo = address(this).balance;
            (bool exito, ) = payable(owner()).call{value: saldo}("");
            if (!exito) {
                revert ErrorTransferenciaETH();
            }
            emit FondosRetirados(owner(), saldo);
        }
    }
}
