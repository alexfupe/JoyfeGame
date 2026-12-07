// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title JoyfeWhitelist
/// @author Alejandro Fuente Peñalver
/// @notice Registro de direcciones permitidas y baneadas para JoyfeGame.
contract JoyfeWhitelist is Ownable {
    /// @notice Posibles estados de una dirección en el juego.
    enum Estado {
        SinRegistrar,
        Permitido,
        Baneado
    }

    /// @notice Dirección del contrato JoyfeGame autorizado para gestionar jugadores.
    address public gameContract;

    /// @dev Mapeo privado del estado de cada dirección.
    mapping(address => Estado) private estados;

    /// @notice Se emite cuando se actualiza la dirección del contrato JoyfeGame.
    /// @param nuevoGame Dirección del nuevo contrato JoyfeGame.
    event GameContractActualizado(address indexed nuevoGame);

    /// @notice Se emite cuando una dirección pasa a estado Permitido.
    /// @param cuenta Dirección permitida.
    event DireccionPermitida(address indexed cuenta);

    /// @notice Se emite cuando una dirección es baneada.
    /// @param cuenta Dirección baneada.
    event DireccionBaneada(address indexed cuenta);

    /// @notice Se emite cuando el owner desbanea explícitamente una dirección.
    /// @param cuenta Dirección desbaneada.
    event DireccionDesbaneada(address indexed cuenta);

    /// @notice Se lanza si alguien distinto al owner o a JoyfeGame intenta modificar la lista.
    /// @param caller Dirección que intentó ejecutar la acción.
    error NoAutorizado(address caller);

    /// @notice Se lanza al intentar permitir una dirección que está baneada.
    /// @param cuenta Dirección que se encuentra baneada.
    error DireccionEstaBaneada(address cuenta);

    /// @notice Se lanza si se intenta desbanear una dirección que no está baneada.
    /// @param cuenta Dirección consultada.
    error NoEstaBaneada(address cuenta);

    /// @notice Se lanza cuando se pasa la dirección cero (0x0).
    error DireccionCero();

    /// @notice Permite la ejecución únicamente al owner o al contrato JoyfeGame.
    modifier onlyAuthorized() {
        if (msg.sender != owner() && msg.sender != gameContract) {
            revert NoAutorizado(msg.sender);
        }
        _;
    }

    /// @notice Inicializa el contrato asignando al desplegador como owner.
    constructor() Ownable(msg.sender) {}

    /// @notice Asigna la dirección del contrato JoyfeGame autorizado.
    /// @param nuevoGame Dirección del contrato JoyfeGame desplegado.
    function setGameContract(address nuevoGame) external onlyOwner {
        if (nuevoGame == address(0)) {
            revert DireccionCero();
        }
        gameContract = nuevoGame;
        emit GameContractActualizado(nuevoGame);
    }

    /// @notice Autoriza una dirección para jugar. No permite cuentas baneadas.
    /// @param cuenta Dirección a permitir.
    function allowAddress(address cuenta) external onlyAuthorized {
        if (cuenta == address(0)) {
            revert DireccionCero();
        }
        if (estados[cuenta] == Estado.Baneado) {
            revert DireccionEstaBaneada(cuenta);
        }
        estados[cuenta] = Estado.Permitido;
        emit DireccionPermitida(cuenta);
    }

    /// @notice Banea una dirección impidiéndole jugar o volver a ser permitida automáticamente.
    /// @param cuenta Dirección a banear.
    function banAddress(address cuenta) external onlyAuthorized {
        if (cuenta == address(0)) {
            revert DireccionCero();
        }
        estados[cuenta] = Estado.Baneado;
        emit DireccionBaneada(cuenta);
    }

    /// @notice Desbanea explícitamente una dirección dejándola en estado SinRegistrar. Solo owner.
    /// @param cuenta Dirección a desbanear.
    function unbanAddress(address cuenta) external onlyOwner {
        if (estados[cuenta] != Estado.Baneado) {
            revert NoEstaBaneada(cuenta);
        }
        estados[cuenta] = Estado.SinRegistrar;
        emit DireccionDesbaneada(cuenta);
    }

    /// @notice Comprueba si una dirección tiene permiso para jugar.
    /// @param cuenta Dirección a consultar.
    /// @return true si el estado es Permitido, false en caso contrario.
    function isAllowed(address cuenta) external view returns (bool) {
        return estados[cuenta] == Estado.Permitido;
    }

    /// @notice Comprueba si una dirección está baneada.
    /// @param cuenta Dirección a consultar.
    /// @return true si el estado es Baneado, false en caso contrario.
    function isBanned(address cuenta) external view returns (bool) {
        return estados[cuenta] == Estado.Baneado;
    }
}
