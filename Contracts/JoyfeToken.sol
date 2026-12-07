// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title JoyfeToken (JOY)
/// @author Alejandro Fuente Peñalver
/// @notice Token ERC-20 del videojuego JoyfeGame con minteo restringido a JoyfeGame.
contract JoyfeToken is ERC20, Ownable {
    /// @notice Dirección autorizada para emitir (mintear) nuevos tokens JOY.
    address public minter;

    /// @notice Se emite cuando el owner actualiza la dirección autorizada para mintear.
    /// @param nuevoMinter Nueva dirección con permiso de minteo.
    event MinterActualizado(address indexed nuevoMinter);

    /// @notice Se emite cada vez que se mintean nuevos tokens JOY.
    /// @param jugador Dirección que recibe los tokens.
    /// @param cantidad Cantidad de tokens minteados (en wei, 18 decimales).
    event TokensMinteados(address indexed jugador, uint256 cantidad);

    /// @notice Se lanza cuando una cuenta distinta al minter autorizado intenta mintear.
    /// @param caller Dirección que intentó ejecutar el minteo.
    error SoloMinterAutorizado(address caller);

    /// @notice Se lanza cuando se pasa la dirección cero (0x0) donde no es válida.
    error DireccionCero();

    /// @notice Restringe la ejecución únicamente a la dirección minter autorizada.
    modifier onlyMinter() {
        if (msg.sender != minter) {
            revert SoloMinterAutorizado(msg.sender);
        }
        _;
    }

    /// @notice Inicializa el token con nombre "JoyfeToken", símbolo "JOY" y asigna al desplegador como owner.
    constructor() ERC20("JoyfeToken", "JOY") Ownable(msg.sender) {}

    /// @notice Cambia la dirección autorizada para mintear tokens (normalmente JoyfeGame).
    /// @param nuevoMinter Dirección del contrato autorizado.
    function setMinter(address nuevoMinter) external onlyOwner {
        if (nuevoMinter == address(0)) {
            revert DireccionCero();
        }
        minter = nuevoMinter;
        emit MinterActualizado(nuevoMinter);
    }

    /// @notice Emite nuevos tokens JOY a favor de una dirección. Solo puede llamarla el minter.
    /// @param to Dirección destinataria de los tokens.
    /// @param amount Cantidad de tokens a emitir (con 18 decimales).
    function mint(address to, uint256 amount) external onlyMinter {
        if (to == address(0)) {
            revert DireccionCero();
        }
        _mint(to, amount);
        emit TokensMinteados(to, amount);
    }
}
